from fastapi.testclient import TestClient

from app.main import app

client = TestClient(app)


def test_root_reports_service_and_version():
    body = client.get("/").json()
    assert body["service"] == "demo-api"
    assert "version" in body


def test_probes_are_healthy():
    assert client.get("/healthz").json() == {"status": "ok"}
    assert client.get("/readyz").json() == {"status": "ready"}


def test_get_order_returns_order():
    response = client.get("/api/orders/42")
    assert response.status_code == 200
    assert response.json()["order_id"] == 42


def test_unknown_order_returns_404():
    assert client.get("/api/orders/0").status_code == 404


def test_metrics_use_route_template_not_raw_path():
    client.get("/api/orders/7")
    client.get("/api/orders/8")
    text = client.get("/metrics").text
    assert 'path="/api/orders/{order_id}"' in text
    assert 'path="/api/orders/7"' not in text


def test_probes_are_not_counted_in_metrics():
    client.get("/healthz")
    text = client.get("/metrics").text
    assert 'path="/healthz"' not in text
