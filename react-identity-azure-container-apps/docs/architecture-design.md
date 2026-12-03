# React and ASP.NET Core Identity on Azure

The template hosts a React/Vite SPA and an ASP.NET Core Identity API behind one HTTPS origin. It assumes one Azure region per environment. Supply compatible images from the application starter.

## Deployment

![React and ASP.NET Core Identity deployment in Azure](../assets/deployment.png)

[Editable diagram](../diagrams/deployment.drawio) · [SVG](../assets/deployment.svg) · [Resource inventory](../infrastructure/manifest.yaml)

Front Door Premium with WAF routes `/api` and `/api/*` to the API without caching and all other traffic to the SPA. The frontend serves the Vite SPA with fallback routing and rejects API paths. Private Link connects to the Container Apps environment. The SPA and API listen on port 8080.

The API uses its own managed identity for SQL, the Blob key ring, the Key Vault RSA key, and Communication Services. A separate identity pulls the web and API images from ACR and is unavailable to the running containers. Keep old RSA key versions to decrypt the shared Data Protection key ring and restore them with the SQL and Blob data. Email uses a verified sender and a separate role assignment scoped to the Communication Services resource.

## Traffic and trust

Front Door connects to the Container Apps origin over HTTPS using its real FQDN for TLS and the origin Host header. The API reconstructs the public origin from forwarded headers from trusted proxies and compares it with `Deployment:PublicOrigin`. Verify the proxy chain and forwarding of the original host before publishing. Test that direct origin access and forged forwarding headers are rejected. [Container Apps with Private Link](https://learn.microsoft.com/en-us/azure/container-apps/how-to-integrate-with-azure-front-door) · [Front Door headers](https://learn.microsoft.com/azure/frontdoor/front-door-http-headers-protocol)

SQL, Blob, and Key Vault disable public access and resolve through zones linked to the VNet. Use each service's standard hostname to preserve TLS validation and private DNS resolution. Email and telemetry use outbound HTTPS.

## Operations and limits

The API keeps at least one replica running to process the outbox without inbound traffic. SQL leases coordinate workers. Retries can result in duplicate acceptance, so track provider acceptance and final delivery separately.

The baseline uses Container Apps Consumption, configurable Azure SQL, and Blob LRS. Define capacity, retention, RTO/RPO, alert thresholds, and a restoration procedure in the target environment. [Deployment guide](deployment-guide.md)
