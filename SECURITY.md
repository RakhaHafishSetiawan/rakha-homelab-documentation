# Security

This is a personal homelab documentation repository. It describes a private cluster, so some details are intentionally left out.

## What is intentionally omitted

- Passwords, API keys, tokens, SSH keys, WireGuard configs, and encryption keys
- Real IP addresses, DDNS hostnames, VPN endpoints, MAC addresses, and exact firewall rules
- Airflow, n8n, MinIO, PostgreSQL/Citus, Grafana, and Metabase credentials
- Real database connection strings and datasource URLs

All compose files use `.env.example` placeholders. Placeholder addresses use the private `10.0.0.x` range. Screenshots have been checked for hostnames, IPs, and usernames before being added to `docs/assets/`.

## Reporting a problem

If you find a secret or private detail that was accidentally published, please report it privately through GitHub Security Advisories on this repository so it can be removed.
