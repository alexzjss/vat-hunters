"""Gera game/scripts/cases/porto/port_texts.gd a partir de docs/secoes/C4_FALAS.md, para o jogo e o
documento aprovado nunca divergirem. Uso: python3 tools/porto_textos.py"""
import json, re
from pathlib import Path

R = Path(__file__).resolve().parents[1]
DOC = (R / "docs/secoes/C4_FALAS.md").read_text()
OUT = R / "game/scripts/cases/porto/port_texts.gd"

CARDS = {"alguém que perdeu o rosto": "faceless", "um fantasma": "ghost", "um irmão gêmeo": "twin", "prata": "silver", "fogo": "fire", "espelho": "mirror",
    "o retrato de {retratista}": "portrait", "o retrato de {antigo dono}": "portrait_owner", "o retrato de {cliente}": "portrait_client",
    "o covil sorteado": "lair", "Lurdes": "lurdes", "Moraes": "moraes", "Otávio": "otavio", "Nico": "nico", "Irene": "irene", "Evaristo": "evaristo",
    "a criatura": "creature", "ninguém": "nobody", "um golpe à porta": "blow", "afogado": "drowned", "queimado": "burned",
    "tomou-o pela cópia": "mistaken", "pelo seguro": "insurance", "pelo incêndio": "arson"}
CREATURE = {"faceless", "ghost", "twin", "silver", "fire", "mirror", "portrait", "portrait_owner", "portrait_client", "lair", "lurdes", "moraes", "otavio"}
LAIRS = {"studio": "o estúdio queimado", "icehouse": "o frigorífico", "cinema": "o cinema"}
SEEN = {"Lurdes, hoje e antes": "lurdes_faces", "Moraes, hoje e antes": "moraes_faces", "Otávio, hoje e antes": "otavio_faces", "Vitrine do estúdio": "window",
    "Retrato da ponta": "flipped", "Maçaneta do estúdio": "knob", "Cama do quarto escuro": "bed", "Pele largada": "skin", "Dois rastros": "tracks",
    "A mesa de Jonas": "table", "Soleira lavada": "sill", "Manga rasgada": "sleeve", "Apólice do barco": "policy", "Gancho do cais": "hook",
    "Botas e camisa": "boots", "Foto do corpo": "corpse", "Aliança de Jonas": "ring", "Chave do estúdio": "key", "Faca de Jonas": "knife",
    "Negativo": "negative", "Retrato revelado": "portrait", "Placa do estúdio": "plate", "Cliente da vitrine": "client", "Espelho coberto": "covered_mirror",
    "Sais de prata": "salts", "Cômodo morno": "warm_room", "Fundo pintado": "backdrop", "Recibo da balsa": "receipt"}
OPENERS = {"Fita de Rosália": "ribbon", "Distintivo na balsa": "badge", "Jornal no túmulo": "newspaper"}
HOW = {"câmera": "camera", "EMF": "emf", "termômetro": "thermometer"}
PAPERS = {"Caderno de encomendas": ["orders", "ledger", "Lanchonete"], "Laudo de Jonas": ["report", "note", "Delegacia"],
    "Livro de venenos": ["poisons", "ledger", "Farmácia"], "Bilhete do retratista": ["letter", "note", "Praça"]}
TAPES = {"Grade do covil": ["tape_grate", "Fita da grade", "Porto"], "Estúdio queimado": ["tape_studio", "Fita do estúdio", "Estúdio"],
    "Soleira de Jonas": ["tape_sill", "Fita da soleira", "Casa de Jonas"], "Lama do canal": ["tape_mud", "Fita da lama", "Lama"]}
# id, humor, altura da voz, lugar
DEEP = {"Lurdes": ["lurdes", 0, 1.06, "Lanchonete"], "Moraes": ["moraes", 1, 1.0, "Delegacia"], "Otávio": ["otavio", 0, 0.88, "Farmácia"],
    "Evaristo": ["evaristo", 2, 0.76, "Galpão das redes"], "Irene": ["irene", 1, 1.12, "Casa de Jonas"], "Nico": ["nico", 1, 1.04, "Casa de Nico"]}
TWIN = ("Lurdes", "Moraes", "Otávio")
SHORT = {"Rosália": ["rosalia", 1.1, "Porta de Rosália"], "Vilma": ["vilma", 1.16, "Porta de Vilma"], "Graça": ["graca", 1.05, "Frigorífico"],
    "Donato": ["donato", 0.84, "Porta de Donato"], "Celso": ["celso", 0.95, "Cinema"], "Zeca": ["zeca", 0.92, "Cemitério"]}
TOPICS = {"lurdes": ["jonas", "town", "studio", "portraitist", "orders", "channel", "knife"], "moraes": ["jonas", "two_places", "fire", "clothes", "call", "ferry", "knife"],
    "otavio": ["corpse", "nico", "sleep", "coffee", "blow", "newspaper", "knife"], "evaristo": ["jonas", "net", "wife", "monster"],
    "irene": ["night", "insurance", "leaving", "father", "table", "knocker"], "nico": ["hands", "master", "learning", "door", "negative", "name"]}
NEUTRAL = {"Cardápio da lanchonete": "menu", "Ingresso antigo": "ticket", "Manequim da costureira": "dummy", "Cartaz de regata": "regatta",
    "Cinzeiro da delegacia": "ashtray", "Boia com nome de barco": "buoy", "Balança da farmácia": "scale"}
ASIDES = {"Chegada": "arrival", "Jonas está morto": "lurdes_jonas", "Vitrine": "window", "Dois rastros": "tracks", "Mesa montada": "table",
    "Retrato surgindo": "portrait", "Grade do covil": "tape_grate", "Combinar o sinal": "signal"}
STUCK = {"Lanchonete": "lanchonete", "Delegacia": "delegacia", "Farmácia": "farmacia", "Casa de Jonas": "casa_jonas", "Estúdio": "estudio",
    "Lama": "lama", "Casa de Nico": "casa_nico", "Cemitério": "cemiterio", "Cais": "cais"}


def part(start, end):
    a = DOC.index(start)
    return DOC[a:DOC.index(end, a + len(start))]


def rows(text):
    for line in text.splitlines():
        if line.startswith("|"):
            cells = [c.strip() for c in line.strip().strip("|").split("|")]
            if not set(cells[0]) <= set("-: "):
                yield cells


def tidy(text):
    return " ".join(text.replace("*", "").split())


def cards_of(text):
    return [] if text == "—" else [CARDS[x.strip()] for x in text.split(",")]


def side_of(cards):
    return "creature" if set(cards) & CREATURE else "case"


blocks = {who: part("### %s (" % who, "\n##") for who in DEEP}
tables = {who: [list(rows(t)) for t in block.split("| Prova mostrada |")] for who, block in blocks.items()}
titles = {**SEEN, **OPENERS, **{k: v[0] for k, v in PAPERS.items()}, **{v[1]: v[0] for v in TAPES.values()}}
for shown, (who, *_) in DEEP.items():
    talks = [c for c in tables[shown][0] if c[0] != "Assunto" and len(c) > 3]
    for topic, c in zip(TOPICS[who], talks, strict=True):
        if c[-1] != "—":
            titles[c[-1]] = "%s_%s" % (who, topic)
for c in rows(part("## 4. Os seis curtos", "### Ajuda")):
    name = c[0].split("**")[1] if "**" in c[0] else ""
    if name in SHORT:
        titles[c[3]] = SHORT[name][0] + "_saw"

catalog = {}
for c in rows(part("## 7. O que se vê", "Papéis, fitas e depoimentos")):
    if c[0] in SEEN:
        cards = cards_of(c[4])
        catalog[SEEN[c[0]]] = {"side": side_of(cards), "tool": HOW.get(c[2], ""), "place": c[1], "title": c[0], "cards": cards, "text": tidy(c[3]).strip()}
assert len(catalog) == len(SEEN), set(SEEN.values()) - set(catalog)
for c in rows(part("### Provas que só servem", "### Objetos")):
    if c[0] in OPENERS:
        catalog[OPENERS[c[0]]] = {"side": "case", "tool": "", "place": c[1], "title": c[0], "cards": [], "text": tidy(c[2]), "optional": True}
offers = {c[0]: cards_of(c[1]) for c in rows(part("Papéis, fitas e depoimentos", "### Provas que só")) if c[0] != "Prova"}
papers = DOC.index("## 5. Os quatro papéis")
for title, (name, hand, place) in PAPERS.items():
    body = DOC[DOC.index("**%s** (" % title, papers):]
    text = re.search(r"((?:^>.*\n)+)", body, re.M).group(1)
    cards = offers.pop(title)
    catalog[name] = {"side": side_of(cards), "tool": "", "place": place, "title": title, "hand": hand, "cards": cards,
        "text": tidy(" ".join(line.lstrip("> ") for line in text.splitlines()))}
tapes = {}
for c in rows(part("## 6. Fitas", "## 7.")):
    if c[0] in TAPES:
        name, title, place = TAPES[c[0]]
        cards = offers.pop(title)
        tapes[name] = tidy(c[1])
        catalog[name] = {"side": side_of(cards), "tool": "recorder", "place": place, "title": title, "cards": cards, "text": ""}

residents, opens = {}, {}
for shown, (who, mood, voice, place) in DEEP.items():
    twin = shown in TWIN
    person = {"name": shown, "voice": voice, "topics": {}, "proofs": {}}
    head = blocks[shown].split("\n|")[0]
    for key, label in (("greeting", "Chegada"), ("closed", "Fechad[oa]"), ("refusal", "Recusa")):
        text = tidy(re.search(r"\*\*%s:\*\* (.+?)(?= \*\*|\n|$)" % label, head).group(1))
        mine, _, fake = text.partition(" Cópia: ")
        person[key] = mine
        if twin:
            person["copy_" + key] = fake or mine
    talks = [c for c in tables[shown][0] if c[0] != "Assunto" and len(c) > 3]
    names = {c[0]: topic for topic, c in zip(TOPICS[who], talks)}
    for topic, c in zip(TOPICS[who], talks):
        entry = {"name": c[0], "line": tidy(c[2])}
        if twin:
            entry["copy"] = tidy(c[3])
        elif len(c) == 5 and c[3] != "igual":
            entry["wary"] = tidy(c[3])
        if c[-1] != "—":
            name = titles[c[-1]]
            entry["evidence"] = name
            cards = offers.pop(c[-1], [])
            catalog[name] = {"side": side_of(cards), "tool": "talk", "place": place, "title": c[-1], "cards": cards, "text": tidy(c[2])}
        if c[1].startswith("Abert"):
            entry["locked"] = True
        elif c[1].startswith("Com "):
            needs = [titles[t] for t in re.findall("“(.+?)”", c[1])]
            assert len(needs) == 1, c
            entry["needs"] = needs[0]
        else:
            assert c[1] == "Sempre", c
        person["topics"][topic] = entry
    for c in tables[shown][1]:
        if c[0] not in titles:
            continue
        entry = {"line": tidy(c[1])}
        if twin:
            entry["copy"] = tidy(c[2])
        if c[-1] != "—":
            entry["unlock"] = names[c[-1]]
        person["proofs"][titles[c[0]]] = entry
    residents[who] = person
for c in rows(part("## 4. Os seis curtos", "### Ajuda")):
    name = c[0].split("**")[1] if "**" in c[0] else ""
    if name not in SHORT:
        continue
    who, voice, place = SHORT[name]
    cards = offers.pop(c[3], [])
    catalog[who + "_saw"] = {"side": side_of(cards), "tool": "talk", "place": place, "title": c[3], "cards": cards, "text": tidy(c[2]), "optional": not cards}
    residents[who] = {"name": name, "voice": voice, "greeting": tidy(c[1]), "closed": tidy(c[1]), "refusal": tidy(c[4]), "proofs": {},
        "topics": {"saw": {"name": "O que viu", "line": tidy(c[2]), "evidence": who + "_saw"}, "portraitist": {"name": "O retratista", "line": tidy(c[4])}}}
assert not offers, offers
helps = {}
for c in rows(part("### Ajuda para a noite", "## 5.")):
    if c[0] in DEEP or c[0] in SHORT:
        who = (DEEP.get(c[0]) or SHORT.get(c[0]))[0]
        helps[who] = tidy(c[2])
        residents[who]["topics"]["help"] = {"name": "Hoje à noite", "line": tidy(c[2]), "evidence": "help_" + who, "locked": True}
# Graça e Donato respondem a provas, pela tabela da ajuda.
residents["graca"]["proofs"]["tracks"] = {"line": helps["graca"], "unlock": "help", "evidence": "help_graca"}
residents["donato"]["proofs"]["ring"] = {"line": helps["donato"], "unlock": "help", "evidence": "help_donato"}
neutral = {NEUTRAL[c[0]]: [c[0], c[1].strip('"')] for c in rows(part("### Objetos", "### Conferência")) if c[0] in NEUTRAL}


def aside(text):
    found = re.match(r'"(.+?)" No solo: "(.+?)"', text)
    return [found.group(1), found.group(2)] if found else [text.strip('"')] * 2


asides = {ASIDES[c[0]]: aside(c[1]) for c in rows(part("## 8. Os caçadores", "## 9.")) if c[0] in ASIDES}
stuck = [{"place": STUCK[c[0]], "line": "“%s”" % c[1].strip('"')} for c in rows(part("## 9. O rádio", "## 10.")) if c[0] in STUCK]
assert len(asides) == len(ASIDES) and len(stuck) == len(STUCK) and len(neutral) == len(NEUTRAL) and len(helps) == 4


def gd(value, depth=1):
    if isinstance(value, dict) and depth > 0 and value:
        return "{\n%s}" % "".join("%s: %s,\n" % (json.dumps(k, ensure_ascii=False), gd(v, depth - 1)) for k, v in value.items())
    return json.dumps(value, ensure_ascii=False)


cards = {v: k for k, v in CARDS.items() if v != "lair"}
OUT.parent.mkdir(exist_ok=True)
OUT.write_text("""## Textos de Porto Amaro, aprovados pelo Alex em docs/secoes/C4_FALAS.md. Arquivo gerado por
## tools/porto_textos.py: mude o documento e rode a ferramenta. "lair" vira o covil sorteado;
## {retratista}, {antigo dono}, {cliente}, {covil} e {casa da faca}, os da campanha. Em Lurdes, Moraes e Otávio,
## `copy` é o que diz a cópia. As frases dos caçadores vêm em [dupla, solo].
extends RefCounted

const CARDS := %s

const CATALOG := %s

const TAPES := %s

## Humor de chegada: 0 aberto, 1 desconfiado, 2 fechado.
const MOODS := %s

const RESIDENTS := %s

const HELP := %s

const NEUTRAL := %s

const ASIDES := %s

const STUCK := %s

const NAMES := ["Abel", "Ciro", "Heitor"]
""" % (gd({**cards, **LAIRS}), gd(catalog), gd(tapes), gd({w: m for w, m, _, _ in DEEP.values()}, 0), gd(residents, 4), gd(helps), gd(neutral), gd(asides),
       gd({"x": stuck}, 1)[len('{\n"x": '):-len(',\n}')]))
print(len(catalog), "provas;", sum(len(p["topics"]) for p in residents.values()), "assuntos;", len(stuck), "dicas")
