import argparse
import json
import os
import re
import tempfile
import zipfile
from pathlib import Path

BUILD = Path("build")
ARCHIVE = BUILD / "Dustclaim.zip"
LISTING = BUILD / "Source.md"
LANGUAGES = {
    ".godot": "ini", ".cfg": "ini", ".gd": "gdscript", ".tscn": "ini",
    ".json": "json", ".svg": "xml", ".py": "python", ".gdshader": "glsl", ".mjs": "javascript", ".html": "html",
}


def files():
    yield from map(Path, ("project.godot", "export_presets.cfg", "preview.py"))
    for folder in ("autoload", "data", "scripts", "scenes", "tests", "assets", "relay", "docs"):
        for path in sorted(Path(folder).rglob("*")):
            if path.is_file() and not any(part.startswith((".", "__")) for part in path.parts):
                yield path
    yield from map(Path, (".gitignore", "README.md", "build/.gdignore", ".umpire/config.json",
                          ".umpire/project.md", ".umpire/game.py", ".umpire/autoplay.py", ".umpire/package.py"))
    yield from map(Path, (".umpire/browser.mjs", ".umpire/spacing.gd", ".umpire/ember.gd", ".umpire/bake.gd", ".umpire/package.json", ".umpire/package-lock.json"))
    yield from sorted(Path(".umpire/fast-paths").glob("*.json"))
    yield from sorted(BUILD.glob("*.png"))
    yield BUILD / "Prints-in-the-Glass.mp3"
    yield BUILD / "Dustclaim-Field.mp4"
    yield BUILD / "Dustclaim-Locate.mp4"
    yield BUILD / "Dustclaim-Wrecks.mp4"
    yield BUILD / "Dustclaim-Contact.mp4"
    yield BUILD / "Dustclaim-Models.zip"
    yield from sorted((BUILD / "web").glob("index.*"))


def source(paths):
    guide = Path("README.md").read_text().replace("](build/Source.md)", "](Source.md)")
    guide = re.sub(r"\]\((assets|scripts|data|scenes|docs|tests|relay|build|project\.godot|\.umpire)", r"](../\1", guide)
    parts = [guide, Path("docs/Assembly.md").read_text(), "# DUSTCLAIM source files",
             "This source listing follows the runnable Godot project. Keep the binary artwork and fonts at the paths from the archive."]
    for path in paths:
        if not path.resolve().is_relative_to(Path.cwd()) or not path.is_file():
            raise SystemExit(f"Missing or external file: {path}")
        if path.suffix not in LANGUAGES:
            continue
        text = path.read_text()
        if path.suffix == ".json":
            json.loads(text)
        if path.suffix == ".gd" and (not text.startswith("class_name ") or re.search("TODO|FIXME", text)):
            raise SystemExit(f"Check script: {path}")
        parts.append(f"## res://{path}\n\n```{LANGUAGES[path.suffix]}\n{text.rstrip()}\n```")
    return "\n\n".join(parts) + "\n"


def verify(archive, paths, listing):
    with zipfile.ZipFile(archive) as bundle:
        names = {path.as_posix() for path in paths} | {"assets/models/", str(LISTING)}
        if set(bundle.namelist()) != names or len(bundle.namelist()) != len(names):
            raise SystemExit("Package file list differs from the project")
        for path in paths:
            if bundle.read(str(path)) != path.read_bytes():
                raise SystemExit(f"Stale package file: {path}")
        if bundle.read(str(LISTING)) != listing.encode():
            raise SystemExit("Package source listing is stale")
        for doc in ("README.md", "docs/Assembly.md", "docs/Freight.md", ".umpire/project.md", str(LISTING)):
            text = bundle.read(doc).decode().split("# DUSTCLAIM source files")[0]
            for link in re.findall(r"\]\(([^):#]+)\)", text):
                if os.path.normpath(Path(doc).parent / link) not in names:
                    raise SystemExit(f"Broken link in {doc}: {link}")


def main():
    parser = argparse.ArgumentParser(description="Build the local game ZIP and source listing")
    parser.add_argument("--check", action="store_true", help="Compare the existing ZIP without writing")
    args = parser.parse_args()
    os.chdir(Path(__file__).resolve().parents[1])
    paths = list(files())
    listing = source(paths)
    if not all(BUILD / "web" / f"index.{ext}" in paths for ext in ("html", "js", "wasm", "pck")):
        raise SystemExit("Export the Web preset first")
    if args.check:
        verify(ARCHIVE, paths, listing)
        if LISTING.read_text() != listing:
            raise SystemExit("Local source listing is stale")
    else:
        with tempfile.TemporaryDirectory(dir=BUILD) as tmp:
            archive = Path(tmp) / ARCHIVE.name
            listing_path = Path(tmp) / LISTING.name
            listing_path.write_text(listing)
            with zipfile.ZipFile(archive, "w", zipfile.ZIP_DEFLATED, compresslevel=5) as bundle:
                bundle.writestr("assets/models/", b"")
                for path in paths:
                    bundle.write(path)
                bundle.write(listing_path, LISTING)
            verify(archive, paths, listing)
            listing_path.replace(LISTING)
            archive.replace(ARCHIVE)
    print(f"{ARCHIVE} matches {len(paths) + 1} files")


if __name__ == "__main__":
    main()
