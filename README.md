# Private Compute Cluster

A three-node homelab that simulates an enterprise data platform on compact Lenovo ThinkCentre PCs. **Yudhistira** runs the orchestration, **Bima** holds the data, and **Arjuna** keeps an eye on the cluster's health. Everything runs on Ubuntu Server with Docker.

![The three-node cluster on a desk, with a shared monitor showing Grafana](docs/assets/cluster-hardware.jpg)

## What this demonstrates

Data architecture, data infrastructure, ETL development, DevOps, workflow automation, and network security.

## The cluster

| Node | Role | What runs there |
|---|---|---|
| **Yudhistira** | Orchestrator | Apache Airflow, PostgreSQL (Airflow metadata), Redis, n8n |
| **Bima** | Storage | MinIO, PostgreSQL + Citus data warehouse, PostgreSQL + Citus data mart (StarRocks and pgvector are from past projects) |
| **Arjuna** | Visibility | Prometheus, Grafana (observability), Metabase (data analytics and dashboards), Prometheus MCP, node exporter |

For hardware specs, network layers, architecture diagrams, and how data moves between nodes, see the [architecture documentation](docs/architecture.md).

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

This repository contains deployable infrastructure for every service, listed in [Deployable infrastructure](docs/architecture.md#deployable-infrastructure). Each service has its own folder under `nodes/` with a `docker-compose.yml` and `.env.example`. Copy `.env.example` to `.env`, fill in the placeholders, and run `docker compose up -d`.

Image versions, credentials, secrets, and network binding are placeholders on purpose. Real values are left out of this repo.

## Documentation

- [Architecture](docs/architecture.md) — overview, hardware, network, nodes, data flows, and limitations.

## Honest limitations

This is a homelab, not a production platform. Both Citus clusters live on the same physical machine (Bima), so they simulate distribution but do not provide high availability. StarRocks and pgvector are past projects kept in the stack for context; they are not part of the current flows.

## Author

Rakha H. Setiawan, Senior Data Engineer and Research Support.

## License

MIT. See [LICENSE](LICENSE).
