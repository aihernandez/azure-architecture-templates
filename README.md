# Azure Architecture Templates

![Azure](assets/badges/azure.svg) ![Bicep](assets/badges/bicep.svg) ![Terraform](assets/badges/terraform.svg)

Reference architectures for Azure with C4 diagrams, deployment guides, environment profiles, and infrastructure as code. Each project documents its use cases, services, and validation status.

## Enterprise Web on Azure App Service

A reference for internal operations portals, approvals, and reporting. Microsoft Entra ID protects the ASP.NET Core application. App Service reaches Azure SQL and Key Vault over private networking. The template includes Basic and Recommended profiles in Bicep and Terraform.

[![Enterprise Web on App Service with Azure SQL and Key Vault](enterprise-web-azure-app-service/diagrams/deployment.png)](enterprise-web-azure-app-service/diagrams/deployment.png)

[Project](enterprise-web-azure-app-service/README.md) · [Dev, QA, and Prod](enterprise-web-azure-app-service/README.md#dev-qa-and-prod)

## Enterprise AI Chat on Azure App Service

A reference design for cited PDF answers, semantic business search, and live C# tools. Includes a Basic Bicep starter, an editable request and ingestion diagram, and service limits for sizing.

[![Enterprise AI Chat on Azure App Service](enterprise-ai-chat-azure-app-service/assets/chat-flow.png)](enterprise-ai-chat-azure-app-service/assets/chat-flow.png)

[Project](enterprise-ai-chat-azure-app-service/README.md) · [File hierarchy](enterprise-ai-chat-azure-app-service/README.md#file-hierarchy) · [Bicep and bootstrap](enterprise-ai-chat-azure-app-service/docs/deployment.md) · [Service limits](enterprise-ai-chat-azure-app-service/docs/limits.md)

## Location Decision Intelligence on Azure Container Apps

Three runnable portfolio sites compare homes, commercial spaces, and investment properties using synthetic evidence. The diagram shows the Azure reference topology. The project also includes a Bicep deployment for the portfolio application.

[![Location Decision Intelligence with Front Door and Container Apps](location-decision-intelligence-azure-container-apps/demo/assets/deployment-recommended.png)](location-decision-intelligence-azure-container-apps/demo/assets/deployment-recommended.png)

[Project](location-decision-intelligence-azure-container-apps/README.md) · [Dev, QA, and Prod](location-decision-intelligence-azure-container-apps/README.md#dev-qa-and-prod)

## React and ASP.NET Core Identity on Azure Container Apps

A Bicep template for web applications with local accounts, account recovery by email, and sessions shared across replicas. Front Door routes traffic to the React SPA and the Identity API. The API connects to separate data, key, and email services.

[![React and ASP.NET Core Identity with Front Door and Container Apps](react-identity-azure-container-apps/assets/deployment.png)](react-identity-azure-container-apps/assets/deployment.png)

[Project](react-identity-azure-container-apps/README.md) · [Dev, QA, and Prod](react-identity-azure-container-apps/README.md#dev-qa-and-prod)

## Siniestros360 on Azure Kubernetes Service

A Terraform template for nine auto-claims microservices, a YARP gateway, and three client apps. The production reference uses four regional deployments with private AKS, regional data stores, Application Gateway with WAF, and DNS routing through Traffic Manager.

[![Multi-region Siniestros360 deployment on Azure Kubernetes Service](siniestros360-azure-aks/diagrams/03-global-multiregion.png)](siniestros360-azure-aks/diagrams/03-global-multiregion.png)

[Project](siniestros360-azure-aks/README.md) · [Dev, QA, and Prod](siniestros360-azure-aks/README.md#dev-qa-and-prod)

## IoT Databricks

Architecture Engine project with Basic and Recommended Bicep profiles, editable C4 and Azure deployment views for IoT telemetry, and a rollout guide for Azure Functions, Service Bus and Databricks.

[![IoT Databricks on Azure with Azure Functions, Service Bus, Event Hubs, and Databricks](iot-databricks-azure/assets/deployment-recommended.png)](iot-databricks-azure/assets/deployment-recommended.png)

[Project](iot-databricks-azure/README.md) · [Diagrams](iot-databricks-azure/diagrams/README.md) · [Provisioning](iot-databricks-azure/docs/deployment.md)
