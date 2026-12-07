import urllib.request

from app.desktop import pick_port, start_server


def test_local_server_starts_and_stops():
    port = pick_port(5107)
    server = start_server(port)
    try:
        with urllib.request.urlopen(f"http://127.0.0.1:{port}/health", timeout=3) as response:
            body = response.read()
        assert response.status == 200
        assert b'"ok"' in body
    finally:
        server.should_exit = True
