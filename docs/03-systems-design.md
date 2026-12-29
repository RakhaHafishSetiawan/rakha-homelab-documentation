# 03 — Systems Design

The software side has two parts: scheduled data pipelines and a telemetry pipeline that watches the hardware. Everything runs in Docker across the three nodes.

## Data pipelines

An Airflow DAG scrapes public websites with `requests` and BeautifulSoup, cleans the data up with pandas, and writes it into PostgreSQL. Metabase then queries PostgreSQL for data analytics and dashboards.

```mermaid
flowchart LR
    Web([Public Website]) --> Airflow["Airflow<br/>requests, BeautifulSoup, pandas"]
    Airflow --> PG[(PostgreSQL)]
    PG --> Metabase
```

Grafana is kept for infrastructure observability, not business dashboards. Metabase is the analytics and dashboard layer.

## Hardware telemetry

Each node runs a `node exporter` that reports CPU, memory, disk, and other host metrics. Prometheus on Arjuna scrapes all three exporters, and Grafana displays the aggregates for observability. A custom Prometheus MCP connects Claude to Prometheus so it can help with analysis and reporting.

```mermaid
flowchart LR
    NE["node exporter (x3 nodes)"] --> Prom[Prometheus]
    Prom --> Graf[Grafana]
    Prom --> MCP[Prometheus MCP]
    MCP --> Claude
```

## Archiving and backup

n8n runs scheduled jobs that take data out of PostgreSQL and archive it to MinIO. Separately, the Citus data mart copies JSON files to MinIO for analytics backup.

```mermaid
flowchart LR
    PG[(PostgreSQL)] --> n8n[n8n scheduled job]
    n8n --> MinIO[(MinIO)]
    Mart[Citus data mart] -->|JSON files| MinIO
```

## Distributed SQL

Bima hosts two PostgreSQL + Citus clusters. The data warehouse has one coordinator and three workers; the data mart has one master and three workers. In each case, the head node takes queries and spreads them across the workers, which each hold a shard.

```mermaid
flowchart LR
    subgraph DW[Data warehouse]
        Coord[Coordinator] --> DW1[Worker 1]
        Coord --> DW2[Worker 2]
        Coord --> DW3[Worker 3]
    end
    subgraph DM[Data mart]
        Master[Master] --> DM1[Worker 1]
        Master --> DM2[Worker 2]
        Master --> DM3[Worker 3]
    end
```

## Past projects

Two components on Bima came from earlier projects and are not part of the current flows: StarRocks (an OLAP engine) and pgvector (for AI embeddings). They stay listed so the stack reflects what is installed, but they are not wired into anything here.

## Limitations

Both Citus clusters run on the single Bima machine. That is enough to simulate distribution, but it does not protect against the machine going down. StarRocks and pgvector are past projects and are not in active use in these flows.
