import errno
from contextlib import closing
from functools import partial
from http.client import HTTPConnection, HTTPException
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

WEB = Path(__file__).resolve().parent / "build" / "web"
HOST = "127.0.0.1"
PORT = 8078
FILES = ("index.html", "index.js", "index.pck", "index.wasm")


class PreviewHandler(SimpleHTTPRequestHandler):
    extensions_map = {**SimpleHTTPRequestHandler.extensions_map, ".wasm": "application/wasm"}

    def send_head(self):
        if self.path.partition("?")[0] == "/":
            self.path = "/index.html"
        path = Path(self.translate_path(self.path))
        if path.parent != WEB or path.is_symlink() or not path.is_file():
            self.send_error(404)
            return None
        return super().send_head()


def matches_build():
    try:
        with closing(HTTPConnection(HOST, PORT, timeout=1)) as client:
            for name in FILES:
                client.request("GET", "/" if name == "index.html" else "/" + name)
                with client.getresponse() as response, (WEB / name).open("rb") as local:
                    if response.status != 200:
                        return False
                    if name.endswith(".wasm") and response.headers.get_content_type() != "application/wasm":
                        return False
                    while block := local.read(65536):
                        if response.read(len(block)) != block:
                            return False
                    if response.read(1):
                        return False
        return True
    except (OSError, HTTPException):
        return False


def main():
    for name in FILES:
        path = WEB / name
        if not path.is_file() or path.is_symlink():
            raise SystemExit(f"Missing web build file {path}. Export the Web preset to build/web/index.html.")

    handler = partial(PreviewHandler, directory=WEB)
    try:
        server = ThreadingHTTPServer((HOST, PORT), handler)
    except OSError as error:
        if error.errno != errno.EADDRINUSE:
            raise
        if matches_build():
            print(f"DUSTCLAIM is already running at http://{HOST}:{PORT}/")
            return
        print(f"Port {PORT} is busy. Using a different port with separate browser saves.")
        server = ThreadingHTTPServer((HOST, 0), handler)

    with server:
        print(f"Play DUSTCLAIM at http://{HOST}:{server.server_port}/", flush=True)
        print("Press Ctrl+C to stop this preview.", flush=True)
        try:
            server.serve_forever()
        except KeyboardInterrupt:
            pass


if __name__ == "__main__":
    main()
