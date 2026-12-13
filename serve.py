"""Serve only exported game files over loopback. No network downloads."""
import argparse
import errno
import http.server
from pathlib import Path
import subprocess
from urllib.parse import urlsplit

root=Path(__file__).resolve().parent/"build"
class Game(http.server.SimpleHTTPRequestHandler):
    def __init__(self,*args,**kw):
        super().__init__(*args,directory=str(root),**kw)

    def send_head(self):
        path=urlsplit(self.path).path
        if path=="/":
            self.path="/index.html"
        elif not path.startswith("/index.") or "/" in path[1:] or "%" in path:
            self.send_error(404)
            return None
        return super().send_head()

    def end_headers(self):
        self.send_header("Cache-Control","no-store")
        self.send_header("X-Content-Type-Options","nosniff")
        super().end_headers()

if __name__=="__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument("--port",type=int,default=0)
    parser.add_argument("--open",action="store_true")
    args=parser.parse_args()
    if not (root/"index.html").is_file():
        raise SystemExit("Missing web build. Export the Web preset first.")
    # Browser saves are scoped to an origin. Keep the Finder launch stable.
    port=18763 if args.open and not args.port else args.port
    try:
        listener=http.server.ThreadingHTTPServer(("127.0.0.1",port),Game)
    except OSError as exc:
        if exc.errno!=errno.EADDRINUSE or not args.open or args.port:
            raise
        print("Save port in use. This separate session has its own progress.")
        listener=http.server.ThreadingHTTPServer(("127.0.0.1",0),Game)
    with listener as server:
        url=f"http://127.0.0.1:{server.server_port}/"
        print(f"RampShift  {url}\nKeep this window open while playing. Press Control-C to stop.",flush=True)
        if args.open:
            subprocess.run(["open",url],check=True)
        try:
            server.serve_forever()
        except KeyboardInterrupt:
            pass
