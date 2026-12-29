"""AutoOps demo API.

A small service that the platform deploys, monitors, breaks on purpose and heals.
It exposes health probes for Kubernetes and Prometheus metrics for observability.
"""

from __future__ import annotations

import os
import random
import time

from fastapi import FastAPI, HTTPException, Request, Response
from prometheus_client import CONTENT_TYPE_LATEST, Counter, Histogram, generate_latest

SERVICE_NAME = os.getenv("SERVICE_NAME", "demo-api")
VERSION = os.getenv("APP_VERSION", "dev")

REQUESTS = Counter(
    "http_requests_total",
    "Total HTTP requests",
    ["method", "path", "status"],
)
LATENCY = Histogram(
    "http_request_duration_seconds",
    "HTTP request latency in seconds",
    ["method", "path"],
    buckets=(0.005, 0.01, 0.025, 0.05, 0.1, 0.25, 0.5, 1.0, 2.5, 5.0),
)

app = FastAPI(title="AutoOps Demo API", version=VERSION)

# Paths excluded from metrics so probes and scrapes don't drown out real traffic.
_UNTRACKED = {"/metrics", "/healthz", "/readyz"}


@app.middleware("http")
async def record_metrics(request: Request, call_next):
    path = request.url.path
    if path in _UNTRACKED:
        return await call_next(request)

    start = time.perf_counter()
    status = 500
    try:
        response = await call_next(request)
        status = response.status_code
        return response
    finally:
        # Use the route template (e.g. /api/orders/{order_id}) to keep label cardinality low.
        route = request.scope.get("route")
        label = getattr(route, "path", path)
        LATENCY.labels(request.method, label).observe(time.perf_counter() - start)
        REQUESTS.labels(request.method, label, str(status)).inc()


@app.get("/")
def root() -> dict:
    return {"service": SERVICE_NAME, "version": VERSION}


@app.get("/healthz")
def healthz() -> dict:
    """Liveness probe: the process is up."""
    return {"status": "ok"}


@app.get("/readyz")
def readyz() -> dict:
    """Readiness probe: the service can take traffic."""
    return {"status": "ready"}


@app.get("/metrics")
def metrics() -> Response:
    return Response(generate_latest(), media_type=CONTENT_TYPE_LATEST)


@app.get("/api/orders/{order_id}")
def get_order(order_id: int) -> dict:
    """Simulated business endpoint with realistic, slightly variable latency."""
    if order_id <= 0:
        raise HTTPException(status_code=404, detail="order not found")
    time.sleep(random.uniform(0.005, 0.03))
    return {"order_id": order_id, "status": "shipped", "served_by": os.getenv("HOSTNAME", "local")}
