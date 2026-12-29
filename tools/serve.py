"""Serve build/web. Uso: serve.py [porta] [--wifi]   senza --wifi risponde solo a questo computer."""
import functools, http.server, os, sys
port = next((int(a) for a in sys.argv[1:] if a.isdigit()), 8060)
host = "0.0.0.0" if "--wifi" in sys.argv else "127.0.0.1"
class Handler(http.server.SimpleHTTPRequestHandler):
    def end_headers(self):
        self.send_header("Cache-Control", "no-store")
        super().end_headers()
    def log_message(self, *args):
        pass
folder = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "build", "web")
print(f"http://localhost:{port}", flush=True)
http.server.ThreadingHTTPServer((host, port), functools.partial(Handler, directory=folder)).serve_forever()
