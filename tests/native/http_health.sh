#!/usr/bin/env bash
set -euo pipefail
python - "$1" <<'PY'
import socket, subprocess, sys, time
cases = [
    (b"GET /health HTTP/1.1\r\nHost: localhost\r\n\r\n", 200, b"true"),
    (b"GET /missing HTTP/1.1\r\nX-Test: GET /health HTTP/1.1\r\n\r\n", 404, b"false"),
    (b"GET /health HTTP/1.1\r\nX-Test: " + b"x" * 1100 + b"\r\n\r\n", 413, b"false"),
]
with subprocess.Popen([sys.argv[1]]) as server:
    try:
        for request, status, expected in cases:
            for attempt in range(100):
                if server.poll() is not None:
                    raise SystemExit(f"server exited early: {server.returncode}")
                try:
                    sock = socket.create_connection(("127.0.0.1", 18778), timeout=2)
                    break
                except OSError:
                    if attempt == 99:
                        raise
                    time.sleep(.05)
            with sock:
                sock.sendall(request)
                data = b""
                while part := sock.recv(4096):
                    data += part
                    if len(data) > 4096:
                        raise SystemExit("response exceeds fixture size")
            headers, _, body = data.partition(b"\r\n\r\n")
            lines = headers.lower().split(b"\r\n")
            if not lines[0].startswith(f"http/1.1 {status} ".encode()) or body != expected:
                raise SystemExit(f"unexpected response for {status}: {data!r}")
            for field in [b"content-type: application/json", b"connection: close",
                          f"content-length: {len(body)}".encode()]:
                if field not in lines:
                    raise SystemExit(f"missing header {field!r}")
            print(f"HTTP {status} OK")
        if server.wait(timeout=7) != 42:
            raise SystemExit(f"server failed: {server.returncode}")
    finally:
        if server.poll() is None:
            server.kill()
PY
