"""Gera game/scripts/cases/hospital/ward_texts.gd a partir de docs/secoes/C3_FALAS.md, para o jogo e o
documento aprovado nunca divergirem. Uso: python3 tools/hospital_textos.py"""
import json, re
from pathlib import Path

R = Path(__file__).resolve().parents[1]
DOC = (R / "docs/secoes/C3_FALAS.md").read_text()
OUT = R / "game/scripts/cases/hospital/ward_texts.gd"

CARDS = {"um corpo feito de vários": "made", "um fantasma": "ghost", "alguém vivo": "alive", "corrente elétrica": "current", "fogo": "fire",
    "sal": "salt", "luz": "light", "o cômodo sorteado": "lair", "Dalva": "dalva", "Rubens": "rubens", "Amadeu": "amadeu", "ninguém": "nobody",
    "amarrado vivo": "tied", "afogado por acidente": "drowned", "já estava morto": "dead_before", "para ele não subir": "keep_down",
    "pela comporta": "floodgate", "por raiva": "anger", "Prates": "prates", "Dalva sozinha": "dalva_alone"}
CREATURE = {"made", "ghost", "alive", "current", "fire", "salt", "light", "lair"}
LAIRS = {"laundry": "a lavanderia", "linen": "a rouparia", "boiler": "a caldeira"}
# título no documento -> [id, lado]
SEEN = {"Cova muda": ["grave", "creature"], "Exame de Couto": ["corpse", "case"], "Nó das faixas": ["knot", "case"], "Dedo nos lábios": ["finger", "case"],
    "Pedido no bolso": ["request", "case"], "Foto da âncora": ["anchor", "creature"], "Faixa queimada": ["burnt", "creature"], "Pegadas molhadas": ["prints", "creature"],
    "Ralos com carga": ["drains", "creature"], "Cano abafado": ["pipe", "creature"], "Cano morno": ["warm_pipe", "creature"], "Foto antiga": ["old_photo", "creature"],
    "Desenho na parede": ["drawing", "creature"], "Relógio parado": ["clock", "case"], "Fiapo que se mexe": ["shred", "creature"], "Sal na soleira": ["salt_line", "creature"],
    "Lâmpadas quebradas": ["bulbs", "creature"], "Prato de comida": ["plate", "creature"]}
HOW = {"câmera": "camera", "EMF": "emf", "termômetro": "thermometer", "kit": "samples"}
PAPERS = {"Lista de abrigados": ["list", "ledger", "Sala de espera"], "Livro de cirurgias": ["surgery", "ledger", "Arquivo"],
    "Registro de carga": ["load_log", "note", "Casa de força"], "Livro da comporta": ["gate_book", "ledger", "Represa"]}
TAPES = {"Ralo da ala infantil": ["tape_ward", "Fita da ala infantil", "Ala infantil"], "Pé da escada": ["tape_stairs", "Fita do pé da escada", "Pé da escada"],
    "Ralo do quarto": ["tape_room", "Fita do quarto", "Térreo"], "Banheiro da ala": ["tape_bath", "Fita do banheiro", "Banheiro da ala"]}
PEOPLE = {"Dalva": ["dalva", 0, 1.08, "Posto de enfermagem"], "Prates": ["prates", 2, 0.82, "Casa de força"], "Ivone": ["ivone", 1, 1.1, "Enfermaria grande"],
    "Rubens": ["rubens", 0, 0.92, "Sala de espera"], "Amadeu": ["amadeu", 1, 0.86, "Enfermaria grande"], "Neide": ["neide", 0, 1.14, "Enfermaria velha"],
    "Lia e Tino": ["lia", 0, 1.42, "Ala infantil"]}
# assunto -> id, por pessoa, na ordem do documento
TOPICS = {"dalva": ["couto", "shelter", "hospital", "children", "osorio", "miguel", "favor", "song"], "prates": ["generator", "couto", "back_then", "clock", "load", "what"],
    "ivone": ["couto", "last_night", "fight", "boot", "alarm"], "rubens": ["flood", "warning", "couto", "that_night", "police", "hours", "gate"],
    "amadeu": ["boat", "arm", "osorio", "call", "truth"], "neide": ["haunting", "bed_seven", "boy", "light_man", "promise"], "lia": ["friend", "man", "how", "dalva", "fear"]}
HELP_AFTER = {"prates": ["load"], "ivone": ["alarm"], "rubens": ["hours"], "amadeu": ["truth"], "neide": ["promise"]}
NEUTRAL = {"Quadro de avisos": "notices", "Mala na passarela": "suitcase", "Gaiola coberta": "cage", "Cartaz de higiene": "poster", "Cadeira de rodas": "wheelchair",
    "Jogo de dominó": "domino", "Álbum molhado": "album"}
ASIDES = {"Chegada": "arrival", "Capelinha": "chapel", "Abrigo": "shelter", "Couto": "corpse", "Grade": "gate", "Partida com as crianças": "game",
    "Primeiro cano que responde": "pipe", "Fita do quarto": "tape_room", "Dalva pede o favor": "dalva_favor"}
STUCK = {"Capelinha": "capelinha", "Pé da escada": "escada", "Canos": "canos", "Enfermaria grande": "abrigo", "Enfermaria velha": "enfermaria",
    "Casa de força": "forca", "Arquivo": "arquivo", "Laboratório": "laboratorio", "Represa": "represa"}
GAME = {"Convite": "invite", "Alguém se mexe": "caught", "Alguém chega nela": "won", "Contagem no cano": "teach_count", "Batida torta": "teach_peek",
    "Sopro": "teach_breath", "Tino": "teach_hide", "Fim": "end"}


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
    return [CARDS[x.strip()] for x in text.split(",")]


blocks = {shown: part("### %s (" % shown, "\n### ") for shown in PEOPLE}
tables = {shown: [list(rows(t)) for t in block.split("| Prova mostrada |")] for shown, block in blocks.items()}
titles = {k: v[0] for k, v in {**SEEN, **PAPERS}.items()}
titles.update({v[1]: v[0] for v in TAPES.values()})
for shown, (who, *_) in PEOPLE.items():
    talks = [c for c in tables[shown][0] if c[0] != "Assunto" and len(c) == 5]
    for topic, c in zip(TOPICS[who], talks, strict=True):
        if c[4] != "—":
            titles[c[4]] = "%s_%s" % (who, topic)

catalog = {}
for c in rows(part("## 5. O que se vê", "Papéis, fitas e depoimentos")):
    if c[0] in SEEN:
        name, side = SEEN[c[0]]
        catalog[name] = {"side": side, "tool": HOW.get(c[2], ""), "place": c[1], "title": c[0], "cards": cards_of(c[4]), "text": tidy(c[3])}
assert len(catalog) == len(SEEN), set(SEEN) - {v["title"] for v in catalog.values()}
offers = {c[0]: cards_of(c[1]) for c in rows(part("Papéis, fitas e depoimentos", "### Objetos")) if c[0] != "Prova"}
for title, (name, hand, place) in PAPERS.items():
    body = DOC[DOC.index("**%s** (" % title, DOC.index("## 3. Os quatro")):]
    text = tidy(re.search(r"((?:^>.*\n)+)", body, re.M).group(1).replace("\n>", " ").lstrip("> "))
    catalog[name] = {"side": "creature" if name in ("load_log", "surgery") else "case", "tool": "", "place": place, "title": title, "hand": hand,
        "cards": offers.pop(title), "text": text}
tapes = {}
for c in rows(part("## 4. Fitas", "## 5.")):
    if c[0] in TAPES:
        name, title, place = TAPES[c[0]]
        tapes[name] = tidy(c[1])
        catalog[name] = {"side": "creature", "tool": "recorder", "place": place, "title": title, "cards": offers.pop(title), "text": ""}

residents, opens = {}, {}
for shown, (who, mood, voice, place) in PEOPLE.items():
    grab = lambda key: tidy(re.search(r"\*\*%s:\*\* (.+?)(?= \*\*|\n)" % key, blocks[shown]).group(1))
    person = {"name": shown.split(" e ")[0], "voice": voice, "greeting": grab("Chegada"), "closed": grab("Fechado"), "refusal": grab("Recusa"), "topics": {}, "proofs": {}}
    if who == "lia":
        person["greeting"] = person["greeting"].removeprefix("Lia: ")
        person["closed"] = person["refusal"]
    talks = [c for c in tables[shown][0] if c[0] != "Assunto" and len(c) == 5]
    names = {c[0]: topic for topic, c in zip(TOPICS[who], talks)}
    for topic, c in zip(TOPICS[who], talks):
        entry = {"name": c[0], "line": tidy(c[2])}
        if c[3] != "igual":
            entry["wary"] = tidy(c[3])
        if c[4] != "—":
            name = titles[c[4]]
            entry["evidence"] = name
            offered = offers.pop(c[4], [])
            catalog[name] = {"side": "creature" if set(offered) & CREATURE else "case", "tool": "talk", "place": place, "title": c[4], "cards": offered, "text": tidy(c[2])}
        if c[1].startswith("Abert") or c[1] == "Com dez provas":
            entry["locked"] = True
        elif c[1].startswith("Com "):
            needs = [titles[t] for t in re.findall("“(.+?)”", c[1])]
            if len(needs) == 1:
                entry["needs"] = needs[0]
            else:
                entry["locked"] = True
                opens.setdefault(who, {})[topic] = needs
        else:
            assert c[1] == "Sempre", c
        person["topics"][topic] = entry
    for c in (tables[shown][1] if len(tables[shown]) > 1 else []):
        if len(c) != 3 or c[0] not in titles:
            continue
        entry = {"line": tidy(c[1])}
        if c[2] != "—":
            opened = [names[n.strip()] for n in c[2].split(",")]
            entry["unlock"] = opened[0]
            if len(opened) > 1:
                entry["also"] = opened[1:]
        person["proofs"][titles[c[0]]] = entry
    residents[who] = person
helps = {}
for c in rows(part("### Ajuda para a noite", "## 3.")):
    if c[0] in PEOPLE:
        who = PEOPLE[c[0]][0]
        helps[who] = tidy(c[2])
        residents[who]["topics"]["help"] = {"name": "Hoje à noite", "line": tidy(c[2]), "evidence": "help_" + who, "locked": True}
residents["lia"]["topics"]["play"] = {"name": "Jogar estátua", "line": ""}
assert not offers, offers
neutral = {NEUTRAL[c[0]]: [c[0], c[1].strip('"')] for c in rows(part("### Objetos", "### Conferência")) if c[0] in NEUTRAL}


def aside(text):
    found = re.match(r'"(.+?)" No solo: "(.+?)"', text)
    return [found.group(1), found.group(2)] if found else [text.strip('"')] * 2


asides = {ASIDES[c[0]]: aside(c[1]) for c in rows(part("## 6. Os caçadores", "## 7.")) if c[0] in ASIDES}
stuck = [{"place": STUCK[c[0]], "line": "“%s”" % c[1].strip('"')} for c in rows(part("**Lia, quando", "## 8.")) if c[0] in STUCK]
game = {GAME[c[0]]: tidy(c[1]) for c in rows(part("**A partida de estátua**", "### Ajuda")) if c[0] in GAME}
residents["lia"]["topics"]["play"]["line"] = game["invite"]
assert len(asides) == len(ASIDES) and len(stuck) == len(STUCK) and len(game) == len(GAME) and len(neutral) == len(NEUTRAL)


def gd(value, depth=1):
    if isinstance(value, dict) and depth > 0 and value:
        return "{\n%s}" % "".join("%s: %s,\n" % (json.dumps(k, ensure_ascii=False), gd(v, depth - 1)) for k, v in value.items())
    return json.dumps(value, ensure_ascii=False)


cards = {v: k for k, v in CARDS.items() if v != "lair"}
OUT.parent.mkdir(exist_ok=True)
OUT.write_text("""## Textos do Hospital São Lázaro, aprovados pelo Alex em docs/secoes/C3_FALAS.md. Arquivo gerado
## por tools/hospital_textos.py: mude o documento e rode a ferramenta. "lair" vira o cômodo
## sorteado; {sobrenome}, o nome da campanha. As frases dos caçadores vêm em [dupla, solo].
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

## A partida de estátua com Lia.
const GAME := %s

const STUCK := %s

const SURNAMES := ["Queiroz", "Moura", "Teles", "Brandão"]
""" % (gd({**cards, **LAIRS}), gd(catalog), gd(tapes), gd({w: m for w, m, _, _ in PEOPLE.values()}, 0), gd(opens, 0), gd(residents, 4),
       gd(HELP_AFTER, 0), gd(helps), gd(neutral), gd(asides), gd(game), gd({"x": stuck}, 1)[len('{\n"x": '):-len(',\n}')]))
print(len(catalog), "provas;", sum(len(p["topics"]) for p in residents.values()), "assuntos;", len(stuck), "dicas")
