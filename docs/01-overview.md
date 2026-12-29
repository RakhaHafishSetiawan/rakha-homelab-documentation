# 01 — Overview

This is a personal homelab built on three compact Lenovo ThinkCentre M-series tiny PCs. Each node has one job and is named after a Pandava brother: **Yudhistira** orchestrates, **Bima** stores, and **Arjuna** makes the cluster visible. Together they simulate a private enterprise data platform, covering systems design, network security, DevOps, and workflow automation.

![Line-art portraits of the three Pandava nodes](assets/node-portraits.png)

## Hardware

All three nodes run Ubuntu Server and run their services in Docker containers. They sit on a local switch/router behind a dedicated firewall appliance, with a shared monitor for local console access.

| Node | CPU | RAM | Storage |
|---|---|---|---|
| Yudhistira | Intel Core i5 Gen 7, 4 cores | 32 GB DDR4 | 512 GB SSD NVMe |
| Bima | Intel Core i5 Gen 7, 4 cores | 32 GB DDR4 | 512 GB SSD NVMe |
| Arjuna | Intel Core i6 Gen 6, 4 cores (as stated; confirm model) | 16 GB DDR4 | 128 GB SSD NVMe |

## What each node does

- **Yudhistira (orchestrator):** Airflow schedules the ETL work, with a local PostgreSQL for Airflow metadata and Redis as the Celery broker. n8n handles scheduled IT automation.
- **Bima (storage):** the data lives here. MinIO provides S3-style object storage, and two PostgreSQL + Citus clusters back the data warehouse and the data mart. StarRocks (OLAP) and pgvector (AI embeddings) are from past projects and are not part of the current flows.
- **Arjuna (visibility):** Prometheus collects metrics and Grafana visualizes them for observability. A custom Prometheus MCP lets Claude read Prometheus for reporting. Metabase handles data analytics and dashboards against the data warehouse.

See [Systems Design](03-systems-design.md) for the flows and [Network and Security](02-network-and-security.md) for how traffic reaches the cluster.

## Where the details came from

Most of this is ported from the original project document (`Homelab Portfolio - Enterprise Data Platform Simulation - Documentation.pdf`, dated August 6, 2026), with later details added by the author.

## Limitations

- Both Citus clusters sit on one physical machine, so they simulate sharding without offering high availability.
- StarRocks and pgvector are past projects, kept in the stack for context but not used in the current flows.
