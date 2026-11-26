#!/usr/bin/env python3
"""Captive-ответчик: на любой запрос к AP_IP:80 отдаёт ровно тот HTML, что ждёт iOS (Success). Слушает только адрес точки."""
import http.server, json, os, time

BODY = b"<HTML><HEAD><TITLE>Success</TITLE></HEAD><BODY>Success</BODY></HTML>"
AP_IP = os.environ.get("AP_IP", "10.77.0.1")
LOG = os.environ.get("LOG_FILE", "./state/logs/http80.jsonl")
os.makedirs(os.path.dirname(LOG), exist_ok=True)


class H(http.server.BaseHTTPRequestHandler):
    def _r(self):
        with open(LOG, "a") as f:
            f.write(json.dumps({"t": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()), "src": self.client_address[0],
                                "m": self.command, "host": self.headers.get("Host"), "path": self.path,
                                "ua": self.headers.get("User-Agent")}) + "\n")
        self.send_response(200)
        self.send_header("Content-Type", "text/html")
        self.send_header("Content-Length", str(len(BODY)))
        self.end_headers()
        if self.command != "HEAD":
            self.wfile.write(BODY)

    do_GET = do_HEAD = do_POST = _r

    def log_message(self, *a):
        pass


http.server.ThreadingHTTPServer((AP_IP, 80), H).serve_forever()
