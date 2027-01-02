#!/usr/bin/env python3
"""Confere se cada fala da noite de Porto Amaro está no documento aprovado (C4_FALAS.md).
Uso: python3 tools/porto_confere.py"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TEXTS = ROOT / "game/scripts/cases/porto/port_night_texts.gd"
FALAS = ROOT / "docs/secoes/C4_FALAS.md"


def flat(text: str) -> str:
    return re.sub(r"[\s*“”\"]+", " ", text).strip().lower()


def main() -> int:
    book = flat(FALAS.read_text(encoding="utf-8"))
    missing = []
    total = 0
    for line in TEXTS.read_text(encoding="utf-8").splitlines():
        if line.lstrip().startswith("##") or "func " in line or "preload" in line:
            continue
        for text in re.findall(r'"((?:[^"\\]|\\.)*)"', line):
            # Só frases: identificadores e nomes soltos não contam.
            if " " not in text:
                continue
            total += 1
            # Com nome variável ou narração no meio, cada pedaço é conferido sozinho.
            for piece in re.split(r"[“”]|%s", text):
                if len(flat(piece)) > 3 and flat(piece) not in book:
                    missing.append(text)
                    break
    print(f"{total} textos, {len(missing)} fora do documento")
    for text in missing:
        print("  -", text)
    return 0


if __name__ == "__main__":
    sys.exit(main())
