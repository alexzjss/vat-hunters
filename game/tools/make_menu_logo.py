#!/usr/bin/env python3
"""Desenha o logo do outdoor do menu (arte própria, CC0): letras de placa gastas,
três rasgos de garra e o sinal dos caçadores. Uso: python3 game/tools/make_menu_logo.py"""
import math
import random
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

OUT = Path(__file__).resolve().parents[1] / "assets/ui/car/logo.png"
W, H = 1536, 672
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
random.seed(1747)


def noise(scale, low=0, high=255):
    small = Image.new("L", (W // scale + 2, H // scale + 2))
    small.putdata([random.randint(low, high) for _ in range(small.width * small.height)])
    return small.resize((W + scale * 2, H + scale * 2), Image.BICUBIC).crop((0, 0, W, H))


def mixed(base, colour, mask):
    return Image.composite(Image.new("RGB", (W, H), colour), base, mask)


board = Image.new("RGB", (W, H), (22, 52, 41))
board = mixed(board, (36, 74, 57), noise(90).point(lambda v: max(0, v - 90)))
board = mixed(board, (14, 28, 24), noise(24).point(lambda v: max(0, v - 120)))
draw = ImageDraw.Draw(board)
draw.rounded_rectangle((28, 28, W - 28, H - 28), 46, outline=(214, 207, 184), width=14)

# Letras numa camada própria, para o desgaste comer só a tinta.
paint = Image.new("L", (W, H), 0)
pen = ImageDraw.Draw(paint)


def centred(text, size, y, spacing=0):
    font = ImageFont.truetype(FONT, size)
    widths = [pen.textlength(c, font=font) for c in text]
    x = (W - sum(widths) - spacing * (len(text) - 1)) / 2
    for letter, width in zip(text, widths):
        pen.text((x, y), letter, font=font, fill=255)
        x += width + spacing


centred("VAT", 270, 58, 26)
centred("HUNTERS", 232, 330, 8)

# Sinal dos caçadores: aro, estrela de cinco pontas e um prego atravessado.
for cx in (250, W - 250):
    cy = 196
    pen.ellipse((cx - 96, cy - 96, cx + 96, cy + 96), outline=255, width=13)
    star = [(cx + 90 * math.sin(i * math.tau * 2 / 5), cy - 90 * math.cos(i * math.tau * 2 / 5)) for i in range(6)]
    pen.line(star, fill=255, width=9, joint="curve")
pen.line((150, 590, 470, 590), fill=255, width=9)
pen.line((W - 470, 590, W - 150, 590), fill=255, width=9)
centred("ROTA VF-17", 54, 572, 10)

# Tinta descascada e respingos de ferrugem.
chips = noise(7).point(lambda v: 255 if v > 188 else 0)
chips = ImageChops.multiply(chips, noise(60).point(lambda v: 255 if v > 112 else 0))
paint = ImageChops.subtract(paint, chips)
shadow = ImageChops.offset(paint, 9, 11).filter(ImageFilter.GaussianBlur(3))
board = mixed(board, (6, 12, 10), shadow)
board = mixed(board, (232, 222, 190), paint)

# Três rasgos de garra atravessando o nome.
claws = Image.new("L", (W, H), 0)
scratch = ImageDraw.Draw(claws)
for k in range(3):
    start = (900 + k * 92, 70 + k * 16)
    end = (640 + k * 96, 596 + k * 10)
    left, right = [], []
    for i in range(25):
        t = i / 24
        x = start[0] + (end[0] - start[0]) * t + math.sin(t * math.pi) * 46
        y = start[1] + (end[1] - start[1]) * t
        half = math.sin(t * math.pi) ** 0.8 * (15 + random.uniform(-4, 4))
        left.append((x - half, y))
        right.append((x + half, y))
    scratch.polygon(left + right[::-1], fill=255)
board = mixed(board, (214, 196, 160), ImageChops.offset(claws, -5, -4))
board = mixed(board, (24, 9, 6), claws)

rust = ImageChops.multiply(noise(5).point(lambda v: 255 if v > 150 else 0), noise(130).point(lambda v: max(0, v - 130) * 3))
board = mixed(board, (112, 58, 26), rust)
# Ferrugem escorrida dos parafusos.
drip = Image.new("L", (W, H), 0)
run = ImageDraw.Draw(drip)
bolts = [(70, 70), (W - 70, 70), (70, H - 70), (W - 70, H - 70), (W // 2, 62)]
for x, y in bolts:
    for i in range(160):
        run.ellipse((x - 9 + i * 0.01, y + i - 5, x + 9 - i * 0.04, y + i + 5), fill=max(0, 170 - i))
board = mixed(board, (104, 52, 22), drip.filter(ImageFilter.GaussianBlur(3)))
draw = ImageDraw.Draw(board)
for x, y in bolts:
    draw.ellipse((x - 14, y - 14, x + 14, y + 14), fill=(132, 118, 98), outline=(40, 24, 14), width=4)

OUT.parent.mkdir(parents=True, exist_ok=True)
board.save(OUT)
print("gravado", OUT)
