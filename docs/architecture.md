# Architecture

This is a personal homelab built on three compact Lenovo ThinkCentre M-series tiny PCs. Each node runs Ubuntu Server and Docker, and each is named after a Pandava brother: **Yudhistira** orchestrates, **Bima** stores, and **Arjuna** makes the cluster visible. Together they simulate a private enterprise data platform and cover systems design, data engineering, DevOps, workflow automation, and network security.

![Line-art portraits of the three Pandava nodes](assets/node-portraits.png)

## Hardware

| Node | Role | CPU | RAM | Storage |
|---|---|---|---|---|
| Yudhistira | Orchestrator | Intel Core i5 Gen 7, 4 cores | 32 GB DDR4 | 512 GB SSD NVMe |
| Bima | Storage | Intel Core i5 Gen 7, 4 cores | 32 GB DDR4 | 512 GB SSD NVMe |
| Arjuna | Visibility | Intel Core i6 Gen 6, 4 cores (as stated; confirm model) | 16 GB DDR4 | 128 GB SSD NVMe |

The nodes sit on a local switch and router behind a dedicated firewall appliance, with a shared monitor for local console access.

Most of this is ported from the original project document (`Homelab Portfolio - Enterprise Data Platform Simulation - Documentation.pdf`, dated August 6, 2026), with later details added by the author.

## Network and security

Traffic enters from the internet and has to pass four layers before it reaches a service: the home router, the WireGuard VPN, a dedicated firewall appliance, and `ufw` on each Ubuntu Server node.

```mermaid
flowchart LR
    Internet([Internet]) --> Router[Modem & Router]
    Router --> VPN["WireGuard VPN<br/>(+ 2FA)"]
    VPN --> FW[Firewall appliance]
    FW --> UFW{"ufw on each node"}
    UFW --> Y[Yudhistira<br/>Orchestrator]
    UFW --> B[Bima<br/>Storage]
    UFW --> A[Arjuna<br/>Visibility]
```

Both firewall layers are shown: the appliance in front and host-level `ufw` behind it. The 2FA mechanism is intentionally undisclosed. Real IP addresses, VPN endpoints, DDNS hostnames, ports, and keys are left out of this repo; placeholder addresses use `10.0.0.x`.

## Nodes

Each service lives in its own compose folder under `nodes/<node>/<service>/`, with a `docker-compose.yml` and `.env.example`.

### Yudhistira — Orchestrator

Yudhistira coordinates the scheduled work. Its compose folders live under `nodes/yudhistira/`.

| Component | Purpose |
|---|---|
| Apache Airflow | Workflow scheduling and ETL orchestration, with two Celery workers |
| PostgreSQL | Airflow metadata backend |
| Redis | Celery broker and cache |
| n8n | Low-code workflow automation and scheduled archiving |
| node exporter | Host metrics for Prometheus |

Airflow runs the scraping DAGs and stores its metadata in local PostgreSQL, with Redis acting as the Celery broker. n8n pulls data from PostgreSQL on Bima and archives it to MinIO. The `node exporter` exposes host metrics for Prometheus on Arjuna.

```mermaid
flowchart LR
    subgraph Y[Yudhistira]
        AF[Airflow + 2 workers]
        PG[(PostgreSQL)]
        RD[(Redis)]
        N8N[n8n]
    end
    AF --> PG
    AF --> RD
    N8N --> PG
```

### Bima — Storage

Bima is where the data lives. Its compose folders live under `nodes/bima/`.

| Component | Purpose |
|---|---|
| MinIO | S3-compatible object storage |
| PostgreSQL + Citus (data warehouse) | 1 coordinator + 3 workers |
| PostgreSQL + Citus (data mart) | 1 master + 3 workers |
| node exporter | Host metrics for Prometheus |

The data warehouse and data mart are separate PostgreSQL + Citus clusters in `nodes/bima/citus/`. Each head node receives queries and distributes them across three workers that hold shards. The coordinator is published on host port `5432` (`DW_POSTGRES_PORT`) and the data mart master on `5433` (`DM_POSTGRES_PORT`), both bound to `127.0.0.1` by default via `CITUS_BIND_ADDRESS`; workers remain internal on port `5432`.

Run `nodes/bima/citus/deploy.sh` to create `.env` if missing, start the stack, wait for all eight containers to become healthy, and register each worker with its coordinator or master automatically. The script is idempotent, so re-running it skips workers that are already registered.

```mermaid
flowchart LR
    subgraph DW[Data warehouse]
        Coord[Coordinator] --> DW1[Worker 1<br/>Citus shard]
        Coord --> DW2[Worker 2<br/>Citus shard]
        Coord --> DW3[Worker 3<br/>Citus shard]
    end
    subgraph DM[Data mart]
        Master[Master] --> DM1[Worker 1<br/>Citus shard]
        Master --> DM2[Worker 2<br/>Citus shard]
        Master --> DM3[Worker 3<br/>Citus shard]
    end
```

StarRocks (an OLAP engine) came from an earlier project and is still installed on Bima for context. The pgvector work lives in the separate [private-rag-chatbot](https://github.com/RakhaHafishSetiawan/private-rag-chatbot) project, which pairs pgvector with Ollama for a private RAG chatbot. Neither is wired into the current homelab flows.

### Arjuna — Visibility

Arjuna keeps an eye on the cluster. Its compose folders live under `nodes/arjuna/`.

| Component | Purpose |
|---|---|
| Prometheus | Metrics collection and time-series storage |
| Grafana | Observability dashboards |
| Metabase | Data analytics and business dashboards |
| Prometheus MCP | Lets Claude query Prometheus for analysis and reporting |
| node exporter | Host metrics for Prometheus |

Prometheus scrapes the `node exporter` on all three nodes, and Grafana visualizes that telemetry for infrastructure observability. The custom Prometheus MCP in `nodes/arjuna/prometheus-mcp/` connects Claude to Prometheus for analysis and natural-language reporting on cluster health.

Metabase is separate from observability. It queries PostgreSQL and gives users a place to run analytics and build business dashboards; Grafana is kept for infrastructure telemetry, not business dashboards.

## How the data moves

### Scraping ETL and analytics

Airflow on Yudhistira scrapes public websites with `requests` and BeautifulSoup, cleans the data with pandas, and loads it into PostgreSQL. Metabase then queries PostgreSQL for analytics and dashboards.

```mermaid
flowchart LR
    Web([Public Website]) --> Airflow["Airflow<br/>requests, BeautifulSoup, pandas"]
    Airflow --> PG[(PostgreSQL)]
    PG --> Metabase
```

### Hardware telemetry

Each node runs a `node exporter` reporting CPU, memory, disk, and other host metrics. Prometheus on Arjuna scrapes all three exporters, Grafana displays the aggregates, and the Prometheus MCP lets Claude read Prometheus for reporting.

```mermaid
flowchart LR
    NE["node exporter (x3)"] --> Prom[Prometheus]
    Prom --> Graf[Grafana]
    Prom --> MCP[Prometheus MCP]
    MCP --> Claude
```

### Archiving and backup

n8n runs scheduled jobs that take data out of PostgreSQL and archive it to MinIO. Separately, the Citus data mart copies JSON files to MinIO for analytics backup.

```mermaid
flowchart LR
    PG[(PostgreSQL)] --> n8n[n8n scheduled job]
    n8n --> MinIO[(MinIO)]
    Mart[Citus data mart] -->|JSON files| MinIO
```

## Deployable infrastructure

This repository contains deployable infrastructure: a Docker Compose stack and environment template for each service, plus the custom Prometheus MCP server with its own Dockerfile and requirements.

| Node | Path | Stack |
|---|---|---|
| Yudhistira | `nodes/yudhistira/airflow/` | Airflow webserver, scheduler, two Celery workers, PostgreSQL, Redis |
| Yudhistira | `nodes/yudhistira/n8n/` | n8n |
| Yudhistira | `nodes/yudhistira/node-exporter/` | node exporter |
| Bima | `nodes/bima/minio/` | MinIO |
| Bima | `nodes/bima/citus/` | Citus data warehouse (coordinator + 3 workers) and data mart (master + 3 workers) |
| Bima | `nodes/bima/node-exporter/` | node exporter |
| Arjuna | `nodes/arjuna/prometheus/` | Prometheus |
| Arjuna | `nodes/arjuna/grafana/` | Grafana |
| Arjuna | `nodes/arjuna/metabase/` | Metabase |
| Arjuna | `nodes/arjuna/prometheus-mcp/` | Custom Prometheus MCP server for Claude |
| Arjuna | `nodes/arjuna/node-exporter/` | node exporter |

## Deployment layout

Every service has its own folder under `nodes/` with a `docker-compose.yml` and `.env.example`. Copy `.env.example` to `.env`, fill in the placeholders, and run `docker compose up -d`. The Citus stack also includes `nodes/bima/citus/deploy.sh` for one-command setup, including automatic worker registration.

Image versions, credentials, secrets, and network binding are placeholders on purpose. Real values are left out of this repo.

## Limitations

This is a homelab, not a production platform. Both Citus clusters live on the same physical machine (Bima), so they simulate distribution but do not provide high availability. StarRocks is a past project kept in the stack for context, and the pgvector work lives in [private-rag-chatbot](https://github.com/RakhaHafishSetiawan/private-rag-chatbot) (pgvector + Ollama); neither is part of the current flows.
