# Arjuna — Visibility

Arjuna keeps an eye on the cluster. It runs Ubuntu Server with Docker, and each service has its own compose folder under `nodes/arjuna/`.

| Spec | Value |
|---|---|
| CPU | Intel Core i6, Gen 6, 4 cores (as stated; confirm model) |
| RAM | 16 GB DDR4 |
| Storage | 128 GB SSD NVMe |

## What runs here

| Component | Purpose |
|---|---|
| Prometheus | Metrics collection and time-series storage |
| Grafana | Observability dashboards |
| Metabase | Data analytics and dashboards |
| node exporter | Hardware and system metrics exporter |

## What it does

Prometheus (`nodes/arjuna/prometheus/`) scrapes the `node exporter` on all three nodes and stores the time series. Grafana (`nodes/arjuna/grafana/`) visualizes that telemetry for infrastructure observability. A custom Prometheus MCP connects Claude to Prometheus for analysis and natural-language reporting on cluster health.

Metabase (`nodes/arjuna/metabase/`) is separate from observability. It connects to the data warehouse and gives users a place to run analytics and build business dashboards.

```mermaid
flowchart LR
    NE["node exporter (x3)"] --> Prom[Prometheus]
    Prom --> Graf[Grafana]
    Prom --> MCP[Prometheus MCP]
    MCP --> Claude
```

Arjuna's own exporter sits in `nodes/arjuna/node-exporter/`.

## Limitations

This page covers what Arjuna is responsible for. Dashboard definitions live in a later phase.
