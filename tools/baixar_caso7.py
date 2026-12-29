"""Baixa do Poly Haven (CC0) os modelos e as texturas do Caso 7.

Modelos: glTF 1k empacotado num GLB em game/assets/models/vila/.
Texturas: mapas 1k em game/assets/textures/vila_<nome>_{albedo,normal,roughness}.jpg.
Uso: python3 tools/baixar_caso7.py (pula o que já existe).
"""

import io
import json
import struct
import urllib.request
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent / "game" / "assets"
API = "https://api.polyhaven.com/files/"
AGENT = {"User-Agent": "vat-hunters-build"}

MODELS = [
    "wooden_picnic_table", "wicker_basket_01", "vintage_oil_lamp",
    "painted_wooden_bench", "wooden_ladder", "rusted_spade_01", "wooden_axe", "stone_fire_pit",
    "single_root", "vintage_radio_transceiver",
    "old_bed_frame", "vintage_grandfather_clock_01", "carrot_cake", "standing_chalkboard_01",
    "SchoolDesk_01", "spinning_wheel_01", "vintage_suitcase", "wooden_stool_01", "pot_enamel_01",
]
# nome no jogo: nome no Poly Haven
TEXTURES = {
    "soil": "farm_soil", "cobble": "cobblestone_floor_04", "siding": "weathered_plank_siding",
    "iron": "rusty_corrugated_iron", "burlap": "hessian_230", "thatch": "thatch_roof_angled",
    "figbark": "bark_willow_02", "drygrass": "withered_grass", "tiles": "clay_roof_tiles_02",
    "whitewash": "whitewashed_brick",
}
# Lado máximo das texturas embutidas nos modelos.
SIDE = 512
MAPS = {"Diffuse": "albedo", "nor_gl": "normal", "Rough": "roughness"}


def fetch(url: str) -> bytes:
    with urllib.request.urlopen(urllib.request.Request(url, headers=AGENT), timeout=120) as reply:
        return reply.read()


def shrink(data: bytes) -> bytes:
    image = Image.open(io.BytesIO(data))
    if max(image.size) <= SIDE:
        return data
    png = image.format == "PNG"
    image.thumbnail((SIDE, SIDE), Image.LANCZOS)
    out = io.BytesIO()
    image.save(out, "PNG" if png else "JPEG", quality=88)
    return out.getvalue()


def pack_glb(document: dict, files: dict[str, bytes]) -> bytes:
    """Junta o .gltf, o .bin e as imagens num único GLB."""
    blob = bytearray()
    offsets = []
    for buffer in document["buffers"]:
        blob += b"\0" * (-len(blob) % 4)
        offsets.append(len(blob))
        blob += files[buffer["uri"]]
    for view in document["bufferViews"]:
        view["byteOffset"] = view.get("byteOffset", 0) + offsets[view["buffer"]]
        view["buffer"] = 0
    for image in document.get("images", []):
        data = shrink(files[image.pop("uri")])
        blob += b"\0" * (-len(blob) % 4)
        document["bufferViews"].append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(data)})
        image["bufferView"] = len(document["bufferViews"]) - 1
        image["mimeType"] = "image/png" if data[:4] == b"\x89PNG" else "image/jpeg"
        blob += data
    blob += b"\0" * (-len(blob) % 4)
    document["buffers"] = [{"byteLength": len(blob)}]
    text = json.dumps(document, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    total = 12 + 8 + len(text) + 8 + len(blob)
    return (struct.pack("<4sII", b"glTF", 2, total) + struct.pack("<I4s", len(text), b"JSON") + text
            + struct.pack("<I4s", len(blob), b"BIN\0") + bytes(blob))


def model(name: str) -> None:
    target = ROOT / "models" / "vila" / f"{name}.glb"
    if target.exists():
        return
    entry = json.loads(fetch(API + name))["gltf"]["1k"]["gltf"]
    files = {path: fetch(info["url"]) for path, info in entry["include"].items()}
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_bytes(pack_glb(json.loads(fetch(entry["url"])), files))
    print(name, target.stat().st_size // 1024, "KB")


def texture(local: str, name: str) -> None:
    listing = None
    for key, suffix in MAPS.items():
        target = ROOT / "textures" / f"vila_{local}_{suffix}.jpg"
        if target.exists():
            continue
        listing = listing or json.loads(fetch(API + name))
        target.write_bytes(fetch(listing[key]["1k"]["jpg"]["url"]))
        print(target.name, target.stat().st_size // 1024, "KB")


if __name__ == "__main__":
    for item in MODELS:
        model(item)
    for local_name, source in TEXTURES.items():
        texture(local_name, source)
