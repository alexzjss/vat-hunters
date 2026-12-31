"""Animações do Wendigo. Uso: python wendigo.py <pasta com os dois GLBs da UAL> <saida.glb>

Reaproveita as funções de fantasma.py no corpo dele, com postura própria (curvo, braços
compridos, cabeça erguida), e acrescenta os nove movimentos que são só dele."""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import retarget

retarget.P = "mixamorig_"
source = open(os.path.join(HERE, "fantasma.py"), encoding="utf-8").read()
source = source.replace("characters/vengeful_ghost.glb", "creatures/wendigo.glb").replace("\ndef slouch(", "\ndef ghost_slouch(").replace("\ndef hang(", "\ndef ghost_hang(")
head, tail = source.split("KNOCKS = (", 1)
# A postura entra antes dos clipes: walk, run e os demais já nascem com ela.
before, after = head.split("# --- lote 1", 1)
STANCE = '''
REACH = {}


def reach(p):
    """Comprimento do braço dele, do ombro ao pulso."""
    if not REACH:
        h = ghost.head
        REACH["arm"] = (h["LeftForeArm"] - h["LeftArm"]).length + (h["LeftHand"] - h["LeftForeArm"]).length
    return REACH["arm"]


def slouch(p, k=1.0):
    """Costas em arco, pescoço para a frente, cabeça erguida para farejar."""
    p.turn("Spine", 13 * k)
    p.turn("Spine1", 13 * k, 0, 2 * k)
    p.turn("Spine2", 10 * k, -2 * k)
    p.turn("Neck", 6 * k)
    p.turn("Head", -30 * k, 0, 5 * k)


def hang(p, w=1.0, sway=0.0, stiff=0.0):
    """Braços compridos à frente do corpo, dedos entreabertos."""
    at = p.at()
    long = reach(p)
    for side, s in (("Left", 1), ("Right", -1)):
        goal = at[side + "Arm"] + Vector((0.10 + sway * s + stiff, 0.05 * s, -long * 0.9))
        p.hand(side, goal, Vector((-1, 0.5 * s, 0)), Vector((0.3, -0.1 * s, -1)), Vector((-0.4, -s, 0)), w)
        p.curl(side, 0.22, 5.0)


# --- lote 1'''
exec(compile(before + STANCE + after, "fantasma.py", "exec"))

for lib in (one, two):
    lib.base_pose = lambda clip, t, lib=lib: ghost.base(lib, clip, t)

H = ghost.head
FLOOR = {s: H[s + "Foot"].z for s in ("Left", "Right")}
HIP = H["Hips"].z


def squat(p, down, wide=0.06, ahead=0.05):
    """Agacha sobre os pés, joelhos abertos."""
    feet = p.feet()
    p.hips += Vector((-0.05 * down, 0, -HIP * 0.55 * down))
    for side, k in (("Left", 1), ("Right", -1)):
        at, foot, toe = feet[side]
        feet[side] = (Vector((at.x + ahead * down, at.y + wide * k * down, at.z)), foot, toe)
    return feet


def jaw(p, open_by):
    if "Jaw" in p.world:
        p.turn("Jaw", 26 * open_by)


def palms(p, w, x, y, z):
    """As duas mãos diante do rosto, palmas para cima."""
    both(p, x, y, z, w, (0.75, -0.1, 0.35), (-0.4, 0, 1), 0.2, 5, (-0.3, 1, -0.7))


def perch(t):
    """Empoleirado: acocorado no galho, mãos entre os pés, a cabeça gira sozinha."""
    p = one.base_pose("Idle_Loop", 0.3)
    breath = math.sin(TAU * t / 4.0)
    tick = bump(t, 2.2, 2.35, 4.4, 4.7) - 0.7 * bump(t, 5.6, 5.8, 7.2, 7.8)
    feet = squat(p, 1.25, 0.07, 0.03)
    p.turn("Spine", 24)
    p.turn("Spine1", 16 + 1.2 * breath)
    p.turn("Neck", 2, 10 * tick)
    p.turn("Head", -34, 30 * tick, 14 * tick)
    for side, k in (("Left", 1), ("Right", -1)):
        p.hand(side, Vector((0.17, 0.05 * k, FLOOR["Left"] + 0.03)), Vector((-0.4, k, 0.4)), Vector((0.6, 0, -0.8)), Vector((-0.8, 0, -0.6)))
        p.curl(side, 0.7)
    p.plant(feet, Vector((0.6, 0, 1)))
    return p


def leap(t):
    """Salta de uma copa a outra: arma, estica no ar e agarra o galho."""
    p = one.base_pose("Idle_Loop", 0.3)
    arm = ease(t, 0.0, 0.32) * (1 - ease(t, 0.34, 0.5))
    air = ease(t, 0.36, 0.56) * (1 - ease(t, 1.0, 1.25))
    land = ease(t, 1.05, 1.3)
    low = max(arm, land)
    feet = squat(p, 1.25 * low, 0.07, 0.03)
    p.turn("Hips", 52 * air)
    p.turn("Spine", 26 * low + 6 * air)
    p.turn("Spine1", 16 * low)
    p.turn("Head", -32 * low - 44 * air)
    base = p.at()
    for side, k in (("Left", 1), ("Right", -1)):
        grip = Vector((0.17, 0.05 * k, FLOOR["Left"] + 0.03))
        out = base["Spine2"] + Vector((0.34, 0.10 * k, 0.10))
        p.hand(side, grip.lerp(out, air), Vector((-0.4, k, 0.3)), Vector((0.9, 0, 0.1)), Vector((0, 0, -1)), max(low, air))
        p.curl(side, 0.6 * low, 8 * air)
        at, foot, toe = feet[side]
        trail = Vector((-0.30 - 0.07 * k, 0.05 * k, HIP * 0.72))
        q = Quaternion(LEFT, math.radians(70 * air))
        feet[side] = (at.lerp(trail, air), q @ foot, q @ toe)
    p.plant(feet, Vector((0.5, 0, 0.6)))
    return p


def drop(t):
    """Cai do galho: chega de braços abertos, bate no chão e ergue só a cabeça."""
    p = one.base_pose("Idle_Loop", 0.3)
    fall = 1 - ease(t, 0.42, 0.52)
    hit = ease(t, 0.42, 0.55) * (1 - 0.45 * ease(t, 1.1, 1.8))
    feet = squat(p, 1.3 * hit, 0.08, 0.02)
    p.turn("Spine", 8 + 26 * hit)
    p.turn("Spine1", 6 + 16 * hit)
    p.turn("Head", -14 - 34 * ease(t, 0.8, 1.2))
    for side, k in (("Left", 1), ("Right", -1)):
        up = p.at()["Spine2"] + Vector((0.06, 0.26 * k, 0.20))
        down = Vector((0.22, 0.12 * k, FLOOR["Left"] + 0.02))
        p.hand(side, up.lerp(down, 1 - fall), Vector((-0.6, k, 0.4)), Vector((0.8, 0.3 * k, -0.2)), Vector((0, 0, -1)))
        p.curl(side, 0.1, 9)
    p.plant(feet, Vector((0.6, 0, 1)))
    jaw(p, bump(t, 0.8, 1.0, 1.6, 2.0))
    return p


def sniff(t):
    """Fareja calor: varre o ar com o rosto, em trancos curtos, e trava na direção certa."""
    p = one.base_pose("Idle_Loop", 0.3)
    feet = p.feet()
    puff = max(0.0, math.sin(TAU * t / 0.42)) * bump(t, 0.3, 0.5, 2.6, 2.8)
    sweep = math.sin(TAU * t / 3.2) * (1 - ease(t, 2.5, 2.9))
    p.hips += Vector((0.02, 0, -0.07))
    slouch(p, 1.15)
    p.turn("Spine2", 0, 9 * sweep)
    p.turn("Neck", 6, 12 * sweep)
    p.turn("Head", -10 - 5 * puff, 20 * sweep, 8 * sweep)
    hang(p, stiff=0.03)
    p.plant(feet)
    return p


def tall(t):
    """Fica de pé inteiro. Uma vez por noite: a coluna abre vértebra por vértebra."""
    p = one.base_pose("Idle_Loop", 0.3)
    feet = p.feet()
    up = ease(t, 0.4, 3.2)
    sink = 1 - up
    p.hips += Vector((0, 0, -0.16 * sink))
    slouch(p, 1.4 * sink)
    p.turn("Spine", -5 * up)
    p.turn("Spine2", -6 * up)
    p.turn("Head", 16 * ease(t, 3.4, 4.2), 0, 20 * bump(t, 4.4, 4.55, 6.6, 7.0))
    hang(p, sway=0.004 * math.sin(t * 1.7), stiff=-0.06 * up)
    p.plant(feet)
    return p


def drag(t):
    """Puxa alguém pelo tornozelo: anda curvo, um braço para trás, rente ao chão."""
    n = WALK_LENGTH
    p = one.base_pose("Walk_Loop", t % n)
    feet = p.feet()
    s = math.sin(TAU * t / n)
    p.hips += Vector((0.02, 0.01 * s, -0.09))
    slouch(p, 1.5)
    p.turn("Spine2", 0, -22, 6)
    p.turn("Head", 0, 16)
    hang(p, sway=0.03 * s)
    back = Vector((-0.24, -0.07, FLOOR["Right"] + 0.17 + 0.01 * s))
    p.hand("Right", back, Vector((-0.5, -1, 0.2)), Vector((-1, 0, -0.4)), Vector((0, 0.4, -1)))
    p.curl("Right", 1.0)
    p.plant(feet)
    return p


def hands(t):
    """Hesita: para, ergue as mãos, vira as palmas e olha, como quem não as reconhece."""
    p = one.base_pose("Idle_Loop", 0.3)
    feet = p.feet()
    look = ease(t, 0.5, 1.5) * (1 - ease(t, 5.2, 6.0))
    shake = 0.004 * math.sin(t * 23) * look
    p.hips += Vector((0, 0, -0.05))
    slouch(p, 1.0 - 0.35 * look)
    p.turn("Neck", 12 * look)
    p.turn("Head", 34 * look, 9 * math.sin(t * 0.9) * look, -8 * look)
    hang(p, 1 - 0.999 * look)
    palms(p, look, 0.20 + shake, 0.065, -0.05 - shake)
    p.plant(feet)
    return p


def cower(t):
    """Encolhe do fogo: um braço cobre o rosto, o corpo gira e recua."""
    p = one.base_pose("Idle_Loop", 0.3)
    fear = ease(t, 0.0, 0.25) * (1 - 0.35 * ease(t, 1.6, 2.4))
    shiver = 0.5 * math.sin(t * 31) * fear
    feet = shift(p.feet(), -0.05 * fear, 0.04 * fear)
    p.hips += Vector((-0.07 * fear, 0, -0.17 * fear))
    slouch(p, 1.0 + 0.7 * fear)
    p.turn("Spine2", 0, 26 * fear + shiver, 8 * fear)
    p.turn("Head", 26 * fear, 22 * fear, shiver)
    hang(p, 1 - 0.999 * fear)
    face = p.at()["Head"]
    p.hand("Left", face + Vector((0.15, 0.02, 0.05)), Vector((0.1, 1, -0.6)), Vector((0, -0.7, 0.7)), Vector((1, 0, 0)), fear)
    p.hand("Right", face + Vector((0.16, -0.10, -0.06)), Vector((0.1, -1, -0.6)), Vector((0, 0.5, 0.8)), Vector((1, 0, 0)), fear)
    p.curl("Left", 0.15, 8 * fear)
    p.curl("Right", 0.15, 8 * fear)
    p.plant(feet)
    return p


def call(t):
    """Chama com a voz de outro: só a mandíbula se mexe, fora do tempo da fala."""
    p = one.base_pose("Idle_Loop", 0.3)
    feet = squat(p, 1.2, 0.07, 0.03)
    p.turn("Spine", 22)
    p.turn("Spine1", 14)
    p.turn("Head", -30, 0, 24 * ease(t, 0.2, 0.7) * (1 - ease(t, 2.8, 3.3)))
    for side, k in (("Left", 1), ("Right", -1)):
        p.hand(side, Vector((0.17, 0.05 * k, FLOOR["Left"] + 0.03)), Vector((-0.4, k, 0.4)), Vector((0.6, 0, -0.8)), Vector((-0.8, 0, -0.6)))
        p.curl(side, 0.7)
    p.plant(feet, Vector((0.6, 0, 1)))
    jaw(p, sum(bump(t, a, a + 0.07, a + 0.16, a + 0.26) for a in (0.7, 1.05, 1.3, 1.9, 2.15, 2.5)))
    return p


STEADY_WALK, WALK_PACE = grounded(walk, 1.9)
STEADY_CREEP, CREEP_PACE = grounded(creep, 2.6)
STEADY_RUN, RUN_PACE = grounded(run, 0.72)
STEADY_DRAG, DRAG_PACE = grounded(drag, WALK_LENGTH)
for what, pace in (("andar", WALK_PACE), ("seguir", CREEP_PACE), ("correr", RUN_PACE), ("arrastar", DRAG_PACE)):
    print("%s: %.3f m/s com 2,3 m" % (what, pace * 2.3))

CLIPS = [
    ("idle_guard", 6.0, idle_guard, True), ("walk", 1.9, STEADY_WALK, True), ("run", 0.72, STEADY_RUN, True),
    ("bluff", 3.4, bluff, False), ("strike_arm", 2.5, strike_arm, False), ("strike_lunge", 2.5, strike_lunge, False),
    ("strike_over", 2.7, strike_over, False), ("idle_still", 5.0, idle_still, True), ("creep", 2.6, STEADY_CREEP, True),
    ("door_open", 2.4, door_open, False), ("push", 2.2, push, True), ("recoil", 1.5, recoil, True), ("scream", 3.3, scream, False),
    ("grab", 2.6, grab, False), ("banish_resist", 2.4, banish_resist, False), ("banish_dissolve", 5.0, banish_dissolve, False),
    ("perch", 8.0, perch, True), ("leap", 1.4, leap, False), ("drop", 2.0, drop, False), ("sniff", 3.2, sniff, False),
    ("tall", 7.5, tall, False), ("drag", WALK_LENGTH, STEADY_DRAG, True), ("hands", 6.0, hands, False), ("cower", 2.4, cower, False),
    ("call", 3.4, call, False),
]
for name, seconds, make, loop in CLIPS:
    bake(ghost, name, seconds, make, loop)
export(ghost, OUT)
compact(OUT)
print("ok", OUT, os.path.getsize(OUT) // 1024, "KB")
