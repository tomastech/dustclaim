import hashlib
import io
import json
import os
import subprocess
from pathlib import Path
from zipfile import ZipFile

LIMIT = 128 * 1024 * 1024


def candidate():
    config = os.environ.get("PAGES_CONFIG", "")
    return "pages-" + hashlib.sha256(config.encode()).hexdigest() if config else "pages"


def fetch(endpoint):
    repo = os.environ["GITHUB_REPOSITORY"]
    with subprocess.Popen(["gh", "api", f"repos/{repo}/actions/{endpoint}"],
                          stdout=subprocess.PIPE, stderr=subprocess.DEVNULL) as command:
        data = command.stdout.read(LIMIT + 1)
        if len(data) > LIMIT:
            command.kill()
            raise ValueError("Artifact exceeds size limit")
        if command.wait():
            raise ValueError("GitHub request failed")
        return data


def restore(get, repo, revision, name):
    def one(endpoint, key):
        page = json.loads(get(endpoint))
        if page["total_count"] != 1:
            raise ValueError("Expected one result")
        item, = page[key]
        return item

    def verified_run():
        run = one(f"workflows/verify.yml/runs?branch=main&head_sha={revision}&per_page=2",
                  "workflow_runs")
        if (run["path"] != ".github/workflows/verify.yml" or run["event"] != "push"
                or run["status"] != "completed" or run["conclusion"] != "success"
                or run["run_attempt"] != 1 or run["head_branch"] != "main"
                or run["head_sha"] != revision or run["repository"]["id"] != repo
                or run["head_repository"]["id"] != repo):
            raise ValueError("No matching successful main push")
        return int(run["id"])

    run_id = verified_run()
    item = one(f"runs/{run_id}/artifacts?name={name}&per_page=2", "artifacts")
    origin = item["workflow_run"]
    if (item["name"] != name or item["expired"] is not False
            or origin["id"] != run_id or origin["head_sha"] != revision
            or origin["head_branch"] != "main" or origin["repository_id"] != repo
            or origin["head_repository_id"] != repo or not 0 < item["size_in_bytes"] <= LIMIT):
        raise ValueError("Unexpected artifact")
    data = get(f"artifacts/{int(item['id'])}/zip")
    if (len(data) != item["size_in_bytes"]
            or "sha256:" + hashlib.sha256(data).hexdigest() != item["digest"]
            or verified_run() != run_id):
        raise ValueError("Artifact or run changed")
    with ZipFile(io.BytesIO(data)) as archive:
        entry, = archive.infolist()
        if entry.filename != "artifact.tar" or not 0 < entry.file_size <= LIMIT:
            raise ValueError("Unexpected Pages archive")
        return archive.read(entry)


if __name__ == "__main__":
    if os.environ["GITHUB_EVENT_NAME"] == "push":
        print(f"name={candidate()}")
    else:
        site = restore(fetch, int(os.environ["GITHUB_REPOSITORY_ID"]), os.environ["GITHUB_SHA"], candidate())
        Path(os.environ["RUNNER_TEMP"], "artifact.tar").write_bytes(site)
