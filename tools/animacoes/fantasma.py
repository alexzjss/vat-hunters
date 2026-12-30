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


for lib in (one, two):
    lib.base_pose = lambda clip, t, lib=lib: ghost.base(lib, clip, t)
STEADY_WALK, WALK_PACE = grounded(walk, 1.9)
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
]

for name, seconds, make, loop in CLIPS:
    bake(ghost, name, seconds, make, loop)
export(ghost, OUT)
print("ok", OUT, os.path.getsize(OUT) // 1024, "KB")
