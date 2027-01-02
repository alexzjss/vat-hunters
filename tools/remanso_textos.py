"""Gera game/scripts/cases/remanso/fundo_texts.gd a partir de docs/secoes/C5_FALAS.md, para o jogo e o
documento aprovado nunca divergirem. Uso: python3 tools/remanso_textos.py"""
import json, re
from pathlib import Path

R = Path(__file__).resolve().parents[1]
DOC = (R / "docs/secoes/C5_FALAS.md").read_text()
OUT = R / "game/scripts/cases/remanso/fundo_texts.gd"

CARDS = {"o fantasma de Helena": "ghost", "uma mulher viva": "alive", "assalto na estrada": "robbery", "o nome das meninas": "names", "o nome Sofia": "sofia",
    "sal": "salt", "o vestido": "dress", "o covil sorteado": "lair", "o casarão": "house", "Helena": "helena", "Augusto": "augusto", "Odete": "odete",
    "ninguém, mudaram-se": "moved", "na banheira": "bath", "no rio": "river", "de febre": "fever", "ele ia levá-las": "taking", "histeria": "hysteria",
    "por causa de Odete": "affair", "Augusto Vidal": "vidal", "Genésio": "genesio", "Queiroz": "queiroz", "um zelador": "keeper"}
CREATURE = {"ghost", "alive", "robbery", "names", "sofia", "salt", "dress", "lair", "house"}
LAIRS = {"bridge": "embaixo da ponte", "wheel": "a roda d'água", "boat": "o barco virado"}
SEEN = {"Carro de Valter": "valter_car", "Carteira cheia": "wallet", "Banco molhado": "wet_seat", "Rádio desligado": "radio_off", "A curva": "curve",
    "Batom no espelho": "lipstick", "Dois pares de pés": "footprints", "Valter": "valter", "Linha de bordado": "thread", "Resto na pegada": "residue",
    "Água fria": "cold_water", "Janela a mais": "window", "Parede do corredor": "wall", "Pés de ferro": "iron_feet", "Altura na porta": "heights",
    "Quarto montado": "staged_room", "Três passagens": "tickets", "Cinto pendurado": "belt", "Duas pedras": "stones", "A conta a lápis": "bill",
    "Caixão com tábuas": "coffin", "Jazigo mudo": "mute_tomb", "Cama morna": "warm_bed", "Sal pisado": "salt_line", "Busto": "bust", "Pasta vazia": "folder",
    "Cartas de Odete": "letters", "Livro de consultas": "visits", "Vestido no molde": "pattern", "A última viagem": "last_trip",
    "Aliança no cinzeiro": "ring", "Os nomes": "names"}
HOW = {"câmera": "camera", "EMF": "emf", "termômetro": "thermometer"}
PLACES = {"Portão": "Portão", "Do portão ao remanso": "Remanso", "Dois lugares": "Escola", "Casarão, banheiro": "Casarão", "Casarão, cozinha": "Casarão",
    "Casarão, em cima": "Casarão", "Casarão, escritório": "Casarão", "Casarão, quarto do casal": "Casarão"}
PAPERS = {"Queixa de Helena": ["complaint", "typed", "Delegacia"], "Laudo": ["report", "note", "Consultório"],
    "Bilhete de Helena": ["note", "letter", "Atrás da capela"], "Recibo do cartório": ["receipt", "typed", "Casarão"]}
TAPES = {"Portão do casarão": ["tape_gate", "Fita do portão", "Portão"], "Pátio dos carros": ["tape_yard", "Fita do pátio", "Pátio"],
    "Covil": ["tape_lair", "Fita do covil", "Covil"], "Porta da serraria": ["tape_mill", "Fita da serraria", "Serraria"]}
# id, altura da voz, lugar
FOLK = {"Zefa": ["zefa", 1.02, "Atrás da capela"], "Queiroz": ["queiroz", 0.8, "Delegacia"], "Dr. Sales": ["sales", 0.9, "Consultório"],
    "Odete": ["odete", 1.06, "Armazém"], "Genésio": ["genesio", 0.84, "Casa de Genésio"], "Marina": ["marina", 1.14, "Escola"]}
MOOD = {"aberta": 0, "aberto": 0, "desconfiada": 1, "desconfiado": 1, "fechada": 2, "fechado": 2}
TOPICS = {"zefa": ["family", "house", "woman", "water", "stones", "stopped"], "queiroz": ["dead", "truck", "vidal", "night", "burial"],
    "sales": ["helena", "girls", "driver", "dates", "death"], "odete": ["town", "augusto", "keeper", "girls", "shopping"],
    "genesio": ["cats", "doctor", "job", "burial", "inside"], "marina": ["friend", "younger", "register", "bedroom", "road"]}
NEUTRAL = {"Mostruário de Valter": "brushes", "Santinho no painel": "saint", "Serra parada": "saw", "Placa da oficina": "garage",
    "Metrônomo na sala de música": "metronome", "Mapa da sala de aula": "map", "Balança do armazém": "scale"}
ASIDES = {"Chegada": "arrival", "Carro de Valter": "valter_car", "Dois pares de pés": "footprints", "Não há zelador": "odete_keeper",
    "Pés de ferro no ladrilho": "iron_feet", "Caixão com tábuas": "coffin", "O busto, depois de desmascarado": "bust"}
STUCK = {"Portão": "gate", "Remanso": "cove", "Delegacia": "station", "Consultório": "clinic", "Armazém": "store", "Escola": "school", "Casarão": "house", "Estrada": "road"}
# Os dois pedaços dos nomes não oferecem resposta: juntos é que viram a prova "Os nomes".
HALVES = {"register": ["Livro raspado", "Escola", "O começo de cada nome: “{a1}…” e “{b1}…”. O resto foi raspado."],
    "half": ["Segundo pedaço", "{lugar}", "O fim de cada nome: “…{a2}” e “…{b2}”."]}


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


def bare(text):
    return tidy(text).strip("“”\"")


def cards_of(text):
    if text == "—":
        return []
    text = text.replace("ninguém, mudaram-se", "@")
    return [CARDS["ninguém, mudaram-se" if x.strip() == "@" else x.strip()] for x in text.split(",")]


def side_of(cards):
    return "creature" if set(cards) & CREATURE else "case"


blocks = {who: part("### %s (" % who, "\n##") for who in FOLK}
tables = {who: [list(rows(t)) for t in block.split("| Prova mostrada |")] for who, block in blocks.items()}
titles = {**SEEN, **{k: v[0] for k, v in PAPERS.items()}, **{v[1]: v[0] for v in TAPES.values()}, **{v[0]: k for k, v in HALVES.items()}}
for shown, (who, *_) in FOLK.items():
    for topic, c in zip(TOPICS[who], [c for c in tables[shown][0] if c[0] != "Assunto"], strict=True):
        if c[-1] != "—":
            titles[c[-1]] = "%s_%s" % (who, topic)

catalog = {}
for c in rows(part("## 6. O que se vê", "Papéis, fitas e depoimentos")):
    if c[0] in SEEN:
        cards = cards_of(c[4])
        catalog[SEEN[c[0]]] = {"side": side_of(cards), "tool": HOW.get(c[2], ""), "place": PLACES.get(c[1], c[1]), "title": c[0], "cards": cards, "text": tidy(c[3])}
assert len(catalog) == len(SEEN), set(SEEN.values()) - set(catalog)
for id, (title, place, text) in HALVES.items():
    catalog[id] = {"side": "creature", "tool": "", "place": place, "title": title, "cards": [], "text": text}
offers = {c[0]: cards_of(c[1]) for c in rows(part("Papéis, fitas e depoimentos", "### Objetos que não")) if c[0] != "Prova"}
papers = DOC.index("## 3. Os quatro papéis")
for title, (name, hand, place) in PAPERS.items():
    body = DOC[DOC.index("**%s** (" % title, papers):]
    text = re.search(r"((?:^>.*\n)+)", body, re.M).group(1)
    cards = offers.pop(title)
    catalog[name] = {"side": side_of(cards), "tool": "", "place": place, "title": title, "hand": hand, "cards": cards,
        "text": tidy(" ".join(line.lstrip("> ") for line in text.splitlines()))}
tapes = {}
for c in rows(part("## 5. Fitas", "## 6.")):
    if c[0] in TAPES:
        name, title, place = TAPES[c[0]]
        cards = offers.pop(title)
        tapes[name] = tidy(c[1])
        catalog[name] = {"side": side_of(cards), "tool": "recorder", "place": place, "title": title, "cards": cards, "text": ""}

residents, moods, both, topic_named = {}, {}, {}, {}
for shown, (who, voice, place) in FOLK.items():
    moods[who] = MOOD[re.search(r"### .+? \((\w+)\)", blocks[shown]).group(1)]
    person = {"name": shown, "voice": voice, "topics": {}, "proofs": {}}
    head = blocks[shown].split("\n|")[0]
    for key, label in (("greeting", "Chegada"), ("closed", "Fechad[oa]"), ("refusal", "Recusa")):
        person[key] = tidy(re.search(r"\*\*%s:\*\* (.+?)(?= \*\*|\n|$)" % label, head).group(1))
    talks = [c for c in tables[shown][0] if c[0] != "Assunto"]
    names = {c[0]: topic for topic, c in zip(TOPICS[who], talks)}
    topic_named[who] = {c[0]: (topic, titles.get(c[-1], "")) for topic, c in zip(TOPICS[who], talks)}
    for topic, c in zip(TOPICS[who], talks):
        entry = {"name": c[0], "line": tidy(c[2])}
        if len(c) == 5 and c[3] != "igual":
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
            if len(needs) == 1:
                entry["needs"] = needs[0]
            else:
                # A base só conhece uma prova por assunto: com duas, quem abre é o caso.
                entry["locked"] = True
                both[who + "/" + topic] = needs
        else:
            assert c[1] == "Sempre", c
        person["topics"][topic] = entry
    for c in tables[shown][1]:
        if c[0] not in titles:
            continue
        entry = {"line": tidy(c[1])}
        if c[-1] != "—":
            entry["unlock"] = names[c[-1]]
        person["proofs"][titles[c[0]]] = entry
    residents[who] = person
assert not offers, offers
helps, after = {}, {}
for c in rows(part("### Ajuda para a noite", "## 3.")):
    if c[0] in FOLK:
        who = FOLK[c[0]][0]
        helps[who] = tidy(c[2])
        after[who] = topic_named[who][bare(c[1])][1]
        assert after[who], c
        residents[who]["topics"]["help"] = {"name": "Hoje à noite", "line": tidy(c[2]), "evidence": "help_" + who, "locked": True}
neutral = {NEUTRAL[c[0]]: [c[0], bare(c[1])] for c in rows(part("### Objetos", "### Conferência")) if c[0] in NEUTRAL}
asides = {ASIDES[c[0]]: bare(c[1]) for c in rows(part("## 7. Os caçadores", "## 8.")) if c[0] in ASIDES}
windows = next(c[1] for c in rows(part("## 7. Os caçadores", "## 8.")) if c[0] == "Contando janelas")
asides["four"], asides["three"] = re.findall("“(.+?)”", windows)
stuck = [{"place": STUCK[c[0]], "line": tidy(c[1])} for c in rows(part("**Américo, quando", "**Depois de desmascarado")) if c[0] in STUCK]
unmasked = tidy(re.search(r"quem ajuda é Marina: (“.+?”)", DOC, re.S).group(1))
assert len(asides) == len(ASIDES) + 2 and len(stuck) == len(STUCK) and len(neutral) == len(NEUTRAL) and len(helps) == 6


def gd(value, depth=1):
    if isinstance(value, dict) and depth > 0 and value:
        return "{\n%s}" % "".join("%s: %s,\n" % (json.dumps(k, ensure_ascii=False), gd(v, depth - 1)) for k, v in value.items())
    return json.dumps(value, ensure_ascii=False)


cards = {v: k for k, v in CARDS.items() if v != "lair"}
OUT.write_text("""## Textos de Remanso Fundo, aprovados pelo Alex em docs/secoes/C5_FALAS.md. Arquivo gerado por
## tools/remanso_textos.py: mude o documento e rode a ferramenta. "lair" vira o covil sorteado; {velha}, {nova} e os
## pedaços {a1}, {a2}, {b1}, {b2}, os nomes da campanha. As falas do carro estão em ride_texts.gd.
extends RefCounted

const CARDS := %s

const CATALOG := %s

const TAPES := %s

## Humor de chegada: 0 aberto, 1 desconfiado, 2 fechado.
const MOODS := %s

const RESIDENTS := %s

const HELP := %s

## Morador -> a prova que o faz oferecer ajuda.
const HELP_AFTER := %s

## Assunto -> as duas provas que o abrem.
const BOTH := %s

const NEUTRAL := %s

const ASIDES := %s

const STUCK := %s

const UNMASKED := %s

## O par de cada campanha, e onde cada nome se parte.
const NAMES := [["Cla", "ra", "In", "ês"], ["Lau", "ra", "Bea", "triz"], ["Jú", "lia", "Mar", "ta"]]
""" % (gd({**cards, **LAIRS}), gd(catalog), gd(tapes), gd(moods, 0), gd(residents, 4), gd(helps), gd(after, 0), gd(both, 0), gd(neutral), gd(asides),
       gd({"x": stuck}, 1)[len('{\n"x": '):-len(',\n}')], json.dumps(unmasked, ensure_ascii=False)))
print(len(catalog), "provas;", sum(len(p["topics"]) for p in residents.values()), "assuntos;", len(stuck), "dicas")
