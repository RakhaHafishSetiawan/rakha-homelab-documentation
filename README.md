# Private Compute Cluster

A three-node homelab that simulates an enterprise data platform on compact Lenovo ThinkCentre PCs. **Yudhistira** runs the orchestration, **Bima** holds the data, and **Arjuna** keeps an eye on the cluster's health. Everything runs on Ubuntu Server with Docker.

![The three-node cluster on a desk, with a shared monitor showing Grafana](docs/assets/cluster-hardware.jpg)

## Network path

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

All external access goes through the VPN, then the firewall appliance, then `ufw` on each host. The 2FA mechanism is deliberately not described here.

## What this demonstrates

Data architecture, data infrastructure, ETL development, DevOps, workflow automation, and network security.

## The nodes

| Node | Role | What runs there |
|---|---|---|
| **Yudhistira** | Orchestrator | Apache Airflow, PostgreSQL (Airflow metadata), Redis, n8n |
| **Bima** | Storage | MinIO, PostgreSQL + Citus data warehouse, PostgreSQL + Citus data mart (StarRocks and pgvector are from past projects) |
| **Arjuna** | Visibility | Prometheus, Grafana (observability), Metabase (data analytics and dashboards), node exporter |

| Node | CPU | RAM | Storage |
|---|---|---|---|
| Yudhistira | Intel Core i5 Gen 7, 4 cores | 32 GB DDR4 | 512 GB SSD NVMe |
| Bima | Intel Core i5 Gen 7, 4 cores | 32 GB DDR4 | 512 GB SSD NVMe |
| Arjuna | Intel Core i6 Gen 6, 4 cores (as stated; confirm model) | 16 GB DDR4 | 128 GB SSD NVMe |

## How it fits together

There are four main flows.

**1. Scraping ETL and analytics.** Airflow on Yudhistira scrapes public websites with `requests` and BeautifulSoup, transforms the data with pandas, and loads it into PostgreSQL. Metabase queries PostgreSQL for data analytics and dashboards.

```mermaid
flowchart LR
    Web([Public Website]) --> Airflow["Airflow<br/>requests, BeautifulSoup, pandas"]
    Airflow --> PG[(PostgreSQL)]
    PG --> Metabase
```

**2. Telemetry.** Every node runs a `node exporter`. Prometheus on Arjuna scrapes them all, Grafana displays the results for observability, and a custom Prometheus MCP connects Claude to Prometheus for AI-assisted reporting.

```mermaid
flowchart LR
    NE["node exporter (x3)"] --> Prom[Prometheus]
    Prom --> Graf[Grafana]
    Prom --> MCP[Prometheus MCP]
    MCP --> Claude
```

**3. Archiving and backup.** n8n moves data from PostgreSQL to MinIO on a schedule. The Citus data mart also copies JSON files to MinIO for analytics backup.

```mermaid
flowchart LR
    PG[(PostgreSQL)] --> n8n[n8n scheduled job]
    n8n --> MinIO[(MinIO)]
    Mart[Citus data mart] -->|JSON files| MinIO
```

**4. Distributed SQL.** Bima runs two PostgreSQL + Citus clusters: a data warehouse (one coordinator, three workers) and a data mart (one master, three workers).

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

## Screenshots

The Airflow DAG for the scraping job:

![Airflow DAG run view](docs/assets/airflow-dag.png)

The Metabase dashboard for gold price analytics:

![Metabase Gold Prices Evolution dashboard](docs/assets/metabase-dashboard.png)

The n8n workflow that archives data to MinIO:

![n8n Postgres-to-S3 workflow](docs/assets/n8n-backup-workflow.png)

Claude reading Prometheus metrics through the custom MCP while the Grafana observability dashboard sits alongside it:

![Claude and Grafana cluster statistics side by side](docs/assets/grafana-claude-observability.png)

## Compose files

Each service has its own folder under `nodes/` with a `docker-compose.yml` and `.env.example`, for example `nodes/yudhistira/airflow/`, `nodes/arjuna/prometheus/`, and `nodes/arjuna/metabase/`. Copy `.env.example` to `.env`, fill in the placeholders, and run `docker compose up -d`.

Image versions, credentials, secrets, and network binding are placeholders on purpose. Real values are left out of this repo.

## Documentation

- [Overview](docs/01-overview.md)
- [Network and Security](docs/02-network-and-security.md)
- [Systems Design](docs/03-systems-design.md)
- Nodes: [Yudhistira](docs/04-nodes/yudhistira-orchestrator.md), [Bima](docs/04-nodes/bima-storage.md), [Arjuna](docs/04-nodes/arjuna-visibility.md)

## Honest limitations

This is a homelab, not a production platform. Both Citus clusters live on the same physical machine (Bima), so they simulate distribution but do not provide high availability. StarRocks and pgvector are past projects kept in the stack for context; they are not part of the current flows.

## Author

Rakha H. Setiawan, Senior Data Engineer and Research Support.

## License

MIT. See [LICENSE](LICENSE).
