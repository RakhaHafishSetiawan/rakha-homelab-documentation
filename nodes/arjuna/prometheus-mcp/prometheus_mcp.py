import os
from dotenv import load_dotenv
import httpx
from fastmcp import FastMCP

load_dotenv()

mcp = FastMCP("prometheus-monitor")

PROMETHEUS_ADDRESS = os.getenv("PROMETHEUS_ADDRESS", "localhost")
PROMETHEUS_PORT = os.getenv("PROMETHEUS_PORT", "9090")
BASE_URL = f"http://{PROMETHEUS_ADDRESS}:{PROMETHEUS_PORT}"


def get_client():
    return httpx.Client(base_url=BASE_URL, timeout=30.0)


@mcp.tool()
def query_instant(query: str, time: str = "") -> dict:
    """
    Execute an instant PromQL query.

    Args:
        query: PromQL query string (e.g. 'up', 'rate(http_requests_total[5m])')
        time: Optional evaluation timestamp in RFC 3339 or Unix format
    """
    try:
        params = {"query": query}
        if time:
            params["time"] = time

        with get_client() as client:
            response = client.get("/api/v1/query", params=params)
            response.raise_for_status()
            data = response.json()

            if data.get("status") != "success":
                return {"status": "error", "message": data.get("error", "Unknown error")}

            results = []
            for result in data.get("data", {}).get("result", []):
                results.append({
                    "metric": result.get("metric", {}),
                    "value": result.get("value", []),
                })

            return {
                "status": "success",
                "query": query,
                "count": len(results),
                "results": results,
            }
    except Exception as e:
        return {"status": "error", "message": f"Instant query failed: {str(e)}"}


@mcp.tool()
def query_range(query: str, start: str, end: str, step: str = "15s") -> dict:
    """
    Execute a range PromQL query over a custom date range.

    Args:
        query: PromQL query string (e.g. 'rate(http_requests_total[5m])')
        start: Start timestamp in RFC 3339 (e.g. '2026-07-01T00:00:00Z') or Unix seconds
        end: End timestamp in RFC 3339 or Unix seconds
        step: Query resolution step width (default: '15s', also accepts seconds like '60')
    """
    try:
        params = {
            "query": query,
            "start": start,
            "end": end,
            "step": step,
        }

        with get_client() as client:
            response = client.get("/api/v1/query_range", params=params)
            response.raise_for_status()
            data = response.json()

            if data.get("status") != "success":
                return {"status": "error", "message": data.get("error", "Unknown error")}

            results = []
            for result in data.get("data", {}).get("result", []):
                values = result.get("values", [])
                results.append({
                    "metric": result.get("metric", {}),
                    "values": values,
                    "points": len(values),
                })

            return {
                "status": "success",
                "query": query,
                "start": start,
                "end": end,
                "step": step,
                "series_count": len(results),
                "results": results,
            }
    except Exception as e:
        return {"status": "error", "message": f"Range query failed: {str(e)}"}


@mcp.tool()
def list_targets() -> dict:
    """
    List all Prometheus scrape targets and their health status.
    """
    try:
        with get_client() as client:
            response = client.get("/api/v1/targets")
            response.raise_for_status()
            data = response.json()

            if data.get("status") != "success":
                return {"status": "error", "message": data.get("error", "Unknown error")}

            targets = []
            for target in data.get("data", {}).get("activeTargets", []):
                targets.append({
                    "scrape_url": target.get("scrapeUrl", ""),
                    "health": target.get("health", ""),
                    "labels": target.get("labels", {}),
                    "last_error": target.get("lastError", ""),
                    "last_scrape": target.get("lastScrape", ""),
                })

            return {
                "status": "success",
                "count": len(targets),
                "targets": targets,
            }
    except Exception as e:
        return {"status": "error", "message": f"Failed to list targets: {str(e)}"}


@mcp.tool()
def list_metrics() -> dict:
    """
    List all available metric names in Prometheus.
    """
    try:
        with get_client() as client:
            response = client.get("/api/v1/label/__name__/values")
            response.raise_for_status()
            data = response.json()

            if data.get("status") != "success":
                return {"status": "error", "message": data.get("error", "Unknown error")}

            metrics = data.get("data", [])

            return {
                "status": "success",
                "count": len(metrics),
                "metrics": metrics,
            }
    except Exception as e:
        return {"status": "error", "message": f"Failed to list metrics: {str(e)}"}


@mcp.tool()
def get_alerts() -> dict:
    """
    Get all active firing alerts from Prometheus Alertmanager.
    """
    try:
        with get_client() as client:
            response = client.get("/api/v1/alerts")
            response.raise_for_status()
            data = response.json()

            if data.get("status") != "success":
                return {"status": "error", "message": data.get("error", "Unknown error")}

            alerts = []
            for alert in data.get("data", {}).get("alerts", []):
                alerts.append({
                    "labels": alert.get("labels", {}),
                    "annotations": alert.get("annotations", {}),
                    "state": alert.get("state", ""),
                    "active_at": alert.get("activeAt", ""),
                })

            return {
                "status": "success",
                "count": len(alerts),
                "alerts": alerts,
            }
    except Exception as e:
        return {"status": "error", "message": f"Failed to get alerts: {str(e)}"}


if __name__ == "__main__":
    mcp.run()
