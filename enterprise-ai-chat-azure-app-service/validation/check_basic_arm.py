"""Check security-sensitive resources in the compiled Basic ARM template."""

import json
import sys
from pathlib import Path


def resources_in(template):
    resources = template["resources"]
    return list(resources.values()) if isinstance(resources, dict) else resources


def check(template):
    resources = resources_in(template)
    by_type = {resource["type"]: resource for resource in resources}

    blob = by_type["Microsoft.Storage/storageAccounts"]["properties"]
    assert blob["publicNetworkAccess"] == "Disabled"
    assert blob["allowSharedKeyAccess"] is False

    ai = by_type["Microsoft.CognitiveServices/accounts"]["properties"]
    assert ai["publicNetworkAccess"] == "Disabled"
    assert ai["disableLocalAuth"] is True
    assert sum(r["type"] == "Microsoft.CognitiveServices/accounts/deployments" for r in resources) == 2

    postgres = by_type["Microsoft.DBforPostgreSQL/flexibleServers"]["properties"]
    assert postgres["authConfig"]["passwordAuth"] == "Disabled"
    assert postgres["network"]["delegatedSubnetResourceId"]
    extensions = by_type["Microsoft.DBforPostgreSQL/flexibleServers/configurations"]
    assert extensions["properties"]["value"] == "VECTOR"

    app = by_type["Microsoft.Web/sites"]
    assert app["identity"]["type"] == "SystemAssigned"
    assert app["properties"]["httpsOnly"] is True
    assert app["properties"]["virtualNetworkSubnetId"]

    private_links = [r["properties"] for r in resources if r["type"] == "Microsoft.Resources/deployments"]
    assert {link["parameters"]["groupId"]["value"] for link in private_links} == {"blob", "account"}
    for link in private_links:
        nested_types = {r["type"] for r in resources_in(link["template"])}
        assert "Microsoft.Network/privateEndpoints" in nested_types
        assert "Microsoft.Network/privateEndpoints/privateDnsZoneGroups" in nested_types
        assert "Microsoft.Network/privateDnsZones/virtualNetworkLinks" in nested_types


if __name__ == "__main__":
    check(json.loads(Path(sys.argv[1]).read_text(encoding="utf-8-sig")))
    print("Basic ARM contract passed: private data paths, managed identity, pgvector and two model deployments.")
