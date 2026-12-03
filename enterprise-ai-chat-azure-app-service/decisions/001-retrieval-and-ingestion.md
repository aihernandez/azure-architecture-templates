# ADR-001 · Shared PostgreSQL and application-owned tools

**Status** Proposed

Use PostgreSQL with pgvector for document and business retrieval in Basic, together with a durable outbox and an application-owned tool registry. Host the early worker alongside ASP.NET Core on App Service. This keeps the three business flows deployable on one application plan and minimizes replicated permissions metadata. Shared compute and storage mean vector workloads can affect live operations, and a text extractor limits document coverage.

An Azure AI Search index dedicated to documents offers independent capacity and hybrid ranking. It adds index lifecycle, permissions synchronization and operating cost. Select it when representative queries or concurrent ingestion show a material gain over the PostgreSQL baseline. The original PDF and current grants stay authoritative. For scans and complex tables, evaluate Document Intelligence independently of the search engine.

A separate queue and worker give ingestion independent throughput, retries and visibility. Keep the transactional outbox for authoritative changes. Add Service Bus and Functions when the application-hosted worker cannot meet agreed lag and latency objectives under the same workload. For uploads outside the app, add Event Grid and reconciliation against the trusted document catalog.
