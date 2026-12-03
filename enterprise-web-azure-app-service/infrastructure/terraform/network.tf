resource "azurerm_virtual_network" "app" {
  name                = "${var.name_prefix}-vnet"
  resource_group_name = data.azurerm_resource_group.target.name
  location            = local.location
  address_space       = ["10.42.0.0/16"]
  tags                = local.tags
}

resource "azurerm_subnet" "integration" {
  name                 = "app-integration"
  resource_group_name  = data.azurerm_resource_group.target.name
  virtual_network_name = azurerm_virtual_network.app.name
  address_prefixes     = ["10.42.0.0/26"]
  delegation {
    name = "app-service"
    service_delegation {
      name    = "Microsoft.Web/serverFarms"
      actions = ["Microsoft.Network/virtualNetworks/subnets/action"]
    }
  }
}

resource "azurerm_subnet" "endpoints" {
  name                              = "private-endpoints"
  resource_group_name               = data.azurerm_resource_group.target.name
  virtual_network_name              = azurerm_virtual_network.app.name
  address_prefixes                  = ["10.42.1.0/27"]
  private_endpoint_network_policies = "Disabled"
}

locals {
  private_services = {
    sql = {
      zone  = "privatelink.database.windows.net"
      id    = azurerm_mssql_server.sql.id
      group = "sqlServer"
    }
    vault = {
      zone  = "privatelink.vaultcore.azure.net"
      id    = azurerm_key_vault.vault.id
      group = "vault"
    }
  }
}

resource "azurerm_private_dns_zone" "service" {
  for_each            = local.private_services
  name                = each.value.zone
  resource_group_name = data.azurerm_resource_group.target.name
  tags                = local.tags
}

resource "azurerm_private_dns_zone_virtual_network_link" "service" {
  for_each              = local.private_services
  name                  = "${var.name_prefix}-${each.key}-link"
  resource_group_name   = data.azurerm_resource_group.target.name
  private_dns_zone_name = azurerm_private_dns_zone.service[each.key].name
  virtual_network_id    = azurerm_virtual_network.app.id
  registration_enabled  = false
  tags                  = local.tags
}

resource "azurerm_private_endpoint" "service" {
  for_each            = local.private_services
  name                = "${var.name_prefix}-${each.key}-pe"
  resource_group_name = data.azurerm_resource_group.target.name
  location            = local.location
  subnet_id           = azurerm_subnet.endpoints.id
  private_service_connection {
    name                           = "${each.key}-connection"
    private_connection_resource_id = each.value.id
    subresource_names              = [each.value.group]
    is_manual_connection           = false
  }
  private_dns_zone_group {
    name                 = "default"
    private_dns_zone_ids = [azurerm_private_dns_zone.service[each.key].id]
  }
  tags = local.tags
}
