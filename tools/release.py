import hashlib
import re
import subprocess
import sys
import tempfile
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from threading import Thread
from zipfile import ZIP_DEFLATED, ZipFile

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "build/release"
WEB_FILES = {
    "index.html", "index.js", "index.pck", "index.wasm", "index.png",
    "index.icon.png", "index.apple-touch-icon.png", "index.audio.worklet.js",
    "index.audio.position.worklet.js",
}
CHECK_FILES = {
    ".umpire/", ".umpire/game.py", ".umpire/browser.mjs", ".umpire/spacing.gd",
    ".umpire/bake.gd", ".umpire/ember.gd", ".umpire/package.json", ".umpire/package-lock.json",
}


def public_file(name):
    path = Path(name)
    if path.parts[0] == ".umpire":
        return name in CHECK_FILES
    if path.parts[0] == "build":
        return name in {"build/", "build/.gdignore"}
    private = {".codex", ".godot", ".agents", "planning", "node_modules", "__pycache__", "AGENTS.md", "Design-and-motion.md"}
    return private.isdisjoint(path.parts) and path.suffix not in {".zip", ".log", ".key", ".pem"} and not path.name.startswith(".env")


def check_pages(site):
    handler = partial(SimpleHTTPRequestHandler, directory=site)
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        Thread(target=server.serve_forever, daemon=True).start()
        try:
            subprocess.run(["node", ".umpire/browser.mjs", "--pages", str(server.server_port)],
                           cwd=ROOT, timeout=420, check=True)
        finally:
            server.shutdown()


def source_revision():
    status = subprocess.check_output(["git", "status", "--porcelain"], cwd=ROOT).splitlines()
    head = subprocess.run(["git", "rev-parse", "--verify", "--quiet", "HEAD"], cwd=ROOT, capture_output=True)
    if not head.returncode:
        if status:
            sys.exit("Commit the reviewed files first. Packages are built from a clean HEAD.")
        return head.stdout.decode().strip()
    if head.returncode != 1 or not status or any(not row.startswith(b"A  ") for row in status):
        sys.exit("Stage the complete initial source tree before packaging.")
    return subprocess.check_output(["git", "write-tree"], cwd=ROOT, text=True).strip()


def package(stage, revision):
    source = stage / "Dustclaim-Source.zip"
    web = stage / "Dustclaim-Web.zip"
    # Read the checked-out rules without fetching excluded blobs in a sparse clone.
    subprocess.run(["git", "archive", "--worktree-attributes", "--format=zip", "--output", source, revision],
                   cwd=ROOT, check=True)
    project = stage / "source"
    with ZipFile(source) as bundle:
        for name in bundle.namelist():
            if not public_file(name):
                raise SystemExit(f"Unexpected source entry {name}")
        bundle.extractall(project)
    for action in ("import", "web"):
        subprocess.run([sys.executable, ".umpire/game.py", action], cwd=project, check=True)
    export = project / "build/web"
    if {p.name for p in export.iterdir()} != WEB_FILES:
        raise SystemExit("Unexpected Web export contents")
    with ZipFile(web, "w", ZIP_DEFLATED, compresslevel=6) as bundle:
        for name in sorted(WEB_FILES):
            bundle.write(export / name, name)
        for notice in [project / "licenses/Godot-COPYRIGHT.txt",
                       project / "assets/textures/JetBrainsMono-OFL.txt",
                       project / "assets/textures/ChakraPetch-OFL.txt"]:
            bundle.write(notice, "licenses/" + notice.name)
    site = stage / "site"
    with ZipFile(web) as bundle:
        bundle.extractall(site / "dustclaim")
    check_pages(site)
    sums = stage / "SHA256SUMS"
    sums.write_text("".join(f"{hashlib.sha256(p.read_bytes()).hexdigest()}  {p.name}\n" for p in (source, web)))
    for path in (source, web, sums):
        path.replace(OUT / path.name)


if __name__ == "__main__":
    revision = source_revision()
    version = re.search(r'^config/version="([0-9]+\.[0-9]+\.[0-9]+)"$', (ROOT / "project.godot").read_text(), re.M)
    if not version:
        sys.exit("Missing project version")
    OUT.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=OUT) as folder:
        package(Path(folder), revision)
    print(f"DUSTCLAIM {version[1]} verified from {revision} in {OUT.relative_to(ROOT)}")
