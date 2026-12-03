# Location Decision Intelligence · Runnable platform

A local demonstration of MiCasa, MiNegocio, and MiInversion using Next.js, ASP.NET Core, and PostgreSQL. The checked-in dataset is synthetic. Each product saves a report with a scenario, metrics, evidence, and a site-visit checklist.

## Run the three sites with Docker

From this directory, generate local credentials on the first run. Keep the same `.env` while using the PostgreSQL volume.

```powershell
if (-not (Test-Path -LiteralPath .env)) {
    $key = [Convert]::ToHexString([Security.Cryptography.RandomNumberGenerator]::GetBytes(32))
    $password = [Convert]::ToHexString([Security.Cryptography.RandomNumberGenerator]::GetBytes(24))
    @("LDI_BFF_KEY=$key", "LDI_DB_PASSWORD=$password") | Set-Content -LiteralPath .env
}
docker compose up -d --build
```

Open MiCasa at `http://localhost:3001`, MiNegocio at `http://localhost:3002`, or MiInversion at `http://localhost:3003`. Select two or three locations and choose **Compare and save**. Use the report URL to reopen it in the same browser session. `docker compose down` stops the services and retains the volume.

## Run without Docker

Install .NET 10 and Node.js 24. Set the same local `LDI_BFF_KEY` of at least 32 characters in both terminals. Reports are stored in `api/.reports/`.

```powershell
$env:ASPNETCORE_ENVIRONMENT = 'Development'
dotnet run --project api/Ldi.Api.csproj -- --urls http://127.0.0.1:5087
```

```powershell
Set-Location web
npm ci
npm run dev
```

Open `http://localhost:3000` to access all three journeys. Set `LDI_PRODUCT` to restrict an instance to one product. With the API running, execute `node checks/api.mjs` from `platform/` to check calculations, report persistence, and session isolation. Set `LDI_DEMO_SESSION` to use the [HTTP examples](api/portfolio.http).

## Deploy the portfolio to Azure

Bicep deploys the four containers and private PostgreSQL to a dedicated resource group in Azure public cloud. Each site gets a Container Apps HTTPS domain. The API uses internal ingress and checks the report store at `/readyz`.

1. Review `what-if` with the [foundation profile](azure/profiles/foundation.example.bicepparam). Create the resource group first. Set `LDI_POSTGRES_ADMIN_PASSWORD` using your approved secret store. Review the region and network ranges for the destination.
2. Apply [foundation](azure/foundation.bicep) in the authorized environment. Publish the [web](web/Dockerfile) and [API](api/Dockerfile) images to its `registryHost`. Keep their digests and verify that the registry allows Container Apps to pull them.
3. From a private runner, connect to `portfolio` as the database administrator over TLS. Run [grant-app.sql](azure/grant-app.sql) using `psql -f azure/grant-app.sql` with `LDI_POSTGRES_APP_PASSWORD`. The `portfolio_app` role can read and insert reports. Use its existing credential if the role is already present.
4. Set `LDI_CONTAINER_ENVIRONMENT`, `LDI_REGISTRY_NAME`, and `LDI_PULL_IDENTITY` from foundation outputs. Set `LDI_WEB_IMAGE` and `LDI_API_IMAGE` to registry-relative references. Supply `LDI_BFF_KEY` and `LDI_POSTGRES_CONNECTION_STRING` through the environment. Use the returned PostgreSQL FQDN, the `portfolio_app` role, and `SSL Mode=VerifyFull`. Review `what-if` with the [workloads profile](azure/profiles/workloads.example.bicepparam), deploy, and read `siteUrls`.

From each site URL, verify report creation, reopening, and isolation between sessions. Confirm that the BFF reaches the internal API and PostgreSQL resolves through private DNS. [Private networking in Azure PostgreSQL](https://learn.microsoft.com/en-us/azure/postgresql/network/concepts-networking-private) · [Container Apps communication](https://learn.microsoft.com/en-us/azure/container-apps/connect-apps)

## Validation scope

The original local checks built .NET and Next.js and exercised report creation and reopening across the three Compose sites in Chromium. The API checks covered file and PostgreSQL storage and confirmed that other sessions receive 404 when reopening a report. Local Bicep compilation and ARM inspection verified private PostgreSQL, internal API ingress, and secure parameters. Local SQL checks verified read and insert privileges for the application role.

A live Azure `what-if`, deployment, and private network and DNS checks require a target subscription. The production reference topology also calls for Front Door, WAF, Private Link, Entra External ID, a separate worker, and verified data providers.
