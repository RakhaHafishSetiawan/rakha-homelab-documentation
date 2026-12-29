# Yudhistira — Orchestrator

Yudhistira is where the scheduled work is coordinated. It runs Ubuntu Server with Docker, and each service has its own compose folder under `nodes/yudhistira/`.

| Spec | Value |
|---|---|
| CPU | Intel Core i5, Gen 7, 4 cores |
| RAM | 32 GB DDR4 |
| Storage | 512 GB SSD NVMe |

## What runs here

| Component | Purpose |
|---|---|
| Apache Airflow | Workflow scheduling and ETL orchestration |
| PostgreSQL | Airflow metadata backend |
| Redis | Task queue broker and cache |
| n8n | Low-code workflow automation |
| node exporter | Hardware and system metrics for Prometheus |

## What it does

Airflow runs the scraping DAGs. Its metadata lives in a local PostgreSQL instance, and Redis acts as the Celery broker. Airflow is set up with two Celery workers in `nodes/yudhistira/airflow/`.

n8n sits in its own stack at `nodes/yudhistira/n8n/`. It runs scheduled jobs that pull data from PostgreSQL on Bima and archive it to MinIO.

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

A `node exporter` in `nodes/yudhistira/node-exporter/` exposes host metrics for Prometheus on Arjuna.

