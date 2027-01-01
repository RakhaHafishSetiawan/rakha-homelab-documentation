# Private Compute Cluster

A three-node homelab that simulates an enterprise data platform on compact Lenovo ThinkCentre PCs. **Yudhistira** runs the orchestration, **Bima** holds the data, and **Arjuna** keeps an eye on the cluster's health. Everything runs on Ubuntu Server with Docker.

![The three-node cluster on a desk, with a shared monitor showing Grafana](docs/assets/cluster-hardware.jpg)

## What this demonstrates

- **Data architecture:** Designed and simulated an enterprise-style data platform split across orchestration, storage, and visibility nodes, with a Citus warehouse and data mart plus MinIO object storage.
- **Data infrastructure:** Built the cluster on three Ubuntu Server machines with Docker, giving every service its own Compose stack and environment template.
- **ETL development:** Implemented Airflow DAGs that scrape public websites with `requests` and BeautifulSoup, transform the data with pandas, and load it into PostgreSQL.
- **Workflow automation:** Automated scheduled PostgreSQL-to-MinIO archiving with n8n, alongside JSON backup from the Citus data mart.
- **Agent orchestration:** Built a custom Prometheus MCP server that exposes PromQL queries, targets, metrics, and alerts to Claude for agent-assisted monitoring and reporting.
- **DevOps:** Containerized each service as deployable infrastructure with per-service Compose files, environment templates, and setup documentation.
- **Networking:** Designed a layered access path from the internet through the router, WireGuard VPN, firewall appliance, and host-level `ufw` to each node.
- **Security:** Applied defense in depth across the network, kept credentials and real addresses out of the public repo, redacted screenshots, and added a security policy.
- **Observability:** Collected host metrics from `node exporter` instances on all three nodes with Prometheus and visualized them in Grafana.
- **Analytics and BI:** Connected Metabase to PostgreSQL for analytics and business dashboards, including the gold price dashboard.
- **Distributed SQL:** Simulated sharded PostgreSQL workloads with two Citus clusters: a data warehouse (coordinator + 3 workers) and a data mart (master + 3 workers).
- **Technical documentation:** Consolidated hardware, network, node, flow, and deployment details into one architecture reference with sanitized screenshots.

## The cluster

| Node | Role | What runs there |
|---|---|---|
| **Yudhistira** | Orchestrator | Apache Airflow, PostgreSQL (Airflow metadata), Redis, n8n |
| **Bima** | Storage | MinIO, PostgreSQL + Citus data warehouse, PostgreSQL + Citus data mart (StarRocks is a past project; pgvector is used by [private-rag-chatbot](https://github.com/RakhaHafishSetiawan/private-rag-chatbot)) |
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

## Quick start

1. Pick a stack under `nodes/<node>/<service>/`.
2. Copy `.env.example` to `.env` and fill in the placeholders.
3. Run `docker compose up -d`.

For the Citus clusters, just run `./deploy.sh` in `nodes/bima/citus/`; it creates `.env`, starts the stack, and registers every worker automatically.

This repository contains deployable infrastructure for every service, listed under [Deployable infrastructure](docs/architecture.md#deployable-infrastructure). The [architecture documentation](docs/architecture.md) covers hardware, network, nodes, data flows, and limitations. Image versions, credentials, secrets, and network binding are placeholders on purpose; real values are left out of this repo.

## Honest limitations

This is a homelab, not a production platform. Both Citus clusters live on the same physical machine (Bima), so they simulate distribution but do not provide high availability. StarRocks is a past project kept in the stack for context, and the pgvector work lives in [private-rag-chatbot](https://github.com/RakhaHafishSetiawan/private-rag-chatbot), a private RAG chatbot that pairs pgvector with Ollama; neither is part of the current flows.

## Author

Rakha H. Setiawan, Senior Data Engineer and Research Support.

## License

MIT. See [LICENSE](LICENSE).
