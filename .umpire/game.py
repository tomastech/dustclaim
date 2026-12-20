import argparse
import json
import os
import shutil
import subprocess
import sys
import tempfile
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from threading import Thread

ROOT = Path(__file__).resolve().parents[1]
sys.dont_write_bytecode = True
sys.path.insert(0, str(ROOT))
import preview


def engine(root=ROOT):
    binary = os.getenv("GODOT") or shutil.which("godot") or "/Applications/Godot.app/Contents/MacOS/Godot"
    return [binary, "--headless", "--path", str(root)]


def isolated(home):
    return dict(os.environ, HOME=home, XDG_CONFIG_HOME=home + "/config",
                XDG_CACHE_HOME=home + "/cache", XDG_DATA_HOME=home + "/data")


def run(name, *args, export=False, root=ROOT):
    with tempfile.TemporaryDirectory(prefix="silica-") as home:
        env = isolated(home)
        if export:
            env = dict(os.environ, HOME=os.getenv("GODOT_TEMPLATE_HOME") or str(Path.home()))
        proc = subprocess.run([*engine(root), *args], cwd=root, env=env, timeout=600 if "--large" in args else 240,
                              stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    if proc.returncode or "ERROR:" in proc.stdout or "WARNING:" in proc.stdout:
        raise RuntimeError(f"{name} exited {proc.returncode}\n{proc.stdout[-4000:]}")
    return proc.stdout


def test(name, *options):
    args = ["res://tests/" + name + "Test.tscn", *options]
    if name in ("attack", "defend"):
        args = ["res://tests/PairTest.tscn", "--", name]
    log = run(name, *args)
    passed = next((line for line in log.splitlines() if "passed" in line), "")
    if not passed:
        raise RuntimeError(f"Missing pass line for {name}\n{log[-1000:]}")
    print(name, passed, file=sys.stderr, flush=True)
    return passed


def paired(pool):
    with tempfile.TemporaryDirectory(prefix="silica-relay-") as home:
        log = Path(home) / "relay.log"
        with log.open("w") as out, subprocess.Popen(
            [*engine(), "res://relay/Server.tscn"], cwd=ROOT, env=isolated(home),
            stdout=out, stderr=subprocess.STDOUT
        ) as server:
            try:
                for _ in range(100):
                    if server.poll() is not None:
                        raise RuntimeError(log.read_text())
                    if "DUSTCLAIM relay on" in log.read_text():
                        return list(pool.map(test, ["defend", "attack"]))
                    time.sleep(0.1)
                raise RuntimeError("Relay did not start within 10 seconds")
            finally:
                if server.poll() is None:
                    server.terminate()


def bench(action, fast=False, storm=False):
    scene = "BattleBench" if action == "battle" else "SentryTest"
    # Keep the user's live export, checkpoint and main scene untouched.
    with tempfile.TemporaryDirectory(prefix="dustclaim-bench-") as home:
        root = Path(home)
        for folder in ("assets", "autoload", "data", "scenes", "scripts"):
            shutil.copytree(ROOT / folder, root / folder)
        (root / "tests").mkdir()
        for name in (scene, "HistoryTest") if action == "sentry" else (scene,):
            for path in (ROOT / "tests").glob(name + ".*"):
                shutil.copyfile(path, root / "tests" / path.name)
        for file, old, new in (("project.godot", "scenes/Main.tscn", f"tests/{scene}.tscn"),
                               ("export_presets.cfg", "tests/*,", "")):
            (root / file).write_text((ROOT / file).read_text().replace(old, new))
        if fast or storm:
            with (root / "project.godot").open("a") as project:
                project.write(f"\n[benchmark]\nfast={str(fast).lower()}\nstorm={str(storm).lower()}\n")
        web = root / "build" / "web"
        web.mkdir(parents=True)
        run("Bench import", "--import", root=root)
        run("Bench export", "--export-release", "Web", "build/web/index.html", root=root, export=True)
        handler = partial(SimpleHTTPRequestHandler, directory=web)
        with ThreadingHTTPServer((preview.HOST, 0), handler) as server:
            Thread(target=server.serve_forever, daemon=True).start()
            try:
                result = subprocess.run(["node", ".umpire/browser.mjs", "--" + action, str(server.server_port)],
                                        cwd=ROOT, timeout=100, capture_output=True, text=True)
                if result.returncode or action.upper() + " " not in result.stdout:
                    raise RuntimeError(result.stderr or f"Missing {action} result")
                return result.stdout.strip()
            finally:
                server.shutdown()


def main(delivery):
    scenes = sorted(p.name[:-len("Test.tscn")] for p in (ROOT / "tests").glob("*Test.tscn"))
    parser = argparse.ArgumentParser(description="DUSTCLAIM local checks")
    commands = parser.add_subparsers(dest="action", required=True)
    commands.add_parser("test").add_argument("scenes", nargs="+", choices=scenes)
    for action in ["all", "import", "web", "preview", "delivery", "large", "voyage", "battle", "sentry", "spacing"]:
        commands.add_parser(action)
    commands.choices["spacing"].add_argument("--fast", action="store_true")
    commands.choices["battle"].add_argument("--fast", action="store_true")
    commands.choices["battle"].add_argument("--storm", action="store_true", help="Render wind and sand over the same fight")
    args = parser.parse_args()
    if args.action in ("battle", "sentry"):
        return bench(args.action, getattr(args, "fast", False), getattr(args, "storm", False))
    if args.action == "preview":
        if not preview.matches_build():
            raise RuntimeError(f"Preview on port {preview.PORT} is unavailable or differs from build/web")
        return "Preview matches build/web"
    if args.action == "web":
        preview.WEB.mkdir(parents=True, exist_ok=True)
        run("Web", "--export-release", "Web", "build/web/index.html", export=True)
        return "Exported build/web/index.html"
    if args.action in ("import", "all") or not (ROOT / ".godot/global_script_class_cache.cfg").exists():
        run("Import", "--import")
    if args.action == "import":
        return "Imported project"
    if args.action == "spacing":
        log = run("Spacing", "--fixed-fps", "60" if args.fast else "30", "--script",
                  "res://.umpire/spacing.gd", "--", "fast" if args.fast else "normal")
        for line in log.splitlines():
            if line.startswith("SPACING "):
                return json.loads(line.removeprefix("SPACING "))
        raise RuntimeError(f"Missing spacing report\n{log[-1000:]}")
    if args.action == "delivery":
        return test(delivery)
    if args.action == "voyage":
        return test("Frontier", "--", "--voyage")
    if args.action == "large":
        return test("Autoplay", "--", "--large")
    selected = scenes if args.action == "all" else args.scenes
    with ThreadPoolExecutor(max_workers=2) as pool:
        results = list(pool.map(test, (name for name in selected if name != "Pair")))
        if "Pair" in selected:
            results.extend(paired(pool))
    return f"{len(results)} checks passed"


def cli(delivery):
    try:
        print(json.dumps({"actual": main(delivery)}))
    except (OSError, RuntimeError, subprocess.TimeoutExpired) as error:
        sys.exit(str(error))


if __name__ == "__main__":
    cli("Convoy")
