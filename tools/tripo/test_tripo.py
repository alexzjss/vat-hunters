"""Fluxo completo contra uma API falsa, sem rede, token real ou créditos."""

import contextlib
import io
import json
import os
import struct
import tempfile
import unittest
import urllib.request
from pathlib import Path
from unittest import mock

import tripo

SECRET = "tsk_ficticio"
CHUNK = b'{"asset":{"version":"2.0"}} '
GLB = b"glTF" + struct.pack("<IIII", 2, 20 + len(CHUNK), len(CHUNK), 0x4E4F534A) + CHUNK


class FlowTest(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name)
        self.sent = []
        for patch in (mock.patch.object(tripo, "TASKS_FILE", self.root / "tarefas.json"),
                      mock.patch.object(tripo, "ASSETS", self.root / "assets" / "models"),
                      mock.patch.dict(os.environ, {"TRIPO_API_KEY": SECRET}),
                      mock.patch.object(urllib.request, "urlopen", self.fake)):
            patch.start()
            self.addCleanup(patch.stop)

    def fake(self, request, timeout):
        self.sent.append(request)
        if isinstance(request, str):
            return io.BytesIO(GLB)
        url = request.full_url
        if url.endswith("/balance"):
            data = {"balance": 100}
        elif url.endswith("/files"):
            data = {"file_token": "file_1"}
        elif "/generation/" in url:
            data = {"task_id": "t1"}
        else:
            data = {"task_id": "t1", "status": "success",
                    "output": {"model_url": "https://cdn.example/m.glb?sig=x"}}
        return io.BytesIO(json.dumps({"code": 0, "data": data}).encode())

    def run_cli(self, *argv):
        out, err = io.StringIO(), io.StringIO()
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
            code = tripo.main(list(argv))
        self.assertNotIn(SECRET, out.getvalue() + err.getvalue())
        return code, out.getvalue() + err.getvalue()

    def test_dry_run_sends_nothing(self):
        code, text = self.run_cli("gerar", "wendigo")
        self.assertEqual((code, self.sent), (0, []))
        self.assertIn("50 créditos", text)

    def test_generate_status_download_and_no_double_spend(self):
        self.assertEqual(self.run_cli("gerar", "rawhead", "--confirmar")[0], 0)
        self.assertEqual(self.run_cli("gerar", "rawhead", "--confirmar")[0], 1)
        self.assertEqual(sum("/generation/" in r.full_url for r in self.sent), 1)
        self.assertEqual(self.run_cli("status", "rawhead", "--esperar")[0], 0)
        self.assertEqual(self.run_cli("baixar", "rawhead")[0], 0)
        self.assertEqual((tripo.ASSETS / "creatures" / "rawhead.glb").read_bytes(), GLB)
        self.assertEqual(self.run_cli("baixar", "rawhead")[0], 1)

    def test_image_uploads_first(self):
        image = self.root / "ref.png"
        image.write_bytes(b"png")
        self.assertEqual(self.run_cli("gerar", "nora", "--imagem", str(image), "--confirmar")[0], 0)
        self.assertEqual(json.loads(self.sent[-1].data)["input"], "file_1")

    def test_prompts_within_api_limits(self):
        for item in tripo.catalog()["modelos"]:
            body = tripo.request_for(item, item["textura"], None)[1]
            self.assertLessEqual(len(body["prompt"]), 1024, item["id"])
            self.assertLessEqual(len(body["negative_prompt"]), 255, item["id"])


if __name__ == "__main__":
    unittest.main()
