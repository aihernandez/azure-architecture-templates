# Enterprise AI Chat on Azure App Service

A reference design for authenticated questions over PDF documents, business records, and live operations. Basic includes a Bicep infrastructure starter. Recommended describes the conditions for scaling document extraction, search, and ingestion independently.

![Enterprise AI Chat request and ingestion flow](assets/chat-flow.png)

[Architecture and acceptance criteria](docs/architecture.md) · [Bicep and bootstrap](docs/deployment.md) · [Service limits](docs/limits.md) · [Editable diagram](diagrams/chat-flow.drawio)

## File hierarchy

Start with [main.bicep](infrastructure/bicep/main.bicep) for deployment, [architecture.md](docs/architecture.md) for the request and indexing flows, and [deployment.md](docs/deployment.md) for the bootstrap steps.

```text
enterprise-ai-chat-azure-app-service/
├── README.md
├── project.yaml
├── intake.yaml
├── infrastructure/
│   └── bicep/
│       ├── main.bicep                         # Basic deployment entry point
│       ├── modules/
│       │   └── private-endpoint.bicep          # Private Link and DNS for Blob and Azure OpenAI
│       └── profiles/
│           └── basic.example.bicepparam       # Example inputs for main.bicep
├── docs/
│   ├── architecture.md                        # Application and indexing flows
│   ├── deployment.md                          # Infrastructure preview and database bootstrap
│   └── limits.md                              # Azure limits and sizing inputs
├── profiles/
│   ├── basic.yaml                             # Basic architecture and sizing assumptions
│   └── recommended.yaml                      # Proposed extensions and selection criteria
├── decisions/
│   └── 001-retrieval-and-ingestion.md
├── costs/
│   └── workload-requests.yaml
├── diagrams/
│   ├── chat-flow.drawio
│   ├── chat-flow.mmd
│   ├── icon-provenance.json
│   ├── model.yaml
│   └── render-manifest.json
├── assets/
│   ├── chat-flow.png
│   └── chat-flow.svg
├── state/
│   ├── artifacts.yaml
│   ├── context.yaml
│   ├── decisions.yaml
│   ├── design.yaml
│   ├── evidence.yaml
│   ├── requirements.yaml
│   ├── review.yaml
│   └── sources.yaml
├── provenance/
│   └── lineage.yaml
└── validation/
    ├── bicep-evidence.txt
    ├── check_basic_arm.py
    └── document-check.json
```

## Profiles

| Profile | Deployment design | Status |
| --- | --- | --- |
| Basic | One Linux App Service for React, ASP.NET Core and the .NET ingestion worker. Azure OpenAI, private Blob and PostgreSQL Flexible Server with pgvector. | Bicep starter. Supply the application and its migrations. |
| Recommended | Keeps the same API and permissions. Adds Document Intelligence for OCR/layout, AI Search for document retrieval, or Functions and Service Bus for independent ingestion when the corresponding acceptance target requires them. | Design proposal. |

## Bicep resource hierarchy

### Basic · defined in Bicep

[main.bicep](infrastructure/bicep/main.bicep) defines the resources for one environment. The tree groups them by service and dependency. The [Basic parameters](infrastructure/bicep/profiles/basic.example.bicepparam) select the region and models. The [private endpoint module](infrastructure/bicep/modules/private-endpoint.bicep) is used for Blob and Azure OpenAI.

```text
Azure resource group · one per environment
├── Azure App Service plan · Linux compute for the application
│   └── Web App · hosts the React portal, ASP.NET Core API and ingestion worker
│       ├── Managed identity · authenticates to Azure services and PostgreSQL
│       └── App settings · connect the application to its dependencies
├── Azure Database for PostgreSQL Flexible Server · private data server
│   ├── enterprisechat database · business records, chat history and indexing outbox
│   ├── Extension allowlist · makes vector available for the SQL bootstrap
│   └── Microsoft Entra administrator · initializes the database and grants app access
├── Azure Storage account · private PDF storage
│   └── Blob service
│       └── documents container · holds original, versioned PDF files
├── Azure OpenAI account · managed model inference
│   ├── chat deployment · interprets questions, requests tools and drafts answers
│   └── embeddings deployment · vectorizes passages, records and questions
├── Azure Virtual Network · private data connectivity
│   ├── App Service integration subnet · outbound access from the Web App
│   ├── PostgreSQL delegated subnet · private access to the database server
│   └── Private endpoints subnet · Private Link for Blob and Azure OpenAI
├── Azure Private DNS zones · resolve PostgreSQL, Blob and model endpoints on the VNet
├── Application Insights · receives application traces, metrics and errors
├── Log Analytics workspace · stores and queries telemetry
└── Azure RBAC assignments · allow the app identity to access Blob, inference and telemetry
```

The Entra app registrations and PostgreSQL administrator group are deployment inputs. [The bootstrap guide](docs/deployment.md#initialize-and-publish) covers activating `vector`, applying migrations, and publishing the application package.

### Recommended · proposed additions

Each branch can be added when its workload needs it. PostgreSQL remains the source for business-record RAG and live C# business queries.

```text
Basic resources
├── Azure AI Search · dedicated hybrid search for PDF passages
│   └── document-chunks index · stores text, vectors, PDF page and version, tenant and access metadata
├── Azure AI Document Intelligence · extracts text and layout from scanned or complex PDFs
├── Azure Service Bus queue · buffers indexing jobs for retry and independent processing
├── Azure Functions · processes jobs and publishes PDF passages to the search index
└── Azure Event Grid · signals Blob changes when external producers upload files
```

In this design, Bicep would provision the Search service, private connectivity and RBAC. The bootstrap would create `document-chunks` inside that service, and the worker would keep its entries current. [Vector index configuration](https://learn.microsoft.com/en-us/azure/search/vector-search-how-to-create-index)

## Security and infrastructure delivery

The Basic Bicep assigns managed-identity access to the document container, model account and telemetry component. PostgreSQL uses Entra authentication. Blob and Azure OpenAI use Private Link, and PostgreSQL uses a delegated subnet. The application release must enforce Entra authentication and domain authorization at HTTPS ingress and apply the database bootstrap from an authorized network. Use dedicated resource groups and identities per environment. Review the preview before any deployment.

See [validation and deployment boundaries](docs/deployment.md#validation) and [pricing inputs](docs/limits.md#inputs-for-sizing-and-cost). The design and ADRs are proposed. Subscription quota, cloud behavior, cost and production objectives remain open.
