import hashlib
import io
import json
import os
from unittest import TestCase, main
from unittest.mock import patch
from zipfile import ZipFile

from reuse import candidate, restore


class PagesTest(TestCase):
    def test_candidate(self):
        with patch.dict(os.environ, {"PAGES_CONFIG": "original"}):
            first = candidate()
            os.environ["PAGES_CONFIG"] = "changed"
            self.assertNotEqual(first, candidate())
            self.assertNotIn("original", first)

    def test_only_exact_verified_builds(self):
        buffer = io.BytesIO()
        with ZipFile(buffer, "w") as archive:
            archive.writestr("artifact.tar", b"tested bytes")
        data = buffer.getvalue()

        for width in (40, 64):
            revision = "a" * width
            run = dict(id=17, path=".github/workflows/verify.yml", event="push", status="completed",
                       conclusion="success", run_attempt=1, head_branch="main", head_sha=revision,
                       repository={"id": 8}, head_repository={"id": 8})
            item = dict(id=42, name="pages", expired=False, size_in_bytes=len(data),
                        digest="sha256:" + hashlib.sha256(data).hexdigest(),
                        workflow_run=dict(id=17, head_sha=revision, head_branch="main",
                                          repository_id=8, head_repository_id=8))

            def check(producer=run, artifact=item, final=run, later=None):
                runs = iter((producer, final))

                def get(path):
                    if path == f"workflows/verify.yml/runs?branch=main&head_sha={revision}&per_page=2":
                        matches = [next(runs)] if later is None else [later, next(runs)]
                        return json.dumps(dict(total_count=len(matches), workflow_runs=matches))
                    if path == "runs/17/artifacts?name=pages&per_page=2":
                        return json.dumps(dict(total_count=1, artifacts=[artifact]))
                    self.assertEqual(path, "artifacts/42/zip")
                    return data

                return restore(get, 8, revision, "pages")

            self.assertEqual(check(), b"tested bytes")
            with self.assertRaises(ValueError):
                check(later=dict(run, id=18, event="workflow_dispatch", conclusion="failure"))
            with self.assertRaises(ValueError):
                check(final=dict(run, run_attempt=2))
            for change in (dict(path="other.yml"), dict(head_branch="dev"), dict(head_sha="b" * width),
                           dict(head_repository={"id": 9}), dict(event="pull_request"),
                           dict(conclusion="failure"), dict(run_attempt=2)):
                with self.assertRaises(ValueError):
                    check(producer=run | change)
            for change in (dict(expired=True), dict(digest="sha256:" + "0" * 64), dict(name="other"),
                           dict(workflow_run=dict(item["workflow_run"], id=18)), dict(size_in_bytes=0)):
                with self.assertRaises(ValueError):
                    check(artifact=item | change)


if __name__ == "__main__":
    main()
