# IoT Databricks diagrams

The [semantic model](model.yaml) binds the relationships to the editable draw.io source. SVG and PNG are exports of the same source. [Azure icon and style provenance](provenance.json).

| View | Question | Editable | SVG | PNG |
|---|---|---|---|---|
| C4 level 1 · Context | Which actors and systems interact with TIIP? | [draw.io](context.drawio) | [SVG](../assets/context.svg) | [PNG](../assets/context.png) |
| C4 level 2 · Containers | Where do intake, streaming, storage and notifications run? | [draw.io](containers.drawio) | [SVG](../assets/containers.svg) | [PNG](../assets/containers.png) |
| C4 level 3 · Components | Where do validation, settlement, persistence and workflow execution happen? | [draw.io](components.drawio) | [SVG](../assets/components.svg) | [PNG](../assets/components.png) |
| Azure · Basic | How does the pilot reach existing Kafka? | [draw.io](deployment-basic.drawio) | [SVG](../assets/deployment-basic.svg) | [PNG](../assets/deployment-basic.png) |
| Azure · Recommended | Where are private endpoints and the Event Hubs path? | [draw.io](deployment-recommended.drawio) | [SVG](../assets/deployment-recommended.svg) | [PNG](../assets/deployment-recommended.png) |

![Azure deployment diagram for the Recommended profile](../assets/deployment-recommended.png)
