# Enterprise AI Chat architecture

## Scope and decision

The chat must answer questions with PDF and page citations, find semantically related records, and call a C# business service for exact current values. One turn can use several authorized sources. The pilot assumes text PDFs and writes through the application. Document volume, simultaneous requests, upload sources, region, residency, cost ceiling, recovery objectives and the proportion of scanned PDFs remain open.

[ADR-001](../decisions/001-retrieval-and-ingestion.md) proposes App Service, PostgreSQL plus pgvector for both RAG flows, and a versioned outbox. Use ASP.NET Core to serve the React build and host the application modules. The API orchestrates `IChatClient` and `IEmbeddingGenerator`, with typed C# functions for the three sources. A separate agent runtime becomes relevant if a workflow needs durable multi-step coordination or approval across turns. [Microsoft.Extensions.AI](https://learn.microsoft.com/en-us/dotnet/core/extensions/artificial-intelligence)

## Request path

1. React sends a question and a conversation ID. The API validates the Entra token and resolves the caller's business tenant and grants from trusted identity and membership data. The Entra directory tenant can contain several business tenants. Conversation IDs, customer IDs and tool arguments are untrusted inputs.
2. The API loads permitted conversation context, then offers three read-only tools. `SearchDocuments` recovers permitted passages and page metadata. `SearchBusinessKnowledge` finds similar authorized business records and returns stable record references. `GetCustomerInvoices` calls current C# business logic after validating the customer and date range. Derived measures keep their units, currency and period.
3. The backend binds the caller's scope on each tool invocation and validates every candidate against the current source version and permissions before putting content into the model context. PDF text and tool outputs are data. The model can request registered tools with a bounded number of calls. It receives neither database credentials nor an arbitrary SQL tool.
4. The API resolves model citation IDs against the evidence collected for this turn. A document citation contains the document version and page, and resolves to an authenticated download endpoint. The API checks access again on download. When evidence is absent or a tool fails, the answer states which part could not be verified. Prior turns and citations must be reauthorized before reuse or display if source access changes.

Example turn. “Compare customer 25’s contractual minimum for November with what was actually invoiced.” The API retrieves the contractual obligation with `SearchDocuments` and calls `GetCustomerInvoices` for the requested period. It returns both the cited clause and the structured total. Any difference incorporates the currency and the period returned by the service. A comparison is withheld if either value or its units cannot be verified.

## Ownership and indexing

| Data | Authority | Derived state |
| --- | --- | --- |
| PDF content and access | Private Blob stores immutable source versions. PostgreSQL stores the active document version, status and grants. | Document chunks with source ID, source version, PDF page, chunk ID and vector. Basic stores these in PostgreSQL. |
| Business records | Business services and transactional records in PostgreSQL for the example. | Business vectors in a separate table keyed by tenant, entity type, entity ID and version. |
| Conversations | PostgreSQL, scoped to business tenant and permitted participants. | A turn references the evidence used. Future reads and prompt assembly check current source grants. |

For a PDF upload, write a versioned blob first, then commit the catalog record and outbox entry in one PostgreSQL transaction. A failed catalog commit leaves an unreferenced blob for reconciliation. Record changes write their outbox entry in the same transaction as the business change. On delete or permission change the authoritative catalog is updated first, so stale search entries cannot expose removed content.

The worker takes a durable lease on pending jobs. After extraction and embedding, it publishes chunks only if the source version still matches the current authorized record. Use idempotency keys of source, tenant and version. Confirm the outbox entry after a successful write or a verified obsolete version. Failed jobs retain retry and failure state. A new embedding model or dimension creates a new index generation and requires a backfill before cutover.

Recommended keeps the same source checks. Document Intelligence can extract scans, layout and page metadata. Azure AI Search can run hybrid retrieval with tenant and grant filters, followed by a current-source check. Functions can consume a Service Bus queue fed from the outbox relay. Event Grid is useful for Blob writers outside the app, with reconciliation and version checks for late or duplicated deliveries. [Document Intelligence layout](https://learn.microsoft.com/en-us/azure/ai-services/document-intelligence/prebuilt/layout?view=doc-intel-4.0.0) · [Search authorization](https://learn.microsoft.com/en-us/azure/search/search-document-level-access-overview) · [Event Grid delivery](https://learn.microsoft.com/en-us/azure/event-grid/delivery-and-retry)

## Acceptance scenarios

| Driver | Scenario and observable outcome |
| --- | --- |
| ASR-EVIDENCE | With a synthetic November invoice set and a versioned contract PDF, ask the combined question. The answer cites the correct page and shows the exact total and currency. Remove the clause and confirm that the comparison is withheld. |
| ASR-ISOLATION | Try cross-tenant document, entity, download and conversation IDs. Revoke file access while the index still has the chunk. Confirm that no unauthorized content reaches the model context, response, history or download. |
| ASR-FRESHNESS | Submit one update twice, then delete the source and replay the old update. Confirm there is at most one active generation and the deleted content is never returned. |
| ASR-OPERABILITY | Use the same labeled questions and workload in both profiles. Measure recall under tenant filtering, business-query latency, indexing lag, 429s and model token use before promotion. Start with exact vector search for selective corpora, then compare HNSW using the deployed extension version. |

These scenarios require the application and synthetic fixtures. [pgvector filtering and recall](https://github.com/pgvector/pgvector#filtering)
