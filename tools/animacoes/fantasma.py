"""Animações do fantasma. Uso: python fantasma.py <pasta com os dois GLBs da UAL> <saida.glb>"""
import glob
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from retarget import *

HERE = os.path.dirname(os.path.abspath(__file__))
SOURCE, OUT = sys.argv[1], sys.argv[2]


def find(name):
    return glob.glob(os.path.join(glob.escape(SOURCE), "**", name), recursive=True)[0]


bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.scene.render.fps = FPS
one = Library(find("AnimationLibrary_Godot_Standard.glb"), UAL1)
two = Library(find("UAL2_Standard.glb"), UAL2)
ghost = Creature(os.path.join(HERE, "../../game/assets/models/characters/vengeful_ghost.glb"))
TAU = math.tau


def ease(t, a, b):
    x = min(max((t - a) / (b - a), 0.0), 1.0)
    return x * x * (3 - 2 * x)


def snap(t, a, b):
    """Rápido no começo, assenta no fim."""
    x = min(max((t - a) / (b - a), 0.0), 1.0)
    return 1 - (1 - x) ** 3


def bump(t, a, b, c, d):
    return ease(t, a, b) * (1 - ease(t, c, d))


def near(pose, x, y, z):
    """Ponto relativo ao peito, no espaço da criatura."""
    return pose.at()["Spine2"] + Vector((x, y, z))


def slouch(p, k=1.0):
    """Postura dele: ombro direito caído, cabeça pendida, peito fechado."""
    p.turn("Spine", 5 * k, 0, 2 * k)
    p.turn("Spine1", 6 * k, 0, 3 * k)
    p.turn("Spine2", 5 * k, -3 * k, 2 * k)
    p.turn("RightShoulder", 0, 0, 7 * k)
    p.turn("Neck", 4 * k, 0, -4 * k)
    p.turn("Head", -8 * k, 2 * k, -9 * k)


def hang(p, w=1.0, sway=0.0, stiff=0.0):
    """Braços compridos e mortos ao lado do corpo."""
    at = p.at()
    for side, s in (("Left", 1), ("Right", -1)):
        low = -0.012 if side == "Right" else 0.0
        goal = at[side + "Arm"] + Vector((0.055 + sway * s + stiff, 0.045 * s, -0.232 + low))
        p.hand(side, goal, Vector((-1, 0.35 * s, 0)), Vector((0.12, -0.05 * s, -1)), Vector((-0.35, -s, 0)), w)
        p.curl(side, 0.28 if side == "Left" else 0.42, 2.0)


# --- lote 1 -----------------------------------------------------------------

def idle_guard(t):
    """Em guarda: respira fundo demais, para, e a cabeça corrige num estalo."""
    n = 6.0
    p = one.base_pose("Idle_Loop", t)
    feet = p.feet()
    breath = math.sin(TAU * t / 3.0)
    tick = bump(t, 3.55, 3.62, 5.2, 5.95)
    p.hips += Vector((-0.004, 0.012 * math.sin(TAU * t / n), -0.018 + 0.002 * breath))
    slouch(p)
    p.turn("Spine2", 2.2 * breath)
    p.turn("LeftShoulder", 0, 0, -3 * breath)
    p.turn("RightShoulder", 0, 0, 3 * breath)
    p.turn("Neck", 0, 7 * tick, 0)
    p.turn("Head", 0, 13 * tick, -13 * tick)
    hang(p, sway=0.004 * math.sin(TAU * t / n))
    p.plant(feet)
    return p


WALK = one.frames("Walk_Loop")
WALK_LENGTH = (len(WALK) - 1) / FPS


def grounded(make, seconds):
    """Prende o pé de apoio: o corpo avança aos trancos enquanto a cena anda por igual.
    Devolve o clipe corrigido e quantos corpos ele anda por segundo."""
    n = round(seconds * FPS)
    steps = [make(i / FPS).at() for i in range(n + 1)]
    gone = [0.0]
    for one_at, two_at in zip(steps, steps[1:]):
        low = min(("Left", "Right"), key=lambda s: one_at[s + "ToeBase"].z + two_at[s + "ToeBase"].z)
        gone.append(gone[-1] + max(one_at[low + "Foot"].x - two_at[low + "Foot"].x, 0.0))
    pace = gone[-1] / n
    surge = [g - pace * i for i, g in enumerate(gone)]
    middle = sum(surge) / len(surge)

    def fixed(t):
        i = round(t * FPS) % n
        p = make(t)
        p.hips.x += sum(surge[(i + k) % n] for k in (-1, 0, 1)) / 3 - middle
        return p

    return fixed, pace * FPS


def walk(t):
    """Anda pesado e puxa a perna direita: o passo dela dura mais e quase para."""
    n = 1.9
    x = t / n
    # O ciclo corre depressa num pé e demora no outro.
    warped = x + 0.085 * math.sin(TAU * x) + 0.02 * math.sin(2 * TAU * x)
    p = one.base_pose("Walk_Loop", (warped % 1.0) * WALK_LENGTH)
    feet = p.feet()
    s, c = math.sin(TAU * x), math.cos(TAU * x)
    at, foot, toe = feet["Right"]
    # O pé direito sai pouco do chão.
    floor = ghost.head["RightFoot"].z
    feet["Right"] = (Vector((at.x, at.y - 0.006, floor + (at.z - floor) * 0.45)), foot, toe)
    p.hips += Vector((0, 0.010 * s, -0.026 - 0.006 * c))
    slouch(p, 1.15)
    p.turn("Spine", 5, 0, 5 * s)
    p.turn("Spine2", 0, 6 * c, 3 * s)
    p.turn("Neck", 0, -4 * c, -3 * s)
    p.turn("Head", -4, 0, 3 * math.sin(TAU * x - 0.9))
    hang(p, sway=0.016 * math.sin(TAU * x - 0.5))
    p.plant(feet)
    return p


def run(t):
    """Corre com o tronco parado e os braços mortos: só as pernas têm pressa."""
    n = 0.72
    x = t / n
    p = one.base_pose("Sprint_Loop", (x % 1.0) * (len(one.frames("Sprint_Loop")) - 1) / FPS)
    feet = p.feet()
    s = math.sin(TAU * x)
    p.hips += Vector((0, 0, -0.012))
    slouch(p, 1.1)
    p.turn("Spine", 4)
    p.turn("Neck", -10)
    p.turn("Head", -14, 0, 5 * s)
    hang(p, sway=0.010 * s, stiff=-0.075)
    p.plant(feet)
    return p


def peek_corner(t):
    """Atrás da quina, à direita dele: a mão primeiro, depois a cabeça, de lado demais."""
    p = one.base_pose("Idle_Loop", t % 2.4)
    feet = p.feet()
    fingers = ease(t, 0.15, 0.9)
    out = ease(t, 0.9, 2.1) * (1 - snap(t, 5.0, 5.3))
    hold = bump(t, 2.9, 2.98, 4.9, 5.1)
    away = snap(t, 5.0, 5.35)
    grip = fingers * (1 - ease(t, 5.05, 5.5))
    p.hips += Vector((0.0, -0.085 * out + 0.03 * away, -0.028 - 0.012 * out))
    slouch(p)
    p.turn("Spine", 3 * out, 0, 13 * out)
    p.turn("Spine1", 2 * out, 0, 11 * out)
    p.turn("Spine2", 0, 6 * out, 8 * out)
    p.turn("Neck", 0, 4 * out, 12 * out - 6 * hold)
    p.turn("Head", -30 * out, -26 * out, 12 * out + 20 * hold)
    hang(p, 1.0)
    at = p.at()
    edge = Vector((0.150, -0.180, 0.80))
    p.hand("Right", at["RightHand"].lerp(edge, grip), Vector((-0.4, -1, -0.5)),
           Vector((0.1, 0.55, 1)), Vector((1, 0.1, 0)), grip)
    p.curl("Right", 0.10 + 0.15 * grip * ease(t, 0.7, 1.1), 3 * grip)
    p.plant(feet)
    return p


def stare_back(t):
    """De costas para quem olha: o corpo fica e só a cabeça vem, longe demais."""
    p = one.base_pose("Idle_Loop", 0.4 + 0.06 * math.sin(t))
    feet = p.feet()
    first = snap(t, 1.0, 1.25)
    second = ease(t, 2.0, 3.0)
    over = snap(t, 3.7, 3.82)
    follow = ease(t, 4.3, 5.4)
    p.hips += Vector((0, 0, -0.018))
    slouch(p, 1 - 0.6 * second)
    look = 26 * first + 68 * second + 46 * over
    p.turn("Spine1", 0, 12 * second + 6 * follow, 0)
    p.turn("Spine2", 0, 17 * second + 13 * follow, 0)
    p.turn("Neck", -14 * second, look * 0.48, 0)
    p.turn("Head", 0, look * 0.52)
    p.turn("Head", 10 * second + 34 * over, 0, 6 * second + 14 * over)
    p.turn("LeftShoulder", 0, 0, -7 * follow)
    hang(p)
    p.curl("Left", 0.5 * follow)
    p.curl("Right", 0.4 * follow)
    p.plant(feet)
    return p


def bluff(t):
    """Blefe: arranca com tudo, trava no último metro e fica olhando. Anda 2,6 m (na cena)."""
    run = t * 1.15
    cycle = (len(one.frames("Sprint_Loop")) - 1) / FPS
    p = one.base_pose("Idle_Loop", 0.3)
    go = ease(t, 0.30, 0.55) * (1 - ease(t, 1.30, 1.52))
    dash = one.base_pose("Sprint_Loop", (max(run - 0.2, 0) % cycle))
    p = p.blend(dash, go)
    feet = p.feet()
    coil = bump(t, 0.0, 0.26, 0.30, 0.5)
    stop = snap(t, 1.36, 1.52)
    settle = ease(t, 1.7, 2.6)
    shake = math.sin(t * 60) * bump(t, 1.42, 1.48, 1.55, 1.9)
    p.hips += Vector((-0.02 * coil + 0.035 * stop * (1 - settle), 0, -0.05 * coil - 0.055 * stop + 0.035 * settle))
    brace = ease(t, 1.30, 1.52) * (1 - 0.5 * settle)
    for side, fwd in (("Left", 0.10), ("Right", -0.07)):
        at, foot, toe = feet[side]
        feet[side] = (at + Vector((fwd * brace, 0, 0)), foot, toe)
    slouch(p, 1 - 0.5 * go)
    p.turn("Spine", 16 * coil + 14 * stop - 8 * settle)
    p.turn("Spine1", 8 * coil + 10 * stop - 6 * settle + shake)
    p.turn("Neck", -10 * stop + 4 * settle)
    p.turn("Head", -16 * stop + 9 * settle, 0, 16 * settle + 2 * shake)
    reach = ease(t, 0.55, 1.0) * (1 - ease(t, 1.75, 2.7))
    hang(p, 1 - reach * 0.999)
    for side, s in (("Left", 1), ("Right", -1)):
        lead = 0.03 if s > 0 else 0.0
        goal = near(p, 0.235 + lead + 0.03 * stop, 0.085 * s, 0.015 - 0.02 * s)
        p.hand(side, goal, Vector((-0.3, s, -0.7)), Vector((1, 0, 0.35)), Vector((0.35, -0.3 * s, -1)), reach)
        p.curl(side, 0.32 * reach - 0.05, 9 * reach)
    p.plant(feet)
    return p


def strike_arm(t):
    """Golpe de braço: recolhe devagar (é o aviso), solta de uma vez e demora a voltar."""
    p = one.base_pose("Idle_Loop", 0.3)
    feet = p.feet()
    wind = ease(t, 0.0, 0.62)
    hold = bump(t, 0.60, 0.70, 0.95, 1.0)
    hit = snap(t, 1.0, 1.16)
    back = ease(t, 1.55, 2.4)
    w = wind * (1 - hit)
    h = hit * (1 - back)
    quiver = math.sin(t * 55) * hold
    for side, fwd in (("Left", 0.075), ("Right", -0.06)):
        at, foot, toe = feet[side]
        feet[side] = (at + Vector((fwd * max(wind * (1 - back), 0), 0, 0)), foot, toe)
    p.hips += Vector((-0.03 * w + 0.055 * h, 0, -0.03 * w - 0.05 * h - 0.012))
    slouch(p, 1 - 0.5 * h)
    p.turn("Hips", 0, -14 * w + 14 * h)
    p.turn("Spine", 8 * h - 5 * w, -10 * w + 12 * h, 4 * w)
    p.turn("Spine1", 10 * h - 4 * w, -12 * w + 14 * h)
    p.turn("Spine2", 5 * h, -12 * w + 16 * h + 0.8 * quiver)
    p.turn("Neck", 0, 16 * w - 18 * h)
    p.turn("Head", -6 * h, 20 * w - 20 * h, -12 * w + 1.5 * quiver)
    hang(p, 1.0)
    at = p.at()
    high = near(p, -0.03, -0.20, 0.17) + Vector((0, 0, 0.004 * quiver))
    low = near(p, 0.23, 0.10, -0.10)
    goal = high.lerp(low, hit)
    # Passa por fora e à frente em vez de atravessar o peito.
    goal += Vector((0.16, -0.08, 0.05)) * math.sin(math.pi * hit)
    use = max(w, h)
    p.hand("Right", goal, Vector((-0.6, -1, -0.2)), Vector((0.45 * w + 0.75 * h, 0.7 * h, 0.9 * w - 0.55 * h)),
           Vector((0.9 * w + 0.2 * h, 0.8 * h, -0.4 * h - 0.2 * w)), use)
    p.curl("Right", 0.22 * w + 0.18 * h, 10 * use)
    p.hand("Left", near(p, 0.10, 0.17, -0.12), Vector((-1, 0.6, -0.3)), Vector((0.8, 0, -0.5)),
           Vector((0, -1, -0.4)), 0.8 * use)
    p.plant(feet)
    return p


# --- lote 2: parado, flutuar, virar, espreita --------------------------------

def shift(feet, left=0.0, right=0.0):
    """Afasta os pés à frente (+) ou atrás (-)."""
    for side, fwd in (("Left", left), ("Right", right)):
        at, foot, toe = feet[side]
        feet[side] = (at + Vector((fwd, 0, 0)), foot, toe)
    return feet


def both(p, x, y, z, w, along, palm, curl=0.2, spread=4.0, pole=(-0.4, 1, -0.5)):
    """As duas mãos, espelhadas, em relação ao peito."""
    for side, s in (("Left", 1), ("Right", -1)):
        p.hand(side, near(p, x, y * s, z), Vector((pole[0], pole[1] * s, pole[2])),
               Vector((along[0], along[1] * s, along[2])), Vector((palm[0], palm[1] * s, palm[2])), w)
        if w > 0:
            p.curl(side, curl * w, spread * w)


def idle_slump(t):
    """Curvado: quase dobrado, a cabeça balança como se pesasse demais."""
    n = 5.0
    p = one.base_pose("Idle_Loop", 0.3)
    feet = p.feet()
    s, c = math.sin(TAU * t / n), math.cos(TAU * t / n)
    p.hips += Vector((-0.02, 0.010 * s, -0.035))
    slouch(p, 1.2)
    p.turn("Spine", 13 + 1.5 * c, 0, 2 * s)
    p.turn("Spine1", 12 + 2.0 * c)
    p.turn("Neck", 14, 0, 4 * math.sin(TAU * t / n - 0.7))
    p.turn("Head", 16, 0, 9 * math.sin(TAU * t / n - 1.1))
    hang(p, sway=0.012 * math.sin(TAU * t / n - 0.9), stiff=0.02)
    p.plant(feet)
    return p


def idle_still(t):
    """Imóvel demais: ereto, sem respirar. Um dedo mexe, uma vez."""
    p = one.base_pose("Idle_Loop", 0.3)
    feet = p.feet()
    p.hips += Vector((0, 0, -0.006))
    slouch(p, 0.35)
    p.turn("Spine2", -4)
    p.turn("Head", -4, 0, -5)
    hang(p)
    p.curl("Right", 0.35 * bump(t, 2.6, 2.68, 2.8, 3.1))
    p.plant(feet)
    return p


def floating(t):
    """Furioso: os pés largam o chão, o corpo pende para a frente, pontas dos pés caídas."""
    n = 4.0
    p = one.base_pose("Idle_Loop", 0.3)
    s, c = math.sin(TAU * t / n), math.cos(TAU * t / n)
    p.hips += Vector((0, 0.012 * s, 0.085 + 0.018 * math.sin(2 * TAU * t / n)))
    p.turn("Hips", 10, 0, 2 * s)
    slouch(p, 0.7)
    p.turn("Neck", -10)
    p.turn("Head", -12, 0, 4 * s)
    for side, k in (("Left", 1), ("Right", -1)):
        drift = math.sin(TAU * t / n + k * 0.9)
        p.turn(side + "UpLeg", 8 + 4 * drift + 5 * k, 0, 0)
        p.turn(side + "Leg", 16 + 6 * drift, 0, 0)
        p.turn(side + "Foot", 42 + 5 * drift, 0, 0)
    both(p, 0.03, 0.235, -0.16 + 0.012 * c, 1.0, (0.25, 0.25, -0.9), (0.95, 0, 0.2), 0.25, 9, (-1, 0.6, 0))
    return p


def turn_place(t):
    """Vira 90 graus para a esquerda: a cabeça primeiro, o corpo depois, os pés por último."""
    p = one.base_pose("Idle_Loop", 0.3)
    feet = p.feet()
    head = snap(t, 0.0, 0.35)
    chest = ease(t, 0.25, 0.85)
    hips = ease(t, 0.5, 1.15)
    p.hips += Vector((0, 0, -0.018 - 0.02 * bump(t, 0.4, 0.6, 0.9, 1.2)))
    slouch(p)
    full = 90 * hips
    p.turn("Hips", 0, full)
    p.turn("Spine1", 0, (90 * chest - full) * 0.6)
    p.turn("Spine2", 0, (90 * chest - full) * 0.4)
    p.turn("Neck", 0, 90 * (head - chest) * 0.5)
    p.turn("Head", 0, 90 * (head - chest) * 0.5)
    middle = ghost.head["Hips"].copy()
    for side, a, b in (("Left", 0.45, 0.80), ("Right", 0.75, 1.15)):
        q = Quaternion(UP, math.radians(90 * ease(t, a, b)))
        at, foot, toe = feet[side]
        lift = 0.035 * math.sin(math.pi * min(max((t - a) / (b - a), 0), 1))
        spot = q @ Vector((at.x - middle.x, at.y - middle.y, 0))
        feet[side] = (Vector((middle.x + spot.x, middle.y + spot.y, at.z + lift)), q @ foot, q @ toe)
    q = Quaternion(UP, math.radians(full))
    at = p.at()
    for side, s in (("Left", 1), ("Right", -1)):
        goal = at[side + "Arm"] + q @ Vector((0.055, 0.045 * s, -0.235))
        p.hand(side, goal, q @ Vector((-1, 0.35 * s, 0)), q @ Vector((0.12, -0.05 * s, -1)), q @ Vector((-0.35, -s, 0)))
        p.curl(side, 0.3, 2)
    p.plant(feet, q @ FORWARD)
    return p


def peek_gap(t):
    """Fresta: o rosto encosta e sobe devagar, de lado, com as duas mãos na madeira."""
    p = one.base_pose("Idle_Loop", 0.3)
    feet = shift(p.feet(), 0.02, -0.06)
    lean = ease(t, 0.0, 0.9) * (1 - ease(t, 4.9, 5.6))
    rise = ease(t, 1.4, 3.6)
    p.hips += Vector((0.02 * lean, 0, -0.11 * lean + 0.085 * rise * lean - 0.01))
    slouch(p)
    p.turn("Spine", 12 * lean)
    p.turn("Spine1", 6 * lean, 0, 4 * lean)
    p.turn("Neck", -8 * lean, 0, 10 * lean)
    p.turn("Head", -14 * lean, 0, 34 * lean - 58 * ease(t, 2.6, 2.8) * lean)
    hang(p, 1 - 0.999 * lean)
    both(p, 0.17, 0.10, 0.10, lean, (0.15, -0.1, 1), (1, 0, 0), 0.12, 7, (-0.5, 1, -0.7))
    p.plant(feet)
    return p


def creep(t):
    """Segue devagar: passo comprido, tronco baixo, a cabeça não oscila."""
    n = 2.6
    x = t / n
    p = one.base_pose("Crouch_Fwd_Loop", (x % 1.0) * (len(one.frames("Crouch_Fwd_Loop")) - 1) / FPS)
    feet = p.feet()
    s, c = math.sin(TAU * x), math.cos(TAU * x)
    p.hips += Vector((0, 0, 0.05))
    slouch(p, 0.8)
    p.turn("Neck", -10)
    p.turn("Head", -16, 0, 10)
    for side, k in (("Left", 1), ("Right", -1)):
        p.hand(side, near(p, 0.13 + 0.02 * s * k, 0.12 * k, -0.10 + 0.012 * c), Vector((-0.6, k, -0.4)),
               Vector((0.7, -0.1 * k, -0.4)), Vector((0.2, -0.5 * k, -1)))
        p.curl(side, 0.45, 5)
    p.plant(feet)
    return p


# --- lote 3: mexer no cenário ------------------------------------------------

def door_open(t):
    """Abre a porta com as costas da mão, sem olhar para ela."""
    p = one.base_pose("Idle_Loop", 0.3)
    step = ease(t, 0.9, 1.5)
    feet = shift(p.feet(), 0.05 * step, 0.0)
    reach = ease(t, 0.1, 0.7) * (1 - ease(t, 1.7, 2.3))
    push = ease(t, 0.8, 1.6)
    p.hips += Vector((0.02 * step, 0, -0.02))
    slouch(p)
    p.turn("Spine1", 4 * reach, 9 * push * reach)
    p.turn("Head", 0, -8 * reach, -10 * reach)
    hang(p)
    p.hand("Right", near(p, 0.15 + 0.09 * push, -0.10 - 0.07 * push, -0.05), Vector((-0.5, -1, -0.5)),
           Vector((0.5, 0.2, 0.8)), Vector((-1, 0, 0.3)), reach)
    p.curl("Right", 0.35 * reach, 3)
    p.plant(feet)
    return p


def door_hold(t):
    """Segura a porta fechada: ombro, testa e as duas mãos. Ela quer abrir; ele não deixa."""
    n = 3.0
    p = one.base_pose("Push_Loop", 0.0)
    feet = shift(p.feet(), 0.02, -0.05)
    shove = max(0.0, math.sin(TAU * t / n * 2)) ** 6
    s = math.sin(TAU * t / n)
    p.hips += Vector((-0.012 * shove, 0, -0.01 + 0.004 * s))
    p.turn("Spine2", 4 - 5 * shove)
    p.turn("Neck", 16, 0, 0)
    p.turn("Head", 14 - 6 * shove, 0, 8 + 3 * s)
    both(p, 0.185 - 0.012 * shove, 0.115, 0.045, 1.0, (0.1, -0.12, 1), (1, 0, 0), 0.10, 8, (-0.4, 1, -0.7))
    p.plant(feet)
    return p


def push(t):
    """Arrasta um móvel: empurra em trancos, com o corpo inteiro."""
    n = 2.2
    x = t / n
    length = (len(one.frames("Push_Loop")) - 1) / FPS
    p = one.base_pose("Push_Loop", ((x + 0.07 * math.sin(TAU * 2 * x)) % 1.0) * length)
    feet = p.feet()
    heave = max(0.0, math.sin(TAU * 2 * x)) ** 2
    p.hips += Vector((0.012 * heave, 0, -0.02))
    slouch(p, 0.5)
    p.turn("Spine1", 5 * heave)
    p.turn("Neck", -6)
    p.turn("Head", -10, 0, 12)
    both(p, 0.245 + 0.01 * heave, 0.105, -0.05, 1.0, (0.25, -0.1, 1), (1, 0, -0.15), 0.15, 5, (-0.3, 1, -0.5))
    p.plant(feet)
    return p


def snuff(t):
    """Apaga a luz: a mão sobe até a lâmpada e fecha devagar em volta dela."""
    p = one.base_pose("Idle_Loop", 0.3)
    feet = p.feet()
    up = ease(t, 0.0, 1.1) * (1 - ease(t, 2.2, 3.0))
    close = snap(t, 1.45, 1.65)
    p.hips += Vector((0, 0, -0.012 + 0.012 * up))
    slouch(p, 1 - 0.5 * up)
    p.turn("Spine1", -4 * up, 4 * up)
    p.turn("Neck", -14 * up)
    p.turn("Head", -22 * up + 16 * close * up, 0, -8 * up)
    hang(p)
    p.hand("Right", near(p, 0.11, -0.06, 0.275), Vector((-0.2, -1, -0.3)), Vector((0.25, 0, 1)), Vector((0.8, 0.2, -0.3)), up)
    p.curl("Right", (0.12 + 0.75 * close) * up, 10 * (1 - close) * up)
    p.plant(feet)
    return p


def take(t):
    """Pega o que é dele: dobra-se, recolhe com as duas mãos e guarda no peito."""
    p = one.base_pose("Idle_Loop", 0.3)
    feet = shift(p.feet(), 0.05, -0.05)
    down = ease(t, 0.0, 0.9) * (1 - ease(t, 1.4, 2.3))
    keep = ease(t, 1.5, 2.4)
    p.hips += Vector((-0.05 * down, 0, -0.17 * down - 0.02))
    slouch(p)
    p.turn("Spine", 26 * down)
    p.turn("Spine1", 18 * down + 5 * keep)
    p.turn("Neck", 8 * down + 10 * keep)
    p.turn("Head", 6 * down + 18 * keep, 0, 8 * keep)
    w = max(down, keep)
    hang(p, 1 - 0.999 * w)
    low, held = near(p, 0.21, 0, -0.13), near(p, 0.115, 0, -0.045)
    spot = low.lerp(held, keep)
    for side, k in (("Left", 1), ("Right", -1)):
        p.hand(side, spot + Vector((0, 0.045 * k, -0.02 * keep * k)), Vector((-0.4, k, -0.6)),
               Vector((0.7 * (1 - keep) + 0.2, -0.75 * k * keep, -0.6 * (1 - keep))), Vector((-keep, -k * (1 - keep), 0.35)), w)
        p.curl(side, 0.55 * ease(t, 0.9, 1.25) * w, 2)
    p.plant(feet)
    return p


# --- lote 4: golpes e reações ------------------------------------------------

def strike_lunge(t):
    """Bote: encolhe (aviso), salta com os dois braços abertos e fecha."""
    p = one.base_pose("Idle_Loop", 0.3)
    coil = ease(t, 0.0, 0.8) * (1 - snap(t, 1.0, 1.12))
    leap = snap(t, 1.0, 1.2) * (1 - ease(t, 1.6, 2.4))
    close = snap(t, 1.14, 1.32)
    quiver = math.sin(t * 50) * bump(t, 0.6, 0.75, 0.95, 1.0)
    feet = shift(p.feet(), 0.13 * leap - 0.02 * coil, -0.11 * leap - 0.05 * coil)
    p.hips += Vector((-0.05 * coil + 0.09 * leap, 0, -0.13 * coil - 0.07 * leap - 0.01))
    slouch(p, 1 - 0.6 * leap)
    p.turn("Spine", 20 * coil + 22 * leap)
    p.turn("Spine1", 12 * coil + 8 * leap + quiver)
    p.turn("Neck", -14 * coil - 16 * leap)
    p.turn("Head", -14 * coil - 16 * leap, 0, -8 * coil + 2 * quiver)
    w = max(coil, leap)
    hang(p, 1 - 0.999 * w)
    for side, k in (("Left", 1), ("Right", -1)):
        back = near(p, -0.06, 0.21 * k, -0.04)
        wide = near(p, 0.17, 0.22 * k, 0.05)
        shut = near(p, 0.24, 0.05 * k, 0.03)
        goal = back.lerp(wide.lerp(shut, close), leap if leap > 0 else 0)
        p.hand(side, goal, Vector((-0.6, k, 0.1)), Vector((0.9, -0.5 * k * close, 0.15)), Vector((0.15, -k, -0.25)), w)
        p.curl(side, 0.15 + 0.4 * close * leap, 10 * w)
    p.plant(feet)
    return p


def strike_over(t):
    """De cima para baixo, com as duas mãos juntas. O mais lento e o mais forte."""
    p = one.base_pose("Idle_Loop", 0.3)
    lift = ease(t, 0.0, 0.85)
    hit = snap(t, 1.0, 1.15)
    back = ease(t, 1.7, 2.6)
    w, h = lift * (1 - hit), hit * (1 - back)
    quiver = math.sin(t * 45) * bump(t, 0.75, 0.85, 0.95, 1.0)
    feet = shift(p.feet(), 0.07 * max(w, h), -0.05 * max(w, h))
    p.hips += Vector((-0.02 * w + 0.05 * h, 0, 0.012 * w - 0.09 * h - 0.012))
    slouch(p, 1 - w)
    p.turn("Spine", -8 * w + 26 * h)
    p.turn("Spine1", -9 * w + 20 * h)
    p.turn("Spine2", -5 * w + 8 * h + quiver)
    p.turn("Neck", 8 * w - 14 * h)
    p.turn("Head", 10 * w - 18 * h, 0, 6 * w)
    use = max(w, h)
    hang(p, 1 - 0.999 * use)
    arc = near(p, -0.02, 0, 0.285).lerp(near(p, 0.24, 0, -0.10), hit) + Vector((0.13, 0, 0.09)) * math.sin(math.pi * hit)
    for side, k in (("Left", 1), ("Right", -1)):
        p.hand(side, arc + Vector((0, 0.022 * k, 0.004 * quiver)), Vector((-0.2, k, 0.1)),
               Vector((-0.3 * w + 0.7 * h, -0.2 * k, 0.9 * w - 0.7 * h)), Vector((0.3, -k, 0)), use)
        p.curl(side, 0.7 * use)
    p.plant(feet)
    return p


def react_salt(t):
    """Sal: arde. Cobre o rosto, torce para longe e as mãos tremem."""
    p = one.base_pose("Idle_Loop", 0.3)
    hit = snap(t, 0.0, 0.14)
    fade = ease(t, 1.3, 2.2)
    w = hit * (1 - fade)
    shake = math.sin(t * 58) * w
    feet = shift(p.feet(), 0.0, -0.09 * hit)
    p.hips += Vector((-0.055 * w, 0.015 * w, -0.05 * w - 0.015))
    slouch(p)
    p.turn("Spine", 10 * w, -14 * w)
    p.turn("Spine1", 8 * w, -16 * w, -4 * w)
    p.turn("Spine2", 4 * w + 0.8 * shake, -12 * w)
    p.turn("Neck", 8 * w, -18 * w)
    p.turn("Head", 10 * w, -26 * w, -14 * w + 2 * shake)
    hang(p, 1 - 0.999 * w)
    at = p.at()
    face = at["Head"] + (p.world["Head"] @ ghost.rest["Head"].inverted()) @ Vector((0.085, 0, 0.045))
    for side, k in (("Left", 1), ("Right", -1)):
        p.hand(side, face + Vector((0.012, 0.035 * k, -0.02 + 0.003 * shake)), Vector((0.1, k, -0.6)),
               Vector((-0.1, -0.25 * k, 1)), Vector((-1, 0, 0.1)), w)
        p.curl(side, 0.35 * w, 8 * w)
    p.plant(feet)
    return p


def react_iron(t):
    """Ferro: pancada seca no ombro. Gira, dobra e o braço fica pendurado."""
    p = one.base_pose("Idle_Loop", 0.3)
    hit = snap(t, 0.0, 0.10)
    fade = ease(t, 1.0, 2.0)
    w = hit * (1 - fade)
    feet = shift(p.feet(), -0.10 * hit * (1 - 0.6 * fade), 0.02)
    p.hips += Vector((-0.05 * w, -0.025 * w, -0.085 * w - 0.012))
    slouch(p)
    p.turn("Hips", 0, 16 * w)
    p.turn("Spine", 8 * w, 16 * w, 12 * w)
    p.turn("Spine1", 9 * w, 18 * w, 10 * w)
    p.turn("LeftShoulder", 0, 0, 12 * w)
    p.turn("Neck", 0, 0, 16 * w)
    p.turn("Head", 0, -10 * w, 24 * w)
    hang(p, 1.0)
    p.hand("Right", p.at()["LeftArm"] + Vector((0.055, -0.035, 0.005)), Vector((0.4, -0.6, -1)), Vector((-0.2, 0.9, 0.4)), Vector((-1, 0.1, -0.2)), w)
    p.curl("Right", 0.6 * w)
    p.plant(feet)
    return p


def recoil(t):
    """Medo: recua de costas, braços à frente, sem tirar os olhos do que o feriu."""
    n = 1.5
    x = t / n
    length = (len(one.frames("Walk_Loop")) - 1) / FPS
    p = one.base_pose("Walk_Loop", (1.0 - x % 1.0) % 1.0 * length)
    feet = p.feet()
    s = math.sin(TAU * x)
    p.hips += Vector((-0.02, 0, -0.055))
    slouch(p, 1.2)
    p.turn("Spine", 10, 0, 3 * s)
    p.turn("Neck", -10)
    p.turn("Head", -12, 5 * s, -6)
    for side, k in (("Left", 1), ("Right", -1)):
        p.hand(side, near(p, 0.225 + 0.015 * k * s, 0.10 * k, -0.01 + 0.02 * k), Vector((-0.5, k, -0.7)),
               Vector((0.2, 0.1 * k, 1)), Vector((1, -0.15 * k, 0)))
        p.curl(side, 0.22 + 0.06 * math.sin(3 * TAU * x + k), 10)
    p.plant(feet)
    return p


# --- lote 5: grito, agarrão e banimento --------------------------------------

def scream(t):
    """Grita com o corpo: puxa o ar encolhido e abre tudo de uma vez."""
    p = one.base_pose("Idle_Loop", 0.3)
    draw = ease(t, 0.0, 0.8) * (1 - snap(t, 0.9, 1.05))
    burst = snap(t, 0.9, 1.05) * (1 - ease(t, 2.4, 3.2))
    shake = math.sin(t * 62) * burst
    feet = shift(p.feet(), 0.05 * burst, -0.05 * burst)
    p.hips += Vector((-0.02 * draw + 0.02 * burst, 0, -0.06 * draw - 0.035 * burst - 0.01))
    slouch(p, 1 - burst)
    p.turn("Spine", 14 * draw + 8 * burst)
    p.turn("Spine1", 14 * draw - 10 * burst)
    p.turn("Spine2", 8 * draw - 12 * burst + 0.8 * shake)
    p.turn("Neck", 14 * draw - 14 * burst)
    p.turn("Head", 18 * draw - 20 * burst, 0, 1.6 * shake)
    w = max(draw, burst)
    hang(p, 1 - 0.999 * w)
    for side, k in (("Left", 1), ("Right", -1)):
        goal = near(p, 0.09, 0.07 * k, -0.03).lerp(near(p, 0.02, 0.255 * k, -0.12), burst)
        p.hand(side, goal, Vector((-1, k, 0)), Vector((0.3, 0.5 * k * burst - 0.3 * k * draw, -0.7 * burst + 0.6 * draw)),
               Vector((0.8, -0.4 * k, 0.2)), w)
        p.curl(side, 0.7 * draw + 0.12 * burst, 13 * burst)
    p.plant(feet)
    return p


def grab(t):
    """Agarra o jogador: as mãos fecham, puxam, e o rosto vem. A vítima fica a 0,75 m."""
    p = one.base_pose("Idle_Loop", 0.3)
    reach = snap(t, 0.0, 0.18)
    pull = ease(t, 0.30, 0.75)
    close = ease(t, 0.9, 2.0)
    tilt = snap(t, 1.5, 1.62)
    shake = math.sin(t * 40) * bump(t, 0.2, 0.3, 0.6, 0.9)
    feet = shift(p.feet(), 0.09 * reach, -0.09 * reach)
    p.hips += Vector((0.055 * reach + 0.02 * close, 0, -0.03 * reach - 0.01))
    slouch(p, 1 - 0.7 * reach)
    p.turn("Spine", 10 * reach + 6 * close)
    p.turn("Spine1", 6 * reach + 8 * close + shake)
    p.turn("Neck", -10 * reach - 6 * close)
    p.turn("Head", -18 * reach - 12 * close, 0, 8 * close + 20 * tilt)
    for side, k in (("Left", 1), ("Right", -1)):
        far = near(p, 0.265, 0.085 * k, 0.035)
        held = near(p, 0.215, 0.075 * k, 0.03 + 0.004 * shake)
        goal = far.lerp(held, pull)
        p.hand(side, goal, Vector((-0.2, k, -0.6)), Vector((0.9, -0.15 * k, 0.35)), Vector((0.15, -k, -0.2)), reach)
        p.curl(side, 0.08 * reach + 0.5 * snap(t, 0.14, 0.26), 5)
    p.plant(feet)
    return p


def banish_held(t):
    """Contido: algo o prende pelo peito. Os braços são puxados para trás."""
    n = 2.0
    p = one.base_pose("Idle_Loop", 0.3)
    feet = shift(p.feet(), 0.04, -0.04)
    s = math.sin(TAU * t / n)
    j = math.sin(TAU * 7 * t / n)
    p.hips += Vector((0.02 + 0.006 * s, 0, -0.05))
    p.turn("Spine", -4 + 2 * s)
    p.turn("Spine1", -10 + 2 * s)
    p.turn("Spine2", -10 + 0.7 * j)
    p.turn("Neck", -6, 5 * s)
    p.turn("Head", -12, 9 * s, 5 * j * 0.4)
    both(p, -0.10, 0.20 + 0.006 * s, -0.10, 1.0, (-0.4, 0.4, -0.7), (0.5, 0.2, -0.6), 0.55, 6, (-1, 0.8, 0.3))
    p.plant(feet)
    return p


def banish_resist(t):
    """Resiste: arranca um passo à frente, estende a mão, e é puxado de volta."""
    p = one.base_pose("Idle_Loop", 0.3)
    go = ease(t, 0.0, 0.7) * (1 - snap(t, 1.6, 1.85))
    fall = snap(t, 1.6, 1.85)
    tremble = math.sin(t * 48) * bump(t, 0.6, 0.8, 1.5, 1.65)
    feet = shift(p.feet(), 0.15 * go + 0.02, -0.05 * go - 0.04)
    p.hips += Vector((0.07 * go - 0.06 * fall, 0, -0.06 * go - 0.10 * fall))
    p.turn("Spine", 22 * go - 4 * fall)
    p.turn("Spine1", 10 * go - 8 * fall + 0.8 * tremble, 12 * go)
    p.turn("Neck", -14 * go + 10 * fall)
    p.turn("Head", -14 * go + 16 * fall, 0, 3 * tremble)
    p.hand("Right", near(p, 0.265, -0.05, 0.05).lerp(near(p, -0.05, -0.22, -0.13), fall), Vector((-0.3, -1, -0.4)),
           Vector((1, 0.1, 0.2)).lerp(Vector((-0.3, -0.3, -0.8)), fall), Vector((0, 0.2, -1)))
    p.curl("Right", 0.12 + 0.3 * fall, 11)
    p.hand("Left", near(p, -0.09, 0.21, -0.10), Vector((-1, 0.8, 0.2)), Vector((-0.4, 0.4, -0.7)), Vector((0.5, -0.2, -0.6)))
    p.curl("Left", 0.5)
    p.plant(feet)
    return p


def banish_dissolve(t):
    """Desiste: os joelhos cedem, ele olha as próprias mãos e baixa a cabeça."""
    p = one.base_pose("Idle_Loop", 0.3)
    down = ease(t, 0.0, 1.3)
    look = ease(t, 1.2, 2.2) * (1 - ease(t, 3.4, 4.4))
    rest = ease(t, 3.4, 4.6)
    feet = shift(p.feet(), 0.02, -0.02)
    floor = {s: feet[s][0].z for s in feet}
    p.hips += Vector((-0.10 * down, 0, -0.335 * down))
    for side in ("Left", "Right"):
        # De joelhos: canelas deitadas para trás, peito do pé no chão.
        at, foot, toe = feet[side]
        q = Quaternion(LEFT, math.radians(62 * down))
        feet[side] = (Vector((at.x - 0.235 * down, at.y, floor[side] - 0.030 * down)), q @ foot, q @ toe)
    p.turn("Spine", 6 * down + 8 * rest)
    p.turn("Spine1", 8 * down + 10 * rest)
    p.turn("Neck", 10 * look + 14 * rest)
    p.turn("Head", 14 * look + 20 * rest)
    w = max(look, 0)
    hang(p, 1 - 0.999 * w)
    both(p, 0.15, 0.06, -0.075, w, (0.7, -0.2, 0.35), (-0.4, 0, 1), 0.3, 4, (-0.4, 1, -0.6))
    p.plant(feet)
    return p


# --- pedidos da Fazenda (C1) --------------------------------------------------

def knock(t):
    """Bate na porta com a senha: três, pausa, uma. Encosta a testa e escuta."""
    p = one.base_pose("Idle_Loop", 0.3)
    feet = shift(p.feet(), 0.02, -0.03)
    near_door = ease(t, 0.0, 0.7) * (1 - ease(t, 5.2, 6.0))
    listen = ease(t, 3.6, 4.3) * (1 - ease(t, 5.0, 5.4))
    hit = sum(math.exp(-((t - at) / 0.055) ** 2) for at in KNOCKS)
    pull = sum(math.exp(-((t - at + 0.17) / 0.09) ** 2) for at in KNOCKS)
    p.hips += Vector((0.015 * near_door + 0.03 * listen, 0, -0.02))
    slouch(p)
    p.turn("Spine", 5 * near_door + 5 * listen, 0, 2 * near_door)
    p.turn("Neck", 4 * near_door + 8 * listen)
    p.turn("Head", 4 * listen, 6 * listen, -12 * near_door + 26 * listen)
    hang(p)
    fist = near(p, 0.235 + 0.028 * hit - 0.035 * pull, -0.135, 0.035 + 0.012 * pull)
    p.hand("Right", fist, Vector((-0.4, -1, -0.8)), Vector((0.55, 0.15, 0.8)), Vector((0.7, 0.3, -0.6)), near_door)
    p.curl("Right", 0.85 * near_door)
    p.hand("Left", near(p, 0.215, 0.13, 0.06), Vector((-0.4, 1, -0.7)), Vector((0.1, -0.1, 1)), Vector((1, 0, 0)), listen)
    p.curl("Left", 0.1 * listen, 7 * listen)
    p.plant(feet)
    return p


def sit_fire(t):
    """Senta no chão diante do fogo, estende as mãos e, pela primeira vez, descansa."""
    p = one.base_pose("Idle_Loop", 0.3)
    down = ease(t, 0.0, 2.0)
    warm = ease(t, 1.9, 3.2) * (1 - 0.55 * ease(t, 6.2, 8.0))
    peace = ease(t, 5.8, 8.0)
    breath = math.sin(TAU * t / 3.6)
    base = p.feet()
    p.hips += Vector((-0.09 * down, 0, -0.455 * down))
    p.turn("Hips", -10 * down)
    p.turn("Spine", 14 * down)
    p.turn("Spine1", 14 * down + 1.4 * breath * down)
    p.turn("Spine2", 6 * down + 5 * peace)
    p.turn("Neck", -4 * down + 8 * peace)
    p.turn("Head", -10 * down + 22 * peace, 0, -7 * peace)
    feet = {}
    for side, k in (("Left", 1), ("Right", -1)):
        # Joelhos dobrados e abertos, solas no chão.
        at, foot, toe = base[side]
        goal = Vector((ghost.head["Hips"].x + 0.215 + 0.02 * k, 0.085 * k, at.z))
        feet[side] = (at.lerp(goal, down), foot, toe)
    p.plant(feet, Vector((0.6, 0, 1)))
    hang(p, 1 - ease(t, 0.6, 1.8))
    for side, k in (("Left", 1), ("Right", -1)):
        rest = Vector((ghost.head["Hips"].x + 0.13, 0.115 * k, 0.225))
        fire = near(p, 0.225, 0.075 * k, -0.075 + 0.006 * breath)
        w = ease(t, 0.8, 2.0)
        p.hand(side, rest.lerp(fire, warm), Vector((-0.5, k, -0.6)), Vector((0.95, 0, 0.25 * warm - 0.2)), Vector((0.35 * warm, 0, -1)), w)
        p.curl(side, (0.35 - 0.2 * warm) * w, 5 * warm)
    return p


KNOCKS = (1.0, 1.42, 1.84, 2.95)

for lib in (one, two):
    lib.base_pose = lambda clip, t, lib=lib: ghost.base(lib, clip, t)
STEADY_WALK, WALK_PACE = grounded(walk, 1.9)
STEADY_CREEP, CREEP_PACE = grounded(creep, 2.6)
print("seguir: %.3f m/s com 1,88 m" % (CREEP_PACE * 1.88))
STEADY_RUN, RUN_PACE = grounded(run, 0.72)
print("correr: %.3f m/s com 1,88 m" % (RUN_PACE * 1.88))
print("andar: %.3f m/s com 1,88 m" % (WALK_PACE * 1.88))

CLIPS = [
    ("idle_guard", 6.0, idle_guard, True),
    ("walk", 1.9, STEADY_WALK, True),
    ("run", 0.72, STEADY_RUN, True),
    ("peek_corner", 6.0, peek_corner, False),
    ("stare_back", 6.5, stare_back, False),
    ("bluff", 3.4, bluff, False),
    ("strike_arm", 2.5, strike_arm, False),
    ("idle_slump", 5.0, idle_slump, True),
    ("idle_still", 5.0, idle_still, True),
    ("float", 4.0, floating, True),
    ("turn", 1.4, turn_place, False),
    ("peek_gap", 5.8, peek_gap, False),
    ("creep", 2.6, STEADY_CREEP, True),
    ("door_open", 2.4, door_open, False),
    ("door_hold", 3.0, door_hold, True),
    ("push", 2.2, push, True),
    ("snuff", 3.1, snuff, False),
    ("take", 2.8, take, False),
    ("strike_lunge", 2.5, strike_lunge, False),
    ("strike_over", 2.7, strike_over, False),
    ("react_salt", 2.3, react_salt, False),
    ("react_iron", 2.1, react_iron, False),
    ("recoil", 1.5, recoil, True),
    ("scream", 3.3, scream, False),
    ("grab", 2.6, grab, False),
    ("banish_held", 2.0, banish_held, True),
    ("banish_resist", 2.4, banish_resist, False),
    ("banish_dissolve", 5.0, banish_dissolve, False),
    ("knock", 6.0, knock, False),
    ("sit_fire", 9.0, sit_fire, False),
]

for name, seconds, make, loop in CLIPS:
    bake(ghost, name, seconds, make, loop)
export(ghost, OUT)
compact(OUT)
print("ok", OUT, os.path.getsize(OUT) // 1024, "KB")
