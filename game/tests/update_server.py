"""A stand-in for the releases page, to try an update with real builds (tests/update.sh). Serves a folder that
tools/make_release.gd has filled, answers ranges and sends everybody on to another address first, as GitHub does.
Usage: python tests/update_server.py <folder> <port>"""
import http.server, json, os, re, sys

folder, port = sys.argv[1], int(sys.argv[2])
version = json.load(open(os.path.join(folder, "version.json")))["version"]
given = 0


class Page(http.server.BaseHTTPRequestHandler):
    def log_message(self, *a): pass

    def do_GET(self):
        global given
        if not self.path.startswith("/moved"):
            self.send_response(302)
            self.send_header("Location", "http://127.0.0.1:%d/moved%s" % (port, self.path))
            self.send_header("Content-Length", "0")
            self.end_headers()
            return
        m = re.fullmatch(r"/moved/(latest/download|download/v%s)/(SwarmPrototype\.exe|version\.json|pieces\.bin)" % re.escape(version), self.path)
        if not m:
            self.send_error(404)
            return
        path = os.path.join(folder, m[2])
        size = os.path.getsize(path)
        part = re.fullmatch(r"bytes=(\d+)-(\d+)", self.headers.get("Range", ""))
        a, b = (int(part[1]), min(int(part[2]), size - 1)) if part else (0, size - 1)
        with open(path, "rb") as f:
            f.seek(a)
            body = f.read(b - a + 1)
        self.send_response(206 if part else 200)
        if part:
            self.send_header("Content-Range", "bytes %d-%d/%d" % (a, b, size))
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)
        given += len(body)
        print("%s %d-%d, %d bytes so far" % (m[2], a, b, given), flush=True)


http.server.ThreadingHTTPServer(("127.0.0.1", port), Page).serve_forever()
