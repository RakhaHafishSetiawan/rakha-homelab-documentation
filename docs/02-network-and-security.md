# 02 — Network and Security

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

Both firewall layers are shown: the appliance in front and host-level `ufw` behind it.

The 2FA mechanism is intentionally undisclosed. Real IP addresses, VPN endpoints, DDNS hostnames, ports, and keys are also left out of this repo. Placeholder addresses use `10.0.0.x`.
