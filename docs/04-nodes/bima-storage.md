# Bima — Storage

Bima is where the data lives. It runs Ubuntu Server with Docker, and each service has its own compose folder under `nodes/bima/`.

| Spec | Value |
|---|---|
| CPU | Intel Core i5, Gen 7, 4 cores |
| RAM | 32 GB DDR4 |
| Storage | 512 GB SSD NVMe |

## What runs here

| Component | Purpose |
|---|---|
| MinIO | S3-compatible object storage |
| PostgreSQL + Citus (data warehouse) | 1 coordinator + 3 workers |
| PostgreSQL + Citus (data mart) | 1 master + 3 workers |
| node exporter | Hardware and system metrics for Prometheus |

Past projects, still installed but not part of the current flows:

| Component | Purpose |
|---|---|
| StarRocks | OLAP analytical query engine |
| pgvector | Vector search for AI embeddings |

## The two Citus clusters

The data warehouse and the data mart are separate PostgreSQL + Citus clusters, both in `nodes/bima/citus/`. Each head node receives queries and distributes them across three workers that hold shards.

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

## How the data moves around

- Airflow on Yudhistira loads structured data into PostgreSQL, and Metabase queries it for analytics and dashboards.
- n8n on Yudhistira archives data to MinIO.
- The data mart copies JSON files to MinIO for analytics backup.
- A `node exporter` in `nodes/bima/node-exporter/` exposes host metrics for Prometheus.

MinIO lives in `nodes/bima/minio/`.

## Limitations

Both Citus clusters run on this one machine, so they simulate distribution but do not provide high availability. StarRocks and pgvector are past projects and are not in active use.

