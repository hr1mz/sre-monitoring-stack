import json
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.request import urlopen


def stream(event):
    line = event["commonLabels"]["alertname"] + " " + event["status"]
    return {"streams": [{"stream": {"job": "alerts"}, "values": [[str(time.time_ns()), line]]}]}


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        try:
            with urlopen("http://target/", timeout=2) as response:
                ready = int(response.status == 200)
        except OSError:
            ready = 0
        self.send_response(200)
        self.send_header("Content-Type", "text/plain; version=0.0.4")
        self.end_headers()
        self.wfile.write(f"site_ready {ready}\n".encode())

    def do_POST(self):
        event = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
        from urllib.request import Request
        request = Request("http://loki:3100/loki/api/v1/push",
                          json.dumps(stream(event)).encode(), {"Content-Type": "application/json"})
        try:
            with urlopen(request, timeout=4):
                self.send_response(204)
        except OSError:
            self.send_response(503)
        self.end_headers()


if __name__ == "__main__":
    ThreadingHTTPServer(("", 8000), Handler).serve_forever()
