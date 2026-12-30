"""Desenha o esboço do Vale de Alkor visto de cima (usado por build_world.py)."""
import numpy as np
from PIL import Image, ImageDraw, ImageFont

SIZE, SIDE, LEG = 2400, 2400, 760
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans%s.ttf"
f = lambda n, b=False: ImageFont.truetype(FONT % ("-Bold" if b else ""), n)


def draw(world, D, names, out):
    h, coast, river, bed, (dam, lake, lake_level), roads, nodes = world
    half = D["half"]
    n = h.shape[0]
    gz, gx = np.gradient(h, 4000 / (n - 1))
    light = np.clip(0.78 - 0.9 * (gx * -0.6 + gz * -0.6) * -1, 0.35, 1.2)
    stops = [(-20, (70, 100, 118)), (-0.5, (104, 138, 150)), (0, (160, 160, 128)), (25, (128, 140, 100)), (55, (108, 124, 90)),
             (100, (122, 126, 108)), (125, (205, 210, 212)), (260, (240, 244, 247))]
    col = np.stack([np.interp(h, [s[0] for s in stops], [s[1][c] for s in stops]) for c in range(3)], -1)
    col = np.where((h < 0)[..., None], col, col * light[..., None])
    contour = (np.floor(h / 20) != np.floor(np.roll(h, 1, 0) / 20)) | (np.floor(h / 20) != np.floor(np.roll(h, 1, 1) / 20))
    col[contour & (h > 1)] *= 0.86
    im = Image.fromarray(np.clip(col, 0, 255).astype("uint8")).resize((SIZE, SIDE), Image.LANCZOS)
    page = Image.new("RGB", (SIZE + LEG, SIDE), "#ece5d3")
    page.paste(im)
    d = ImageDraw.Draw(page)
    P = lambda p: ((p[0] + half) * SIZE / (2 * half), (p[1] + half) * SIDE / (2 * half))
    line = lambda pts, c, w: d.line([P(q) for q in pts], fill=c, width=w, joint="curve")
    blue = "#4f7f97"
    line(river, blue, 13)
    line(river[min(dam, lake):max(dam, lake) + 1], blue, 58)
    a = P(river[dam])
    d.line([a[0] - 38, a[1], a[0] + 38, a[1]], fill="#33302b", width=11)
    colour = {"a": "#3a3a3c", "d": "#8a5a2e", "s": "#8fa3b8"}
    for r in roads:
        line(r["path"], "#f6f0e0", 18)
    for r in roads:
        cuts = np.flatnonzero(r["kind"][1:] != r["kind"][:-1]) + 1
        for run in np.split(np.arange(len(r["path"])), cuts):
            line(r["path"][run[0]:run[-1] + 2], colour[r["kind"][run[0]][0]], 12)
        b = np.flatnonzero(r["bridge"])
        for run in np.split(b, np.flatnonzero(np.diff(b) > 1) + 1):
            if len(run) > 1:
                line(r["path"][run[0]:run[-1] + 1], "#c23b22", 15)

    def tag(xy, text, font, fill="#1d1b18", back="#f6f0e0", anchor="mm"):
        box = d.textbbox(xy, text, font=font, anchor=anchor)
        d.rounded_rectangle([box[0] - 7, box[1] - 5, box[2] + 7, box[3] + 5], 6, fill=back)
        d.text(xy, text, font=font, fill=fill, anchor=anchor)

    for t in D["traps"]:
        p = roads[t["road"]]["path"]
        x, y = P(p[int(t["t"] * (len(p) - 1))])
        d.ellipse([x - 15, y - 15, x + 15, y + 15], fill="#5b3414" if t["kind"] == "mud" else "#ffffff", outline="#1d1b18", width=4)
    for x, y in map(P, D["fuel_on_foot"]):
        d.rectangle([x + 16, y - 26, x + 32, y - 6], fill="#e0a020", outline="#1d1b18", width=3)
    for p in D["reserved"]:
        x, y = P(p["center"]); q = p["radius"] * SIZE / (2 * half)
        d.ellipse([x - q, y - q, x + q, y + q], outline="#1d1b18", width=4)
        tag((x, y), p["name"], f(24))
    for p in D["poi"]:
        x, y = P(p["at"])
        d.polygon([(x, y - 19), (x + 18, y + 14), (x - 18, y + 14)], fill="#2f6b4f", outline="#f6f0e0", width=3)
        tag((x, y + 36), p["name"], f(24), "#1f4a37")
    for p in D["pumps"]:
        x, y = P(p["at"])
        d.rectangle([x - 14, y - 14, x + 14, y + 14], fill="#e0a020", outline="#1d1b18", width=4)
    for i, p in enumerate(D["places"]):
        x, y = P(p["center"]); q = p["radius"] * SIZE / (2 * half)
        post = p["id"] == "posto"
        d.ellipse([x - q, y - q, x + q, y + q], outline="#e0a020" if post else "#c23b22", width=7)
        d.line([P(p["node"]), (x, y)], fill="#c23b22" if not post else "#e0a020", width=5)
        tag((x + 205, y + q + 22) if post else (x, y + q + 26) if "remanso" in p["name"].lower() else (x, y - q - 24), p["name"] if post else f"{i + 1}. {p['name']}", f(34, True))
    for r in roads:
        k = int(len(r["path"]) * D.get("tag_at", {}).get(f"{r['from']}>{r['to']}", 0.5))
        x, y = P(r["path"][k])
        tag((x, y), f"{int(r['time'] // 60)}:{int(r['time'] % 60):02d}", f(25, True), "#ffffff", "#1d1b18")
    d.text(P((1720, 1250)), "MAR", font=f(46, True), fill="#dfe9ee", anchor="mm")
    d.text(P((-1000, -1850)), "SERRA NEVADA", font=f(46, True), fill="#4b5a68", anchor="mm")
    tag(P((-420, 1690)), D["river_name"], f(28), "#ffffff", blue)
    x0, y0 = SIZE + 45, 60
    d.text((x0, y0), D["region"], font=f(64, True), fill="#1d1b18"); y0 += 84
    d.text((x0, y0), "Esboço, 4 x 4 km, norte em cima", font=f(30), fill="#4d473c"); y0 += 80
    items = [("line", "#3a3a3c", "Asfalto"), ("line", "#8a5a2e", "Terra"), ("line", "#8fa3b8", "Neve na pista"), ("line", "#c23b22", "Ponte"),
             ("ring", "#c23b22", "Lugar de caso"), ("tri", "#2f6b4f", "Lugar para explorar"), ("sq", "#e0a020", "Bomba (meio tanque)"),
             ("can", "#e0a020", "Galão a pé"), ("dot", "#5b3414", "Lama funda"), ("dot", "#ffffff", "Neve alta"), ("time", "", "Tempo do trecho")]
    for kind, c, text in items:
        x, y = x0 + 35, y0 + 20
        if kind == "line": d.line([x - 35, y, x + 35, y], fill=c, width=12)
        if kind == "ring": d.ellipse([x - 20, y - 20, x + 20, y + 20], outline=c, width=7)
        if kind == "tri": d.polygon([(x, y - 19), (x + 18, y + 14), (x - 18, y + 14)], fill=c)
        if kind == "sq": d.rectangle([x - 14, y - 14, x + 14, y + 14], fill=c, outline="#1d1b18", width=4)
        if kind == "can": d.rectangle([x - 8, y - 10, x + 8, y + 10], fill=c, outline="#1d1b18", width=3)
        if kind == "dot": d.ellipse([x - 15, y - 15, x + 15, y + 15], fill=c, outline="#1d1b18", width=4)
        if kind == "time": tag((x, y), "2:10", f(25, True), "#ffffff", "#1d1b18")
        d.text((x0 + 95, y), text, font=f(30), fill="#1d1b18", anchor="lm"); y0 += 56
    y0 += 40
    d.text((x0, y0), "Tempos de carro", font=f(38, True), fill="#1d1b18"); y0 += 62
    short = lambda k: names[k].replace("Hospital ", "").replace("Fazenda ", "").replace("Vila ", "").replace(" do Cruzamento", "")
    for r in roads:
        d.text((x0, y0), f"{short(r['from'])} – {short(r['to'])}", font=f(27), fill="#1d1b18")
        d.text((SIZE + LEG - 45, y0), f"{int(r['time'] // 60)}:{int(r['time'] % 60):02d}", font=f(27, True), fill="#1d1b18", anchor="ra"); y0 += 42
    d.line([x0, SIDE - 90, x0 + 300, SIDE - 90], fill="#1d1b18", width=6)
    d.text((x0, SIDE - 78), "500 m", font=f(28), fill="#1d1b18")
    page.save(out)
