#!/usr/bin/env python3
"""Conector da API v3 da Tripo para o VAT Hunters (só biblioteca padrão).

Documentação: https://developers.tripo3d.ai/en/docs (conferida em 2026-12-28).
O token vem de TRIPO_API_KEY ou de tools/tripo/.token e nunca é impresso.
"""

import argparse
import json
import mimetypes
import os
import struct
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
import uuid
from pathlib import Path

API = "https://openapi.tripo3d.ai/v3"
HERE = Path(__file__).resolve().parent
CATALOG = HERE / "modelos.json"
TOKEN_FILE = HERE / ".token"
TASKS_FILE = HERE / "tarefas.json"
ASSETS = HERE.parents[1] / "game" / "assets" / "models"
# Créditos do H3.5 por nível de textura, geometria padrão (1 crédito = US$ 0,01).
COSTS = {"standard": 40, "detailed": 50, "extreme": 60}
FINAL = {"success", "failed", "cancelled", "banned", "expired"}


class TripoError(Exception):
    pass


def token() -> str:
    value = os.environ.get("TRIPO_API_KEY", "").strip()
    if not value and TOKEN_FILE.is_file():
        value = TOKEN_FILE.read_text(encoding="utf-8-sig").strip()
    if not value:
        raise TripoError(f"Sem token. Defina TRIPO_API_KEY ou grave-o em {TOKEN_FILE} (veja o README).")
    if not value.isascii() or not value.isprintable() or " " in value:
        raise TripoError("Token inválido: cole só a chave, sem espaços, aspas ou quebras de linha.")
    return value


def call(path: str, body: bytes | None = None, content_type: str = "application/json") -> dict:
    """Uma chamada, sem repetição: repetir um POST poderia cobrar duas vezes."""
    secret = token()
    request = urllib.request.Request(API + path, data=body)
    # "unredirected": o token não acompanha um redirecionamento para outro host.
    request.add_unredirected_header("Authorization", f"Bearer {secret}")
    if body is not None:
        request.add_header("Content-Type", content_type)
    try:
        with urllib.request.urlopen(request, timeout=60) as response:
            payload = json.load(response)
    except urllib.error.HTTPError as error:
        try:
            detail = json.load(error)
            text = f"código {detail.get('code')}: {detail.get('message')} {detail.get('suggestion') or ''}"
        except (ValueError, AttributeError):
            text = str(error.reason)
        hint = {401: " Confira o token.", 403: " Confira o saldo e o token.",
                429: " Espere um pouco e tente de novo."}.get(error.code, "")
        raise TripoError(f"HTTP {error.code} em {path}: {text.strip()}{hint}".replace(secret, "***")) from None
    except (OSError, ValueError) as error:
        reason = getattr(error, "reason", error)
        host = urllib.parse.urlsplit(API).hostname
        raise TripoError(f"Falha ao falar com {host} ({reason}). A rede libera esse host?"
                         .replace(secret, "***")) from None
    if payload.get("code") != 0 or "data" not in payload:
        raise TripoError(f"Resposta inesperada em {path} (code={payload.get('code')}).")
    return payload["data"]


def catalog() -> dict:
    return json.loads(CATALOG.read_text(encoding="utf-8"))


def entry(model_id: str) -> dict:
    for item in catalog()["modelos"]:
        if item["id"] == model_id:
            return item
    ids = ", ".join(item["id"] for item in catalog()["modelos"])
    raise TripoError(f"Modelo desconhecido: {model_id}. Disponíveis: {ids}.")


def records() -> dict:
    return json.loads(TASKS_FILE.read_text(encoding="utf-8")) if TASKS_FILE.is_file() else {}


def record(model_id: str, task_id: str) -> None:
    data = records()
    data[model_id] = task_id
    TASKS_FILE.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")


def upload(image: Path) -> str:
    kind = mimetypes.guess_type(image.name)[0]
    if kind not in ("image/png", "image/jpeg"):
        raise TripoError("A imagem precisa ser PNG ou JPEG.")
    if not image.is_file() or image.stat().st_size > 20 * 1024 * 1024:
        raise TripoError(f"Imagem não encontrada ou maior que 20 MB: {image}")
    boundary = uuid.uuid4().hex
    head = (f"--{boundary}\r\nContent-Disposition: form-data; name=\"file\"; "
            f"filename=\"ref{image.suffix.lower()}\"\r\nContent-Type: {kind}\r\n\r\n").encode()
    body = head + image.read_bytes() + f"\r\n--{boundary}--\r\n".encode()
    return call("/files", body, f"multipart/form-data; boundary={boundary}")["file_token"]


def request_for(item: dict, texture: str, image: str | None) -> tuple[str, dict]:
    """Endpoint e corpo. Sem rig: ele é feito de graça no Blender (regra do projeto)."""
    data = catalog()
    body = {"model": data["modelo_api"], "texture": True, "pbr": True,
            "texture_quality": texture, "face_limit": item["face_limit"]}
    if image is None:
        body["prompt"] = f"{item['prompt']}, {data['estilo']}"
        body["negative_prompt"] = data["negativo"]
        return "/generation/text-to-model", body
    body["input"] = image
    return "/generation/image-to-model", body


def cmd_saldo(_args) -> None:
    data = call("/account/balance")
    print(f"Saldo: {data['balance']} créditos (US$ {data.get('balance_amount', '?')}); "
          f"reservados: {data.get('frozen', 0)}")


def cmd_listar(_args) -> None:
    total = optional = 0
    for item in catalog()["modelos"]:
        cost = COSTS[item["textura"]]
        if item["opcional"]:
            optional += cost
        else:
            total += cost
        mark = " (opcional)" if item["opcional"] else ""
        print(f"{item['id']:<10} {cost:>3} créditos  textura {item['textura']:<9}"
              f"{item['face_limit']:>6} triângulos  {item['nome']}{mark}")
    print(f"Total: {total} créditos (US$ {total / 100:.2f}); com opcionais: {total + optional} "
          f"(US$ {(total + optional) / 100:.2f}). Estimativa por uma geração de cada.")


def cmd_gerar(args) -> None:
    item = entry(args.id)
    texture = args.textura or item["textura"]
    cost = COSTS[texture]
    image = Path(args.imagem) if args.imagem else None
    path, body = request_for(item, texture, "<imagem enviada>" if image else None)
    print(f"{item['nome']}: custo estimado {cost} créditos (US$ {cost / 100:.2f})")
    previous = records().get(args.id)
    if not args.confirmar:
        print(f"SIMULAÇÃO, nada foi enviado. POST {API}{path}")
        print(json.dumps(body, indent=2, ensure_ascii=False))
        if image:
            print(f"Imagem: {image}")
        print("Para gastar os créditos, repita o comando com --confirmar.")
        return
    if previous and not args.repetir:
        raise TripoError(f"{args.id} já tem a tarefa {previous}. Veja `status {args.id}`; "
                         "para pagar uma nova geração, acrescente --repetir.")
    balance = float(call("/account/balance")["balance"])
    if balance < cost:
        raise TripoError(f"Saldo insuficiente: {balance} créditos para um custo de {cost}.")
    if image:
        body["input"] = upload(image)
    try:
        task_id = call(path, json.dumps(body).encode())["task_id"]
    except TripoError as error:
        raise TripoError(f"{error}\nNão repita sem conferir o histórico de uso no site da Tripo: "
                         "a tarefa pode ter sido criada e cobrada.") from None
    print(f"Tarefa criada: {task_id}")
    record(args.id, task_id)
    print(f"Acompanhe: python3 tools/tripo/tripo.py status {args.id} --esperar")


def task(reference: str) -> dict:
    task_id = records().get(reference, reference)
    if task_id == reference and any(m["id"] == reference for m in catalog()["modelos"]):
        raise TripoError(f"Ainda não há tarefa registrada para {reference}. Passe o task_id.")
    return call("/tasks/" + urllib.parse.quote(task_id, safe=""))


def cmd_status(args) -> None:
    deadline = time.monotonic() + args.limite
    while True:
        data = task(args.ref)
        status = data.get("status", "?")
        print(f"{data.get('task_id')}: {status} {data.get('progress', '')}"
              f"{'%' if 'progress' in data else ''}", flush=True)
        if not args.esperar or status in FINAL:
            break
        if time.monotonic() > deadline:
            raise TripoError("Tempo esgotado; a tarefa segue na Tripo. Consulte de novo depois.")
        time.sleep(5)
    if status == "success":
        print(f"Créditos: {data.get('credits_consumed', '?')}; arquivos expiram em "
              f"{data.get('files_expire_at', '?')}. Baixe com: baixar {args.ref}")
    elif status in FINAL:
        raise TripoError(f"Tarefa {status}: {data.get('error_code', '')} {data.get('error_message', '')}")


def required_extensions(glb: bytes) -> list[str]:
    if glb[:4] != b"glTF" or len(glb) < 20:
        raise TripoError("O arquivo baixado não é um GLB.")
    length = struct.unpack_from("<I", glb, 12)[0]
    return json.loads(glb[20:20 + length]).get("extensionsRequired", [])


def cmd_baixar(args) -> None:
    if args.destino:
        target = ASSETS / args.destino
    elif any(m["id"] == args.ref for m in catalog()["modelos"]):
        target = ASSETS / entry(args.ref)["arquivo"]
    else:
        target = ASSETS / "creatures" / f"{Path(args.ref).name}.glb"
    target = target.resolve()
    if not target.is_relative_to(ASSETS.parent.resolve()) or target.suffix != ".glb":
        raise TripoError("O destino precisa ser um .glb dentro de game/assets/.")
    if target.exists() and not args.sobrescrever:
        raise TripoError(f"{target} já existe. Use --sobrescrever.")
    data = task(args.ref)
    if data.get("status") != "success":
        raise TripoError(f"A tarefa está em {data.get('status')}; não há o que baixar.")
    if data.get("files_expired"):
        raise TripoError("Os arquivos expiraram na Tripo (ficam cerca de 7 dias).")
    url = data.get("output", {}).get("model_url", "")
    parts = urllib.parse.urlsplit(url)
    if parts.scheme != "https":
        raise TripoError("A tarefa não trouxe um model_url HTTPS.")
    try:
        # Link assinado: vai sem o token.
        with urllib.request.urlopen(url, timeout=300) as response:
            content = response.read()
    except OSError as error:
        # Só o host: a URL completa carrega a assinatura.
        raise TripoError(f"Falha ao baixar de {parts.hostname} ({getattr(error, 'reason', error)}). "
                         "Libere esse host na rede.") from None
    extensions = required_extensions(content)
    target.parent.mkdir(parents=True, exist_ok=True)
    partial = target.with_suffix(".part")
    partial.write_bytes(content)
    partial.replace(target)
    print(f"Salvo: {target} ({len(content) / 1e6:.1f} MB)")
    if extensions:
        print(f"Atenção: o GLB exige {', '.join(extensions)}; confira se o Godot 4.5.1 importa.")
    print(f"Credite em game/assets/CREDITS.md (seção do Tripo), tarefa {data.get('task_id')}.")


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Gera os modelos 3D do VAT Hunters pela API da Tripo.")
    commands = parser.add_subparsers(dest="comando", required=True)
    commands.add_parser("saldo", help="consulta os créditos").set_defaults(run=cmd_saldo)
    commands.add_parser("listar", help="modelos planejados e custo (offline)").set_defaults(run=cmd_listar)
    gen = commands.add_parser("gerar", help="gera um modelo; sem --confirmar só simula")
    gen.add_argument("id", help="id em modelos.json")
    gen.add_argument("--imagem", help="PNG/JPEG de referência (imagem para modelo; o prompt não é usado)")
    gen.add_argument("--textura", choices=COSTS, help="troca o nível de textura da lista")
    gen.add_argument("--confirmar", action="store_true", help="envia de verdade e GASTA créditos")
    gen.add_argument("--repetir", action="store_true", help="gera de novo um modelo que já tem tarefa")
    gen.set_defaults(run=cmd_gerar)
    status = commands.add_parser("status", help="acompanha uma tarefa")
    status.add_argument("ref", help="id do modelo ou task_id")
    status.add_argument("--esperar", action="store_true", help="aguarda terminar")
    status.add_argument("--limite", type=int, default=900, help="segundos de espera (padrão 900)")
    status.set_defaults(run=cmd_status)
    get = commands.add_parser("baixar", help="baixa o GLB para game/assets/models/")
    get.add_argument("ref", help="id do modelo ou task_id")
    get.add_argument("--destino", help="caminho relativo a game/assets/models/")
    get.add_argument("--sobrescrever", action="store_true")
    get.set_defaults(run=cmd_baixar)
    args = parser.parse_args(argv)
    try:
        args.run(args)
    except TripoError as error:
        print(f"Erro: {error}", file=sys.stderr)
        return 1
    except KeyboardInterrupt:
        return 130
    return 0


if __name__ == "__main__":
    sys.exit(main())
