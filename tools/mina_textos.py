"""Gera game/scripts/cases/mina/mine_texts.gd a partir de docs/secoes/C2_FALAS.md, para o jogo e o
documento aprovado nunca divergirem. Uso: python3 tools/mina_textos.py"""
import json, re
from pathlib import Path

R = Path(__file__).resolve().parents[1]
DOC = (R / "docs/secoes/C2_FALAS.md").read_text()
OUT = R / "game/scripts/cases/mina/mine_texts.gd"

CARDS = {"um wendigo": "wendigo", "um urso": "bear", "um fantasma": "ghost", "Davi é a criatura": "davi_beast",
    "fogo": "fire", "prata": "silver", "soterrar": "bury", "Nora": "nora", "Tomás": "tomas", "ninguém": "nobody",
    "Davi": "davi", "Baltazar": "baltazar", "o desabamento": "collapse", "um sorteio marcado": "marked_lot",
    "na queda": "fall", "uma briga": "fight", "medo de ser o escolhido": "fear", "pela prata": "for_silver",
    "o ramal sorteado": "lair"}
LAIRS = {"engine": "a casa de máquinas", "stable": "o estábulo das mulas", "pool": "o poço alagado"}
# título no documento -> [id, lado, lugar, ferramenta]
SEEN = {"Garras no alto": ["claws", "creature"], "Exame do corpo": ["corpse", "creature"], "Rastro que some": ["trail_end", "creature"],
    "Fogueira velha": ["old_fire", "creature"], "Urso comido": ["bear", "creature"], "Nove ganchos": ["hooks", "case"],
    "Aliança na mochila": ["ring", "case"], "Canivete": ["knife", "case"], "Temperatura de Davi": ["davi_cold", "creature"],
    "A conta da despensa": ["pantry", "case"], "Cabana do minério": ["ore_hut", "creature"], "Depósito arrombado": ["broken_store", "creature"],
    "Prata sob o assoalho": ["silver", "case"], "A fresta": ["crack", "creature"], "A cena do sorteio": ["lots", "case"],
    "Palito com talho": ["stick", "case"], "Ossos na câmara": ["bones", "case"], "Roupa rasgada": ["shirt", "creature"],
    "Resposta no cano": ["pipe", "case"], "Respiradouro morno": ["warm_vent", "creature"], "Latas raspadas": ["cans", "case"],
    "Foto pelo respiradouro": ["vent_photo", "case"]}
HOW = {"câmera": "camera", "EMF": "emf", "termômetro": "thermometer"}
PAPERS = {"Caderno de turnos": ["shift_book", "ledger", "Barraco do chefe"], "Ficha da enfermaria": ["sick_file", "note", "Enfermaria"],
    "Folha da despensa": ["pantry_sheet", "ledger", "Despensa"], "Bilhete de Tomás": ["tomas_note", "note", "Câmara"]}
TAPES = {"Pinheiro": ["tape_pine", "Fita do pinheiro", "Pinheiro"], "Câmara do sorteio": ["tape_chamber", "Fita da câmara", "Câmara"],
    "Respiradouro do covil": ["tape_vent", "Fita do respiradouro", "Encosta"], "Refeitório, por fora": ["tape_mess", "Fita do refeitório", "Refeitório"]}
PEOPLE = {"Davi": ["davi", 0, 1.0, "Refeitório"], "Zulmira": ["zulmira", 1, 1.12, "Refeitório"], "Baltazar": ["baltazar", 2, 0.82, "Barraco do chefe"],
    "Inácio": ["inacio", 2, 0.93, "Enfermaria"], "Beto": ["beto", 0, 1.2, "Gerador"]}
# assunto -> id, por pessoa, na ordem do documento
TOPICS = {"davi": ["days", "others", "out", "table", "tomas", "lots", "left"], "zulmira": ["food", "appetite", "gone", "beast", "stove", "bag"],
    "baltazar": ["mine", "collapse", "rescue", "pine", "fifth", "silver"], "inacio": ["patient", "corpse", "record", "weight", "fever"],
    "beto": ["call", "pine", "voice", "pipe", "nora"]}
HELP_AFTER = {"baltazar": ["fifth"], "zulmira": ["stove", "bag"], "inacio": ["weight", "fever"], "beto": ["pipe"]}
NEUTRAL = {"Baralho no alojamento": "cards", "Calendário do refeitório": "calendar", "Bota sem par": "boot", "Capacete na galeria": "helmet",
    "Balança da enfermaria": "scale", "Violão sem corda": "guitar", "Carta de amor": "letter"}
ASIDES = {"Chegada": "arrival", "Nove canecas": "hooks", "Corpo no pinheiro": "pine", "Rastro que some": "trail_end", "Davi serve café": "davi_cold",
    "Boca da mina": "mouth", "Câmara": "chamber", "Cena montada": "lots", "Cano que responde": "pipe"}
STUCK = {"Pinheiro": "pinheiro", "Despensa": "despensa", "Alojamento": "alojamento", "Enfermaria": "enfermaria", "Mata": "mata", "Galeria": "galeria",
    "Câmara": "camara", "Encosta": "encosta", "Barraco do chefe": "chefe"}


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


titles = {k: v[0] for k, v in {**SEEN, **PAPERS}.items()}
titles.update({v[1]: v[0] for v in TAPES.values()})
catalog, points_text = {}, {}
for c in rows(part("## 5. O que se vê", "Papéis, fitas e depoimentos")):
    if c[0] in SEEN:
        name, side = SEEN[c[0]]
        catalog[name] = {"side": side, "tool": HOW.get(c[2], ""), "place": c[1], "title": c[0],
            "cards": [CARDS[x.strip()] for x in c[4].split(",")], "text": tidy(c[3])}
assert len(catalog) == len(SEEN), set(SEEN) - {v["title"] for v in catalog.values()}
offers = {c[0]: [CARDS[x.strip()] for x in c[1].split(",")] for c in rows(part("Papéis, fitas e depoimentos", "### Objetos")) if c[0] != "Prova"}
for title, (name, hand, place) in PAPERS.items():
    body = DOC[DOC.index("**%s** (" % title, DOC.index("## 3. Os quatro")):]
    text = tidy(re.search(r"((?:^>.*\n)+)", body, re.M).group(1).replace("\n>", " ").lstrip("> "))
    catalog[name] = {"side": "case", "tool": "", "place": place, "title": title, "hand": hand, "cards": offers.pop(title), "text": text}
tapes = {}
for c in rows(part("## 4. Fitas", "## 5.")):
    if c[0] in TAPES:
        name, title, place = TAPES[c[0]]
        tapes[name] = tidy(c[1])
        catalog[name] = {"side": "creature", "tool": "recorder", "place": place, "title": title, "cards": offers.pop(title), "text": ""}

residents, opens = {}, {}
for shown, (who, mood, voice, place) in PEOPLE.items():
    block = part("### %s (" % shown, "\n### ")
    grab = lambda key: tidy(re.search(r"\*\*%s:\*\* (.+?)(?= \*\*|\n)" % key, block).group(1))
    person = {"name": shown, "voice": voice, "greeting": grab("Chegada"), "closed": grab("Fechado"), "refusal": grab("Recusa"), "topics": {}, "proofs": {}}
    talks, proofs = [list(rows(t)) for t in block.split("| Prova mostrada |")]
    names = {}
    for topic, c in zip(TOPICS[who], [c for c in talks if c[0] != "Assunto"], strict=True):
        names[c[0]] = topic
        entry = {"name": c[0], "line": tidy(c[2])}
        if c[3] != "igual":
            entry["wary"] = tidy(c[3])
        if c[4] != "—":
            name = "%s_%s" % (who, topic)
            entry["evidence"] = name
            creature = any(x in ("wendigo", "ghost", "bear", "fire", "davi_beast") for x in offers.get(c[4], []))
            catalog[name] = {"side": "creature" if creature else "case", "tool": "talk", "place": place, "title": c[4], "cards": offers.pop(c[4], []), "text": tidy(c[2])}
        if c[1] == "Aberto por prova":
            entry["locked"] = True
        elif c[1].startswith("Com "):
            needs = [titles[t] for t in re.findall("“(.+?)”", c[1])]
            if len(needs) == 1:
                entry["needs"] = needs[0]
            else:
                entry["locked"] = True
                opens.setdefault(who, {})[topic] = needs
        person["topics"][topic] = entry
    for c in proofs:
        if c[0] not in titles:
            continue
        entry = {"line": tidy(c[1])}
        if c[2] != "—":
            entry["unlock"] = names[c[2]]
        person["proofs"][titles[c[0]]] = entry
    residents[who] = person
helps = {}
for c in rows(part("### Ajuda para a noite", "## 3.")):
    if c[0] in PEOPLE:
        who = PEOPLE[c[0]][0]
        helps[who] = tidy(c[2])
        residents[who]["topics"]["help"] = {"name": "Hoje à noite", "line": tidy(c[2]), "evidence": "help_" + who, "locked": True}
# "Temperatura de Davi" e outras provas citadas nas conversas precisam existir.
assert not offers, offers
neutral = {NEUTRAL[c[0]]: [c[0], c[1].strip('"')] for c in rows(part("### Objetos", "### Conferência")) if c[0] in NEUTRAL}
asides = {ASIDES[c[0]]: c[1].strip('"') for c in rows(part("## 6. Os caçadores", "## 7.")) if c[0] in ASIDES}
stuck = [{"place": STUCK[c[0]], "line": "“%s”" % c[1].strip('"')} for c in rows(part("**Beto, quando", "## 8.")) if c[0] in STUCK]


def gd(value, depth=1):
    if isinstance(value, dict) and depth > 0 and value:
        return "{\n%s}" % "".join("%s: %s,\n" % (json.dumps(k, ensure_ascii=False), gd(v, depth - 1)) for k, v in value.items())
    return json.dumps(value, ensure_ascii=False)


cards = {v: k for k, v in CARDS.items() if v != "lair"}
OUT.write_text("""## Textos da Mina do Corvo, aprovados pelo Alex em docs/secoes/C2_FALAS.md. Arquivo gerado por
## tools/mina_textos.py: mude o documento e rode a ferramenta. "lair" vira o ramal sorteado;
## {lauro} e {sobrenome}, os nomes da campanha.
extends RefCounted

const CARDS := %s

const CATALOG := %s

const TAPES := %s

## Humor de chegada: 0 aberto, 1 desconfiado, 2 fechado.
const MOODS := %s

## Assuntos que abrem com qualquer uma destas provas.
const OPENS := %s

const RESIDENTS := %s

## Morador -> assuntos que, uma vez ditos, abrem a conversa sobre a noite.
const HELP_AFTER := %s
const HELP := %s

const NEUTRAL := %s

const ASIDES := %s

const STUCK := %s

const SURNAMES := ["Sarmento", "Quintela", "Barreto", "Valadão"]
const LAUROS := ["Lauro", "Osvaldo", "Gérson", "Jair"]
""" % (gd({**cards, **LAIRS}), gd(catalog), gd(tapes), gd({w: m for w, m, _, _ in PEOPLE.values()}, 0), gd(opens, 0),
       gd(residents, 4), gd(HELP_AFTER, 0), gd(helps), gd(neutral), gd(asides), gd({"x": stuck}, 1)[len('{\n"x": '):-len(',\n}')]))
print(len(catalog), "provas;", sum(len(p["topics"]) for p in residents.values()), "assuntos;", len(stuck), "dicas")
