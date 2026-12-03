# Service limits and sizing inputs

The figures below are provider constraints for the named configuration. Application policies, customer demand and service objectives are separate inputs.

| Service | Published limit or behavior | Design implication |
| --- | --- | --- |
| App Service for Linux | An idle HTTP request may time out at about **240 seconds**. [Microsoft Learn](https://learn.microsoft.com/en-us/troubleshoot/azure/app-service/web-request-times-out-app-service) | Run extraction and reindexing asynchronously. Set a separate, shorter chat deadline based on the agreed interaction target. |
| Azure OpenAI | Quota is allocated by subscription, region, model and deployment type. TPM and RPM depend on the selected deployment. [Quotas and limits](https://learn.microsoft.com/en-us/azure/foundry/openai/quotas-limits) · [Regional model availability](https://learn.microsoft.com/en-us/azure/foundry/foundry-models/concepts/models-sold-directly-by-azure-region-availability?pivots=standard) | Size chat and embeddings separately, account for prompt plus tool outputs, bound worker concurrency and retry transient throttling with backoff. Confirm suitability and model lifecycle at rollout. |
| pgvector HNSW | **2,000 dimensions** for indexed `vector` and **4,000** for `halfvec`; approximate filtering can reduce recall. [pgvector index and filtering behavior](https://github.com/pgvector/pgvector#hnsw) | The example uses `vector(1536)`. Verify model output and the installed extension. Compare filtered exact retrieval with ANN before adding an approximate index. |
| Azure AI Search | Maximum push-indexing payload of **16 MB**. Vector capacity depends on the tier, region and service creation date for dedicated services. [Service limits](https://learn.microsoft.com/en-us/azure/search/search-limits-quotas-capacity) | Batch by payload size and measure the actual vector footprint of the PDF corpus before selecting partitions. |
| Document Intelligence S0 | PDF/TIFF analysis supports up to **2,000 pages**; the paid-tier document size limit is **500 MB**. [Document Intelligence v4.0 model overview](https://learn.microsoft.com/en-us/azure/ai-services/document-intelligence/model-overview?view=doc-intel-4.0.0) | Set the app's file limits based on the workload. Preserve original page references when splitting files. |
| Event Grid | Delivery can be repeated and ordering is unspecified. [Delivery and retry](https://learn.microsoft.com/en-us/azure/event-grid/delivery-and-retry) | Treat an event as a signal. Use source version and current status to decide what to index. |
| Service Bus Standard | Maximum message or batch size of **256 KB**. [Service Bus quotas](https://learn.microsoft.com/en-us/azure/service-bus-messaging/service-bus-quotas#messaging-quotas) | Send a source ID, tenant, operation and version. Retrieve contents from the authorized source. |

## Inputs for sizing and cost

Measure peak active chat turns and tokens per turn; original PDF count, size, page counts and OCR share; change rates and reindex volume; vector count and recall per tenant; retention and downloads; and desired availability, latency and indexing lag. Use the same workload to compare profiles. Basic carries App Service, PostgreSQL compute and storage, model tokens, Blob operations and storage, Private Link, DNS and logs. Recommended may add OCR pages, Search capacity, queue operations and worker compute. Pricing remains unquoted until the chosen region, meters and usage can be sent to the owner estimator.

[Unpriced workload inputs](../costs/workload-requests.yaml)
