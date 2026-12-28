"""ВРЕМЕННО: serve.py MBTILES PORT — карта из файла, остальное (рельеф, шрифты, значки) с рабочего бакета."""
import json, sqlite3, sys, threading, urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
sys.path.insert(0, "map")
import build_style
path, port = sys.argv[1], int(sys.argv[2])
live = build_style.CONFIG["public_base"]
build_style.CONFIG["public_base"] = f"http://127.0.0.1:{port}"
styles = {f"/styles/liberty.{l}.json": json.dumps(build_style.build(l), ensure_ascii=False).encode() for l in ("ru", "kk", "en")}
local, hits = threading.local(), {"tiles": 0, "missing": 0}
class H(BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def send(self, code, body=b"", **h):
        self.send_response(code)
        for k, v in h.items(): self.send_header(k.replace("_", "-"), v)
        self.send_header("Access-Control-Allow-Origin", "*"); self.send_header("Content-Length", str(len(body))); self.end_headers(); self.wfile.write(body)
    def do_GET(self):
        p = self.path.split("?")[0]
        if p == "/stats": return self.send(200, json.dumps(hits).encode())
        if p == "/": return self.send(200, b"<html></html>", Content_Type="text/html")
        if p in styles: return self.send(200, styles[p], Content_Type="application/json")
        if p.startswith("/tiles/"):
            z, x, y = (int(v) for v in p[7:-4].split("/"))
            if not hasattr(local, "db"): local.db = sqlite3.connect(path)
            row = local.db.execute("select tile_data from tiles where zoom_level=? and tile_column=? and tile_row=?", (z, x, (1 << z) - 1 - y)).fetchone()
            hits["tiles" if row else "missing"] += 1
            return self.send(200, row[0], Content_Encoding="gzip", Content_Type="application/x-protobuf") if row else self.send(404)
        try:
            with urllib.request.urlopen(urllib.request.Request(live + self.path, headers={"User-Agent": "curl/8"}), timeout=20) as r:
                h = {"Content_Type": r.headers.get("Content-Type", "application/octet-stream")}
                if r.headers.get("Content-Encoding"): h["Content_Encoding"] = r.headers["Content-Encoding"]
                return self.send(200, r.read(), **h)
        except Exception as e: return self.send(getattr(e, "code", 502))
ThreadingHTTPServer(("127.0.0.1", port), H).serve_forever()
