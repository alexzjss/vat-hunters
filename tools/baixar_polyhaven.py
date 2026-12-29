"""Baixa modelos do Poly Haven (CC0) em glTF 1K e empacota cada um num GLB.

uso: python3 tools/baixar_polyhaven.py <pasta de saída> <gltf-transform> asset...
Texturas reduzidas a 512 px; malhas acima de 20 mil triângulos são simplificadas."""
import json, os, subprocess, sys, tempfile, urllib.request

OUT, TOOL, NAMES = sys.argv[1], sys.argv[2], sys.argv[3:]
LIMIT = 20000


def fetch(url):
    request = urllib.request.Request(url, headers={"User-Agent": "asset-fetch/1.0"})
    with urllib.request.urlopen(request, timeout=120) as response:
        return response.read()


def run(*args):
    return subprocess.run([TOOL, *args], check=True, capture_output=True, text=True).stdout


def triangles(path):
    data = open(path, "rb").read()
    doc = json.loads(data[20:20 + int.from_bytes(data[12:16], "little")])
    return sum(doc["accessors"][p["indices"]]["count"] // 3 for m in doc["meshes"] for p in m["primitives"])


os.makedirs(OUT, exist_ok=True)
for name in NAMES:
    target = os.path.join(OUT, name + ".glb")
    if os.path.exists(target):
        continue
    gltf = json.loads(fetch("https://api.polyhaven.com/files/" + name))["gltf"]["1k"]["gltf"]
    info = json.loads(fetch("https://api.polyhaven.com/info/" + name))
    with tempfile.TemporaryDirectory() as folder:
        source = os.path.join(folder, name + ".gltf")
        open(source, "wb").write(fetch(gltf["url"]))
        for relative, entry in gltf["include"].items():
            path = os.path.join(folder, relative)
            assert os.path.abspath(path).startswith(folder + os.sep), relative
            os.makedirs(os.path.dirname(path), exist_ok=True)
            open(path, "wb").write(fetch(entry["url"]))
        run("resize", source, target, "--width", "512", "--height", "512")
    count = triangles(target)
    if count > LIMIT:
        run("weld", target, target)
        run("simplify", target, target, "--ratio", str(LIMIT / count), "--error", "0.01")
    print(name, count, "->", triangles(target), os.path.getsize(target) // 1024, "KB",
          "|", ", ".join(info["authors"]))
