# ANIM-B clip builder: swipe_a, swipe_b, bite, rage_scream, spawn_emerge (its old death is retired: build_anim_c.py).
# usage: python3 -I -B build_anim_b.py <decoded.glb> <out dir> [--only a,b] [--nocheck]
# Writes <out>/manpig_anim_b.glb (+ clips_b.glb copy), manpig_anim_b.blend, check_b.json.
import sys, os, json, math, shutil, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, numpy as np
import mpb, mp_common as C
from mpb import Clip, spring, osc
from mathutils import Vector

SRC, OUT = sys.argv[1], sys.argv[2]
ONLY = None; CHECK = True
for a in sys.argv[3:]:
    if a.startswith("--only"): ONLY = a.split("=", 1)[1].split(",")
    if a == "--nocheck": CHECK = False
C.load(SRC)
MESH = next(o for o in bpy.data.objects if o.type == 'MESH')
MESH.modifiers[0].show_viewport = False          # no skinning while posing (fast); re-enabled for the checks
S, F, RR = mpb.canon_channels("stalk"), mpb.canon_channels("fours"), mpb.canon_channels("rear")
mpb.init_locks()
# hand-contact wrist heights (measured, calib_b.py): explicit orientation + finger shape -> lowest hand vertex at z=0
HZ = {"PALM_l": 0.104, "PALM_r": 0.091, "FIST_l": 0.147, "FIST_r": 0.171, "GRIP_l": 0.136, "GRIP_r": 0.200}
PALM_DOWN_L, PALM_DOWN_R = (0, 0, 15), (0, 0, -15)            # hori: fingers forward/out, palm down
KNUCK_L, KNUCK_R = (-90, 0, 15), (-90, 0, -15)                # fingers down, palm back (fist knuckles on floor)
GRIPO_L, GRIPO_R = (-25, 0, 15), (-25, 0, -15)

def V(*a): return tuple(float(x) for x in a)
def TA(x, y, z):
    """a TRUE-frame point (after the yaw fix: +X his right, +Y where he faces) -> the authoring frame of the keys"""
    p = C.YAW_INV3 @ Vector((x, y, 0.0)); return (p.x, p.y, float(z))
def add(a, b): return tuple(x + y for x, y in zip(a, b))
def lerp(a, b, t): return tuple(x + (y - x) * t for x, y in zip(a, b))
def fing(c, f, shape, side, **extra):
    c.k(f, **mpb.fing(shape, side), **extra)

def overlap(clip, head_gain=0.35, belly=60.0, freq=2.4, zeta=0.42, fade=6, z_gain=110.0, start_frame=0, scale=1.0, ramp=0):
    """secondary motion: head lags body pitch/yaw/roll + vertical motion; belly (Waist vs Spine01) lags vertical motion"""
    def fn(ch, frames):
        n = len(frames); w = np.ones(n)
        for i in range(n):
            if i < start_frame: w[i] = 0
            elif ramp and i < start_frame + ramp: w[i] = (lambda t: t * t * (3 - 2 * t))((i - start_frame) / float(ramp))   # FIX: eased in (the lag switched on at full weight: spawn head 60 deg in 1 f)
            w[i] *= min(1.0, (n - 1 - i) / float(fade))
        w *= scale
        body = ch["hiprot"] + ch["waist"] + ch["sp1"] + ch["sp2"]
        sig = body.copy(); sig[:, 0] += ch["hip"][:, 2] * z_gain
        lag = spring(sig, freq, zeta) - sig
        ch["head"] = ch["head"] + head_gain * lag * w[:, None]
        hz = ch["hip"][:, 2:3]; bl = np.clip((spring(hz, freq * 1.2, zeta * 0.8) - hz) * belly, -4, 4)[:, 0] * w
        ch["waist"][:, 0] += bl; ch["sp1"][:, 0] -= bl
    clip.post.append(fn)

def tremor(clip, chan, comp, f0, f1, amp, period=4.0, phase=0.0):
    def fn(ch, frames): ch[chan][:, comp] += osc(frames, f0, f1, period, amp, phase)
    clip.post.append(fn)

def shift(clip, chan, f0, f1, f2, f3, v):
    """AUDIT: add the offset v, given AFTER the yaw fix (x = his right, y = forward), to an IK target channel with a
    trapezoid envelope (0 at f0, 1 over f1..f2, 0 at f3). Used to move hands that the keys put under or in front of
    the head (the authoring frame is turned 30 deg to his right) out of the face; keep a planted span inside f1..f2."""
    d = C.YAW_INV3 @ Vector(v)
    def fn(ch, frames):
        for i, x in enumerate(frames):
            e = 0.0
            if f0 < x < f1: e = (lambda t: t * t * (3 - 2 * t))((x - f0) / (f1 - f0))
            elif f1 <= x <= f2: e = 1.0
            elif f2 < x < f3: e = (lambda t: t * t * (3 - 2 * t))((f3 - x) / (f3 - f2))
            ch[chan][i] += np.array(d) * e
    clip.post.insert(0, fn)

def addch(clip, chan, f0, f1, f2, f3, v):
    """FIX (clip pass 2): add v to any channel (rotations as given, no yaw conversion) with shift()'s trapezoid envelope."""
    def fn(ch, frames):
        for i, x in enumerate(frames):
            e = 0.0
            if f0 < x < f1: e = (lambda t: t * t * (3 - 2 * t))((x - f0) / (f1 - f0))
            elif f1 <= x <= f2: e = 1.0
            elif f2 < x < f3: e = (lambda t: t * t * (3 - 2 * t))((f3 - x) / (f3 - f2))
            ch[chan][i] += np.array(v, float) * e
    clip.post.insert(0, fn)

CLIPS = []; EVENTS = {}; CONTACTS = {}; GROUND = {}
def clip(fn): CLIPS.append(fn); return fn

# =====================================================================================================
@clip
def swipe_a():
    c = Clip("swipe_a", 36, "stalk"); EVENTS["swipe_a"] = {"cock": 0, "whoosh": 13, "hit": 17, "slap": 21}
    c.pose_at(0, S)
    # --- telegraph 0-12: rise, coil right, right arm cocked high and back, snarl
    c.k(0, hip=S["hip"]); c.k(6, hip=V(0.02, 0.01, -0.02)); c.k(12, hip=V(0.015, 0.0, -0.008)); c.k(14, hip=V(0.015, -0.005, -0.006))
    c.k(17, hip=V(0.03, 0.06, -0.07)); c.k(19, hip=V(0.03, 0.08, -0.10)); c.k(22, hip=V(0.03, 0.075, -0.09))
    c.k(24, hip=V(0.03, 0.08, -0.10)); c.k(27, hip=V(0.03, 0.07, -0.09)); c.k(36, hip=S["hip"])
    c.k(0, hiprot=V(0, 0, 0)); c.k(12, hiprot=V(2, 0, -8)); c.k(14, hiprot=V(2, 0, -8)); c.k(18, hiprot=V(-4, 0, 7))
    c.k(26, hiprot=V(-3, 0, 5)); c.k(36, hiprot=V(0, 0, 0))
    c.k(0, waist=S["waist"]); c.k(12, waist=V(-3, 2, -16)); c.k(14, waist=V(-3, 2, -16))
    c.k(17, waist=V(-16, -3, 10)); c.k(19, waist=V(-24, -3, 13)); c.k(21, waist=V(-27, -2, 15)); c.k(26, waist=V(-26, -1, 12)); c.k(36, waist=S["waist"])
    c.k(0, sp1=S["sp1"]); c.k(12, sp1=V(-2, 0, -10)); c.k(14, sp1=V(-2, 0, -10)); c.k(18, sp1=V(-8, 0, 8))
    c.k(21, sp1=V(-9, 0, 9)); c.k(26, sp1=V(-8, 0, 6)); c.k(36, sp1=S["sp1"])
    c.k(0, sp2=S["sp2"]); c.k(12, sp2=V(4, 0, -4)); c.k(14, sp2=V(4, 0, -4)); c.k(18, sp2=V(-6, 0, 5)); c.k(26, sp2=V(-6, 0, 3)); c.k(36, sp2=S["sp2"])
    # head: tilts away & up (snarl) keeping the eyes on the target, then drives forward; snort-shake at 23
    c.k(0, neck=V(0, 0, 0)); c.k(10, neck=V(6, -6, 24)); c.k(14, neck=V(6, -6, 24)); c.k(17, neck=V(4, 0, -12))
    c.k(21, neck=V(-8, 0, -10)); c.k(23, neck=V(-2, 6, -2)); c.k(25, neck=V(-6, -5, -16)); c.k(27, neck=V(-6, 0, -9)); c.k(36, neck=V(0, 0, 0))
    c.k(0, head=S["head"]); c.k(10, head=V(22, -8, 0)); c.k(14, head=V(22, -8, 0)); c.k(17, head=V(18, 0, 0))
    c.k(21, head=V(10, 0, 0)); c.k(23, head=V(22, 0, 0)); c.k(26, head=V(14, 0, 0)); c.k(36, head=S["head"])
    c.k(0, rclav=V(0, 0, 0)); c.k(11, rclav=V(0, -14, -10)); c.k(14, rclav=V(0, -14, -10)); c.k(18, rclav=V(0, 6, 16))
    c.k(24, rclav=V(0, 4, 12)); c.k(36, rclav=V(0, 0, 0))
    c.k(0, lclav=V(0, 0, 0)); c.k(12, lclav=V(0, 4, 8)); c.k(18, lclav=V(0, 2, 12)); c.k(36, lclav=V(0, 0, 0))
    # right arm: cock (0-12), hold (12-14, tremor), strike (14-18), follow-through to a palm slap (21), drag back
    rh0 = S["rhand"]
    # FIX (clip pass 2): the R arm path in the TRUE frame (TA). The cocked hand sits out wide of the R ear (it was beside it,
    # true (0.44, 0.04, 1.02): R hand/upper arm through the ear and mane), the strike comes down in front of his R side and the
    # palm slaps right of his midline (it slapped at true (-0.04, 0.23), under the head, and the strike crossed the body)
    c.k(0, rhand=rh0); c.k(5, rhand=TA(0.46, 0.04, 0.55)); c.k(10, rhand=TA(0.58, -0.12, 0.82)); c.k(12, rhand=TA(0.59, -0.14, 0.85))
    c.k(14, rhand=TA(0.59, -0.13, 0.84))
    c.k(15, rhand=TA(0.52, 0.18, 0.88)); c.k(16, rhand=TA(0.42, 0.42, 0.70)); c.k(17, rhand=TA(0.31, 0.48, 0.50))
    c.k(18, rhand=TA(0.26, 0.44, 0.33)); c.k(19, rhand=TA(0.24, 0.39, 0.22)); c.k(21, rhand=TA(0.24, 0.34, HZ["PALM_r"]))   # (within reach: a straight arm popped the elbow 37 deg)
    c.k(25, rhand=TA(0.24, 0.34, HZ["PALM_r"])); c.k(28, rhand=TA(0.27, 0.31, HZ["FIST_r"] + 0.05)); c.k(31, rhand=TA(0.30, 0.22, HZ["FIST_r"] + 0.05))
    c.k(33, rhand=add(rh0, V(0.01, 0.01, 0.06))); c.k(36, rhand=rh0)      # FIX: the hand returns clear of the floor (it dragged 21 cm)
    c.k(0, rhpole=S["rhpole"]); c.k(8, rhpole=TA(0.6, -0.25, 0.75)); c.k(14, rhpole=TA(0.6, -0.25, 0.75)); c.k(17, rhpole=TA(0.5, -0.2, 0.75))   # FIX: the elbow points out to his right (the upper arm whipped 72-97 deg in a frame)
    c.k(20, rhpole=V(0.35, -0.3, 0.7)); c.k(36, rhpole=S["rhpole"])
    c.k(0, rhoff=V(0, 0, 0)); c.k(10, rhoff=V(35, 0, 0)); c.k(14, rhoff=V(38, 0, 0)); c.k(17, rhoff=V(-10, 0, 0)); c.k(19, rhoff=V(0, 0, 0)); c.k(36, rhoff=V(0, 0, 0))
    c.k(0, rhw=0.0); c.k(17, rhw=0.0); c.k(21, rhw=1.0); c.k(26, rhw=1.0); c.k(28, rhw=0.85); c.k(31, rhw=0.55); c.k(36, rhw=0.0)
    c.k(0, rhori=PALM_DOWN_R); c.k(20, rhori=V(0, 0, 20)); c.k(26, rhori=V(0, 0, 20)); c.k(28, rhori=V(-70, 0, 10)); c.k(31, rhori=V(-90, 0, -10)); c.k(36, rhori=V(-90, 0, -15))
    fing(c, 0, "REST", "r"); fing(c, 5, "SPLAY", "r"); fing(c, 9, "SPLAY", "r"); fing(c, 12, "CLAW", "r"); fing(c, 17, "CLAW", "r")
    fing(c, 20, "SPLAY", "r"); fing(c, 25, "SPLAY", "r"); fing(c, 28, "FIST", "r"); fing(c, 31, "FIST", "r"); fing(c, 36, "REST", "r")
    tremor(c, "rclav", 1, 11, 15, 1.2, 4.0); tremor(c, "sp2", 2, 11, 15, 0.8, 4.0, 1.0)
    # left arm: knuckles leave the floor at 2, pulls back for balance, lands again at 30
    lh0 = S["lhand"]
    # FIX: the balancing L arm swings out wide of the L thigh and flank (true x -0.28 before: L forearm into the thigh 6-8, the belly 11-14)
    c.k(0, lhand=lh0); c.k(2, lhand=add(lh0, V(0, 0, 0.01))); c.k(8, lhand=TA(-0.40, -0.05, 0.40)); c.k(14, lhand=TA(-0.43, -0.07, 0.44))
    c.k(18, lhand=TA(-0.45, -0.09, 0.42)); c.k(23, lhand=TA(-0.44, -0.04, 0.36)); c.k(27, lhand=TA(-0.40, 0.12, 0.28))   # FIX: comes down outside the L shin
    c.k(31, lhand=add(lh0, V(0, 0, 0.03))); c.k(34, lhand=add(lh0, V(0, 0, 0.01))); c.k(36, lhand=lh0)       # FIX: and settles onto the crutch at the end (it rolled 4 cm on the floor)
    c.k(0, lhoff=V(0, 0, 0)); c.k(14, lhoff=V(15, 0, 0)); c.k(22, lhoff=V(-10, 0, 0)); c.k(30, lhoff=V(0, 0, 0))
    fing(c, 0, "REST", "l"); fing(c, 6, "LOOSE", "l"); fing(c, 14, "CLAW", "l"); fing(c, 22, "LOOSE", "l"); fing(c, 30, "REST", "l")
    # feet: L steps forward 0.05 (lift 3, plant 8), steps back on recovery (lift 28, plant 33). R locked.
    lf0 = S["lfoot"]; lf1 = add(lf0, V(-0.01, 0.05, 0))
    # FIX (clip pass 2): the L foot's two steps lift off and set down vertically and flat (the heel-up pitch about the ankle
    # pushed the claws forward along the floor: 3-6 cm scuffs at every lift and landing)
    c.k(0, lfoot=lf0); c.k(3, lfoot=lf0); c.k(4.5, lfoot=add(lf0, V(0, 0, 0.025))); c.k(6, lfoot=add(lf0, V(-0.006, 0.03, 0.045)))
    c.k(7, lfoot=add(lf1, V(0, 0, 0.02))); c.k(8, lfoot=lf1)
    c.k(28, lfoot=lf1); c.k(29, lfoot=add(lf1, V(0, 0, 0.025))); c.k(30.5, lfoot=add(lf0, V(-0.006, 0.025, 0.04))); c.k(32, lfoot=add(lf0, V(0, 0, 0.02)))
    c.k(33, lfoot=lf0); c.k(36, lfoot=lf0)
    c.k(0, lfrot=V(0, 0, 0)); c.k(36, lfrot=V(0, 0, 0))
    overlap(c)
    CONTACTS["swipe_a"] = [("R_Foot", 0, 36), ("L_Foot", 8, 28), ("L_Foot", 33, 36), ("R_Hand", 21, 25)]
    return c, "stalk", "stalk"

# =====================================================================================================
@clip
def swipe_b():
    c = Clip("swipe_b", 48, "stalk"); EVENTS["swipe_b"] = {"spread": 0, "whoosh1": 13, "hit1": 16, "whoosh2": 21, "hit2": 24}
    c.pose_at(0, S)
    # body: coil low and open the chest (0-10, hold to 13), rake right->left, rake left->right, drop to the fists, heave
    c.k(0, hip=S["hip"]); c.k(10, hip=V(0.03, -0.01, -0.07)); c.k(13, hip=V(0.03, -0.01, -0.072)); c.k(16, hip=V(0.04, 0.04, -0.085))
    c.k(20, hip=V(0.03, 0.03, -0.08)); c.k(24, hip=V(0.02, 0.06, -0.09)); c.k(29, hip=V(0.03, 0.06, -0.115)); c.k(31, hip=V(0.03, 0.06, -0.125))
    c.k(33, hip=V(0.03, 0.055, -0.115)); c.k(35, hip=V(0.03, 0.055, -0.122)); c.k(37, hip=V(0.03, 0.055, -0.112)); c.k(39, hip=V(0.03, 0.055, -0.118))
    c.k(48, hip=S["hip"])
    c.k(0, hiprot=V(0, 0, 0)); c.k(10, hiprot=V(2, 0, 0)); c.k(13, hiprot=V(2, 0, 0)); c.k(16, hiprot=V(0, 0, 6)); c.k(19, hiprot=V(0, 0, 7))
    c.k(24, hiprot=V(-2, 0, -6)); c.k(27, hiprot=V(-3, 0, -6)); c.k(32, hiprot=V(-3, 0, 0)); c.k(48, hiprot=V(0, 0, 0))
    c.k(0, waist=S["waist"]); c.k(10, waist=V(-2, 0, 0)); c.k(13, waist=V(-2, 0, 0)); c.k(16, waist=V(-14, 0, 13)); c.k(19, waist=V(-14, 0, 15))
    c.k(24, waist=V(-18, 0, -14)); c.k(27, waist=V(-20, 0, -15)); c.k(31, waist=V(-28, 0, -2)); c.k(40, waist=V(-26, 0, 0)); c.k(48, waist=S["waist"])
    c.k(0, sp1=S["sp1"]); c.k(10, sp1=V(-2, 0, 0)); c.k(13, sp1=V(-2, 0, 0)); c.k(16, sp1=V(-6, 0, 8)); c.k(19, sp1=V(-6, 0, 9))
    c.k(24, sp1=V(-8, 0, -10)); c.k(27, sp1=V(-8, 0, -10)); c.k(31, sp1=V(-12, 0, 0)); c.k(40, sp1=V(-10, 0, 0)); c.k(48, sp1=S["sp1"])
    c.k(0, sp2=S["sp2"]); c.k(10, sp2=V(10, 0, 0)); c.k(13, sp2=V(10, 0, 0)); c.k(16, sp2=V(0, 0, 4)); c.k(24, sp2=V(0, 0, -5))
    c.k(31, sp2=V(-8, 0, 0)); c.k(33, sp2=V(-4, 0, 0)); c.k(35, sp2=V(-8, 0, 0)); c.k(37, sp2=V(-5, 0, 0)); c.k(39, sp2=V(-8, 0, 0)); c.k(48, sp2=S["sp2"])
    # hackles + chest: clavicles lift and pull back on the spread, punch through on the rakes, heave twice after
    c.k(0, lclav=V(0, 0, 0)); c.k(10, lclav=V(0, 10, 10)); c.k(13, lclav=V(0, 10, 10)); c.k(16, lclav=V(0, 8, 14)); c.k(20, lclav=V(0, 8, 16))
    c.k(24, lclav=V(0, 0, -14)); c.k(28, lclav=V(0, 0, -6)); c.k(33, lclav=V(0, 6, 0)); c.k(35, lclav=V(0, 0, 0)); c.k(37, lclav=V(0, 5, 0)); c.k(39, lclav=V(0, 0, 0)); c.k(48, lclav=V(0, 0, 0))
    c.k(0, rclav=V(0, 0, 0)); c.k(10, rclav=V(0, -10, -10)); c.k(13, rclav=V(0, -10, -10)); c.k(16, rclav=V(0, 0, 14)); c.k(20, rclav=V(0, -2, 8))
    c.k(24, rclav=V(0, -6, -10)); c.k(28, rclav=V(0, 0, 0)); c.k(33, rclav=V(0, -6, 0)); c.k(35, rclav=V(0, 0, 0)); c.k(37, rclav=V(0, -5, 0)); c.k(39, rclav=V(0, 0, 0)); c.k(48, rclav=V(0, 0, 0))
    # head: drops low, snout forward, eyes on the target through both rakes; shake at 36
    c.k(0, neck=V(0, 0, 0)); c.k(10, neck=V(-10, 0, 0)); c.k(13, neck=V(-10, 0, 0)); c.k(16, neck=V(-8, 4, -16)); c.k(19, neck=V(-8, 4, -20))
    c.k(24, neck=V(-6, -4, 18)); c.k(27, neck=V(-6, -4, 20)); c.k(31, neck=V(-4, 0, 2)); c.k(34, neck=V(-4, 0, 0)); c.k(36, neck=V(-2, 6, 14))
    c.k(38, neck=V(-2, -6, -14)); c.k(40, neck=V(-4, 0, 4)); c.k(42, neck=V(-4, 0, 0)); c.k(48, neck=V(0, 0, 0))
    c.k(0, head=S["head"]); c.k(10, head=V(16, 0, 0)); c.k(13, head=V(16, 0, 0)); c.k(24, head=V(14, 0, 0)); c.k(31, head=V(20, 0, 0)); c.k(48, head=S["head"])
    # right arm: spread wide/back -> rake 1 (13-17, hit 16) -> across the body -> swings back out on rake 2 -> fist at 29
    c.k(0, rhand=S["rhand"]); c.k(6, rhand=V(0.44, -0.04, 0.48)); c.k(10, rhand=V(0.52, -0.04, 0.72)); c.k(13, rhand=V(0.53, -0.05, 0.73))
    # FIX (clip pass 2): rake 1 keys given in the TRUE frame (TA): the R rake now stops at his midline (x 0.05) instead of
    # sweeping across to his left side; across the body the R upper arm and forearm went through the hair curtain that hangs
    # in front of his R shoulder, and the fist planted under the lowered head (true (0.08, 0.29))
    c.k(14, rhand=TA(0.47, 0.40, 0.52)); c.k(16, rhand=TA(0.27, 0.56, 0.33))   # (smooth keys: the linear ones popped the forearm 45 deg)
    c.k(17, rhand=TA(0.11, 0.50, 0.28)); c.k(19, rhand=TA(0.08, 0.40, 0.27)); c.k(21, rhand=TA(0.14, 0.32, 0.30))
    c.k(24, rhand=TA(0.46, 0.12, 0.40)); c.k(26, rhand=TA(0.43, 0.17, 0.33)); c.k(30, rhand=TA(0.35, 0.22, HZ["FIST_r"]))
    c.k(39, rhand=TA(0.35, 0.22, HZ["FIST_r"])); c.k(44, rhand=TA(0.32, 0.14, 0.30)); c.k(48, rhand=S["rhand"])
    c.k(0, rhpole=S["rhpole"]); c.k(8, rhpole=V(0.05, -0.45, 1.1)); c.k(13, rhpole=V(0.05, -0.45, 1.1)); c.k(16, rhpole=V(0.25, -0.3, 0.9))
    c.k(19, rhpole=V(0.2, -0.3, 0.8)); c.k(24, rhpole=V(0.3, -0.5, 0.7)); c.k(29, rhpole=V(0.3, -0.5, 0.6)); c.k(48, rhpole=S["rhpole"])
    c.k(0, rhw=0.0); c.k(24, rhw=0.0); c.k(30, rhw=1.0); c.k(40, rhw=1.0); c.k(45, rhw=0.0)
    c.k(0, rhori=KNUCK_R)
    c.k(0, rhoff=V(0, 0, 0)); c.k(10, rhoff=V(50, 0, 0)); c.k(13, rhoff=V(50, 0, 0)); c.k(16, rhoff=V(-5, 0, 0)); c.k(20, rhoff=V(-20, 0, 0)); c.k(26, rhoff=V(0, 0, 0))
    fing(c, 0, "REST", "r"); fing(c, 8, "CLAW", "r"); fing(c, 13, "CLAW", "r"); fing(c, 15, "SPLAY", "r"); fing(c, 17, "CLAW", "r")
    fing(c, 22, "LOOSE", "r"); fing(c, 27, "FIST", "r"); fing(c, 40, "FIST", "r"); fing(c, 46, "REST", "r")
    # left arm: spread, cocked further back by the rake-1 yaw (18-20), rake 2 (21-25, hit 24), fist at 31
    c.k(0, lhand=S["lhand"]); c.k(6, lhand=V(-0.42, -0.02, 0.46)); c.k(10, lhand=V(-0.50, -0.02, 0.70)); c.k(13, lhand=V(-0.51, -0.03, 0.71))
    c.k(16, lhand=V(-0.50, -0.08, 0.68)); c.k(20, lhand=V(-0.48, -0.12, 0.66)); c.k(22, lhand=V(-0.50, 0.14, 0.50))
    c.k(23, lhand=V(-0.38, 0.40, 0.40)); c.k(24, lhand=V(-0.10, 0.53, 0.33)); c.k(25, lhand=V(0.12, 0.45, 0.30))
    # FIX: smooth rake keys (the linear ones popped the L forearm 46 deg); the L fist plants at true (-0.36, 0.26), clear of the
    # L knee (it was at true (-0.32, 0.12): L forearm against the L thigh and shin 30-45)
    c.k(27, lhand=V(0.16, 0.33, 0.30)); c.k(29, lhand=TA(-0.20, 0.32, 0.27)); c.k(31, lhand=TA(-0.36, 0.26, HZ["FIST_l"]))
    c.k(39, lhand=TA(-0.36, 0.26, HZ["FIST_l"])); c.k(45, lhand=TA(-0.32, 0.22, 0.26)); c.k(48, lhand=S["lhand"])
    c.k(0, lhpole=S["lhpole"]); c.k(8, lhpole=V(-0.05, -0.45, 1.1)); c.k(20, lhpole=V(-0.05, -0.45, 1.1)); c.k(24, lhpole=V(-0.25, -0.3, 0.9))
    c.k(27, lhpole=V(-0.2, -0.3, 0.8)); c.k(31, lhpole=V(-0.3, -0.5, 0.6)); c.k(48, lhpole=S["lhpole"])
    c.k(0, lhw=0.0); c.k(28, lhw=0.0); c.k(31, lhw=1.0); c.k(40, lhw=1.0); c.k(46, lhw=0.0)
    c.k(0, lhori=KNUCK_L)
    c.k(0, lhoff=V(0, 0, 0)); c.k(10, lhoff=V(50, 0, 0)); c.k(21, lhoff=V(40, 0, 0)); c.k(24, lhoff=V(-5, 0, 0)); c.k(28, lhoff=V(-20, 0, 0)); c.k(31, lhoff=V(0, 0, 0))
    fing(c, 0, "REST", "l"); fing(c, 8, "CLAW", "l"); fing(c, 21, "CLAW", "l"); fing(c, 23, "SPLAY", "l"); fing(c, 25, "CLAW", "l")
    fing(c, 29, "FIST", "l"); fing(c, 40, "FIST", "l"); fing(c, 47, "REST", "l")
    # feet: R stomps 0.04 forward at 16, L stomps at 24; both step back to STALK on the recovery (R 40-44, L 42-46)
    lf0, rf0 = S["lfoot"], S["rfoot"]; rf1 = add(rf0, V(0, 0.04, 0)); lf1 = add(lf0, V(0, 0.04, 0))
    c.k(0, rfoot=rf0); c.k(12, rfoot=rf0); c.k(14, rfoot=add(rf0, V(0, 0.025, 0.035))); c.k(16, rfoot=(rf1, 'l')); c.k(40, rfoot=rf1)
    c.k(42, rfoot=add(rf0, V(0, 0.02, 0.03))); c.k(44, rfoot=rf0); c.k(48, rfoot=rf0)
    c.k(0, lfoot=lf0); c.k(20, lfoot=lf0); c.k(22, lfoot=add(lf0, V(0, 0.025, 0.035))); c.k(24, lfoot=(lf1, 'l')); c.k(42, lfoot=lf1)
    c.k(44, lfoot=add(lf0, V(0, 0.02, 0.03))); c.k(46, lfoot=lf0); c.k(48, lfoot=lf0)
    c.k(0, rfrot=V(0, 0, 0)); c.k(12, rfrot=V(0, 0, 0)); c.k(14, rfrot=V(-12, 0, 0)); c.k(16, rfrot=V(0, 0, 0)); c.k(40, rfrot=V(0, 0, 0)); c.k(42, rfrot=V(-10, 0, 0)); c.k(44, rfrot=V(0, 0, 0))
    c.k(0, lfrot=V(0, 0, 0)); c.k(20, lfrot=V(0, 0, 0)); c.k(22, lfrot=V(-12, 0, 0)); c.k(24, lfrot=V(0, 0, 0)); c.k(42, lfrot=V(0, 0, 0)); c.k(44, lfrot=V(-10, 0, 0)); c.k(46, lfrot=V(0, 0, 0))
    shift(c, "rhand", 6, 12, 13, 14, (0.06, 0.08, 0))    # AUDIT: the cock ran the R arm through the cheek/mane (8 cm)
    addch(c, "neck", 11, 15, 30, 38, (16, 0, 0)); addch(c, "head", 11, 15, 30, 38, (-10, 0, 0))   # FIX: the head comes up out of the cross-body rakes
    overlap(c)
    CONTACTS["swipe_b"] = [("R_Foot", 0, 12), ("R_Foot", 16, 40), ("R_Foot", 44, 48), ("L_Foot", 0, 20), ("L_Foot", 24, 42),
                           ("L_Foot", 46, 48), ("R_Hand", 30, 39), ("L_Hand", 31, 39)]
    return c, "stalk", "stalk"

# =====================================================================================================
GATHER = None
@clip
def bite():
    c = Clip("bite", 36, "fours"); EVENTS["bite"] = {"lunge": 4, "snap": 7, "shake1": 9, "shake2": 13, "shake3": 17, "release": 20}
    lfP, rfP = S["lfoot"], S["rfoot"]                        # hind feet land on the STALK marks (no steps needed later)
    # frame 0 = gathered suspension (like charge_run f8): hind feet swinging under the belly, fists tucked, back arched
    g = dict(hip=V(0.03, 0.04, -0.15), hiprot=V(2, 0, 0), waist=V(-27, 0, 0), sp1=V(-9, 0, 0), sp2=V(-6, 0, 0), neck=V(0, 0, 0), head=V(24, 0, 0),
             lfoot=V(-0.16, -0.06, 0.19), rfoot=V(0.08, -0.12, 0.18), lhand=TA(-0.32, 0.20, 0.31), rhand=V(0.21, 0.14, 0.30))   # FIX: L hand clear of the L shin (true (-0.30, 0.01) before)
    c.pose_at(0, g)
    # v3: 0-7 THE LEAP. The brain carries the body forward MC.BITE_LUNGE (0.35 m, ease-out) over frames 0-7 while all
    # four limbs are off the floor, so nothing slides; the hind feet swing under and land on the STALK marks (R 7, L 8)
    c.k(0, lfrot=V(-25, 0, 0), rfrot=V(-25, 0, 0)); c.k(4, lfrot=V(-18, 0, 0), rfrot=V(-15, 0, 0)); c.k(7, rfrot=V(0, 0, 0)); c.k(8, lfrot=V(0, 0, 0))
    c.k(4, lfoot=V(-0.165, -0.05, 0.20), rfoot=V(0.085, -0.12, 0.19))
    c.k(7, rfoot=(rfP, 'l')); c.k(6, lfoot=add(lfP, V(0, 0.02, 0.05))); c.k(8, lfoot=(lfP, 'l'))
    # 0-3 last gather: rocks back, chest and head come up (mouth-open read), shoulders hike, the hands come up to grab
    c.k(3, hip=V(0.03, 0.0, -0.125), hiprot=V(6, 0, 0)); c.k(3, waist=V(-19, 0, 0), sp1=V(-2, 0, 0), sp2=V(2, 0, 0))
    c.k(3, neck=V(12, 0, 0), head=V(50, 0, 0)); c.k(3, lclav=V(0, 8, 0), rclav=V(0, -8, 0))
    # 4-7 the lunge, whole body behind the head, the front end REARED so the snap comes in chest-high; hands reach out
    # like a man's and close on the victim at the SNAP (7: head 25 deg down in 1 f); 7-11 he drags it down, hands plant
    c.k(4, hip=V(0.03, 0.03, -0.115)); c.k(7, hip=(V(0.03, 0.16, -0.10), 'l')); c.k(9, hip=V(0.03, 0.16, -0.12))
    c.k(5, hiprot=V(2, 0, 0)); c.k(7, hiprot=V(2, 0, 0))
    c.k(7, waist=V(-12, 0, 0), sp1=V(-1, 0, 0), sp2=V(2, 0, 0))
    c.k(5, neck=V(14, 0, 0)); c.k(7, neck=V(4, 0, 0)); c.k(6, head=(V(32, 0, 0), 'l')); c.k(7, head=(V(6, 0, 0), 'l'))
    # FIX (clip pass 2): the grab in the TRUE frame (TA), the hands either side of the snout (midline x 0.05): the old keys sat
    # 30 deg round to his left after the yaw fix (R hand plant at true (0.03, 0.37), under the head: R arm through the mane)
    lhP = TA(-0.25, 0.40, HZ["GRIP_l"]); rhP = TA(0.34, 0.40, HZ["GRIP_r"] - 0.005)
    c.k(3, lhand=TA(-0.25, 0.30, 0.34), rhand=TA(0.32, 0.30, 0.34)); c.k(5, lhand=TA(-0.20, 0.47, 0.43), rhand=TA(0.30, 0.47, 0.44))
    c.k(7, lhand=TA(-0.24, 0.49, 0.42), rhand=TA(0.27, 0.50, 0.41))
    c.k(9, lhand=TA(-0.25, 0.45, 0.26), rhand=TA(0.33, 0.45, 0.27)); c.k(11, lhand=(lhP, 'l'), rhand=(rhP, 'l'))
    c.k(0, lhw=0.0, rhw=0.0); c.k(8, lhw=0.0, rhw=0.0); c.k(10, lhw=1.0, rhw=1.0); c.k(0, lhori=GRIPO_L, rhori=GRIPO_R)
    fing(c, 0, "FIST", "l"); fing(c, 0, "FIST", "r"); fing(c, 3, "SPLAY", "l"); fing(c, 3, "SPLAY", "r"); fing(c, 6, "SPLAY", "l"); fing(c, 6, "SPLAY", "r")
    fing(c, 9, "GRIP", "l"); fing(c, 9, "GRIP", "r")       # FIX: the hands close over 6-9 (they snapped 55-59 deg in one frame at 7)
    c.k(5, lclav=V(0, 10, 0), rclav=V(0, -10, 0)); c.k(7, lclav=(V(0, -4, -10), 'l'), rclav=(V(0, 4, 8), 'l'))
    # 8-19 shake: three rips (4 f per swing): head + shoulders roll/yaw, the whole body rocks; stomp R 12, hind kick L 15
    for f, sgn in ((9, 1), (13, -1), (17, 1)):
        c.k(f, neck=V(8, 10 * sgn, 6 * sgn), head=V(22, 5 * sgn, 3 * sgn), sp2=V(-2, 6 * sgn, 5 * sgn),
            lclav=V(0, 8 * sgn, -10), rclav=V(0, 4 * sgn, 4), hiprot=V(-3, 4 * sgn, 0))
    c.k(20, neck=V(8, 0, 0), head=V(22, 0, 0), sp2=V(-2, 0, 0), lclav=V(0, 0, -4), rclav=V(0, 0, 4), hiprot=V(-3, 0, 0))
    c.k(11, hip=V(0.03, 0.155, -0.14)); c.k(13, hip=V(0.03, 0.15, -0.15)); c.k(15, hip=V(0.025, 0.155, -0.145)); c.k(18, hip=V(0.03, 0.15, -0.145))
    c.k(9, waist=V(-20, 0, 5)); c.k(11, waist=V(-26, 0, 0)); c.k(13, waist=V(-25, 0, -5)); c.k(17, waist=V(-26, 0, 4)); c.k(20, waist=V(-25, 0, 0))
    c.k(9, sp1=V(-4, 0, 0)); c.k(11, sp1=V(-7, 0, 0)); c.k(20, sp1=V(-7, 0, 0))
    c.k(10, rfoot=rfP); c.k(11, rfoot=add(rfP, V(0, 0.01, 0.03))); c.k(12, rfoot=(rfP, 'l')); c.k(10, rfrot=V(0, 0, 0)); c.k(11, rfrot=V(-10, 0, 0)); c.k(12, rfrot=V(0, 0, 0))
    c.k(12, lfoot=lfP); c.k(14, lfoot=add(lfP, V(-0.01, -0.12, 0.10))); c.k(15, lfoot=add(lfP, V(-0.015, -0.16, 0.12)))
    c.k(18, lfoot=(lfP, 'l')); c.k(12, lfrot=V(0, 0, 0)); c.k(15, lfrot=V(-45, 0, 0)); c.k(18, lfrot=V(0, 0, 0))
    c.k(12, lfing=V(62, 70, 52), rfing=V(62, 70, 52)); c.k(19, lfing=V(62, 70, 52), rfing=V(62, 70, 52))
    # 20-26 release: recoils onto the haunches, head tossed up with a snort (22), lick-lips dip at 24
    c.k(20, hip=V(0.03, 0.15, -0.145)); c.k(23, hip=V(0.03, 0.11, -0.13)); c.k(26, hip=V(0.03, 0.09, -0.12))
    c.k(23, hiprot=V(5, 0, 0)); c.k(26, hiprot=V(4, 0, 0))
    c.k(24, waist=V(-20, 0, 0), sp1=V(-6, 0, 0), sp2=V(-2, 0, 0))
    c.k(22, neck=V(14, 0, 0), head=V(48, 0, 0)); c.k(24, neck=V(4, 0, 0), head=V(26, 0, 0)); c.k(26, neck=V(4, 0, 0), head=V(32, 0, 0))
    c.k(22, lclav=V(0, 6, 0), rclav=V(0, -6, 0)); c.k(26, lclav=V(0, 0, 0), rclav=V(0, 0, 0))
    c.k(22, lfing=V(62, 70, 52), rfing=V(62, 70, 52))      # FIX: the grip holds until the hands lift (it opened on the floor: 10 cm of finger drag)
    c.k(22, lhand=lhP, rhand=rhP); c.k(23, lhw=1.0, rhw=1.0); fing(c, 25, "GRIP", "l"); fing(c, 25, "GRIP", "r")
    # 26-36 rise to STALK
    c.pose_at(36, {k: S[k] for k in ("hip", "hiprot", "waist", "sp1", "sp2", "neck", "head", "lhand", "rhand", "lclav", "rclav")})
    c.k(28, lhand=TA(-0.24, 0.30, 0.26), rhand=TA(0.32, 0.26, 0.30)); c.k(31, lhw=0.0, rhw=0.0); c.k(36, lhw=0.0, rhw=0.0)
    fing(c, 29, "LOOSE", "l"); fing(c, 29, "LOOSE", "r"); fing(c, 36, "REST", "l"); fing(c, 36, "REST", "r")
    c.k(36, lfoot=S["lfoot"], rfoot=S["rfoot"])
    c.k(33, lhand=add(S["lhand"], V(0, 0, 0.025)))           # FIX: the L knuckles come down onto the crutch from above (they slid in 2.4 cm)
    addch(c, "rhand", 9, 11, 22, 26, (0, 0, -0.022));   # FIX: the R grip ON the floor (it hovered 4.8 cm, then dipped 1.2 cm under it)
    c.k(8, lhand=TA(-0.27, 0.47, 0.34))
    overlap(c, start_frame=2)
    CONTACTS["bite"] = [("L_Hand", 11, 22), ("R_Hand", 11, 22), ("R_Foot", 7, 10), ("R_Foot", 12, 36), ("L_Foot", 8, 12), ("L_Foot", 18, 36)]
    return c, None, "stalk"

# =====================================================================================================
@clip
def rage_scream():
    c = Clip("rage_scream", 100, "stalk")
    EVENTS["rage_scream"] = {"pant1": 4, "pant2": 10, "scream": 26, "peak": 40, "squeal": 52, "slam": 80, "snort": 92}
    c.pose_at(0, S)
    # 0-14 anticipation: sink, arms in, fists, two panting heaves
    c.k(4, hip=V(0.03, 0.02, -0.065)); c.k(7, hip=V(0.03, 0.02, -0.07)); c.k(10, hip=V(0.03, 0.02, -0.075)); c.k(14, hip=V(0.03, 0.02, -0.085))
    c.k(14, waist=V(-16, 0, 0), sp1=V(-8, 0, 0), sp2=V(-6, 0, 0)); c.k(14, neck=V(-8, 0, 0), head=V(4, 0, 0))
    for f in (4, 10):
        c.k(f - 2, lclav=V(0, 0, 0), rclav=V(0, 0, 0)); c.k(f, lclav=V(0, 7, 4), rclav=V(0, -7, -4)); c.k(f + 3, lclav=V(0, 0, 0), rclav=V(0, 0, 0))
    c.k(2, sp2=S["sp2"]); c.k(4, sp2=V(1, 0, 0)); c.k(7, sp2=V(-5, 0, 0)); c.k(10, sp2=V(-1, 0, 0))
    c.k(3, rhand=add(S["rhand"], V(0, 0, 0.03)))          # FIX: the hanging R hand rises before its fingers curl (they brushed the floor: 8 cm)
    c.k(14, lhand=TA(-0.31, 0.14, 0.34), rhand=V(0.22, 0.10, 0.34));   # FIX: L fist clear of the L knee (L hand into the shin 10-17) c.k(14, lhpole=V(-0.35, -0.3, 0.5), rhpole=V(0.35, -0.3, 0.5))
    fing(c, 5, "GRIP", "l"); fing(c, 5, "GRIP", "r"); fing(c, 12, "FIST", "l"); fing(c, 12, "FIST", "r")
    c.k(14, lhoff=V(-20, 0, 0), rhoff=V(-20, 0, 0))
    # 14-30 rear up like a man: REAR (feet re-plant: R 16-20, L 21-24), chest opens, arms thrown wide, palms SPLAY
    c.k(26, hip=V(0.03, -0.01, 0.065)); c.k(30, hip=V(0.03, 0.0, 0.06))
    c.k(25, waist=V(28, 0, 0), sp1=V(11, 0, 0), sp2=V(6, 0, 0)); c.k(30, waist=V(26, 0, 0), sp1=V(10, 0, 0), sp2=V(4, 0, 0))
    c.k(22, neck=V(2, 0, 0), head=V(12, 0, 0)); c.k(30, neck=V(2, 0, 0), head=V(10, 0, 0))       # v3: was 20 / 6+28
    c.k(22, lhand=V(-0.40, 0.12, 0.62), rhand=V(0.44, 0.06, 0.62)); c.k(28, lhand=V(-0.49, 0.16, 0.74), rhand=V(0.54, 0.12, 0.74))
    c.k(30, lhand=RR["lhand"], rhand=RR["rhand"]); c.k(24, lhpole=RR["lhpole"], rhpole=RR["rhpole"])
    c.k(22, lhoff=V(10, 0, 0), rhoff=V(10, 0, 0)); c.k(30, lhoff=V(25, 0, 0), rhoff=V(25, 0, 0))
    fing(c, 20, "PALM", "l"); fing(c, 20, "PALM", "r"); fing(c, 26, "SPLAY", "l"); fing(c, 26, "SPLAY", "r")
    lf0, rf0 = S["lfoot"], S["rfoot"]; lfR, rfR = RR["lfoot"], RR["rfoot"]
    c.k(0, rfoot=rf0); c.k(16, rfoot=rf0); c.k(18, rfoot=add(rf0, V(0, 0.02, 0.035))); c.k(20, rfoot=rfR)
    c.k(16, rfrot=V(0, 0, 0)); c.k(18, rfrot=V(-12, 0, 0)); c.k(20, rfrot=V(0, 0, 0))
    c.k(0, lfoot=lf0); c.k(21, lfoot=lf0); c.k(22, lfoot=add(lf0, V(-0.005, 0.01, 0.03))); c.k(24, lfoot=add(lfR, V(-0.01, 0.0, 0)))
    c.k(21, lfrot=V(0, 0, 0)); c.k(22, lfrot=V(-10, 0, 0)); c.k(24, lfrot=V(0, 0, 0))
    # 30-50 the roar: head thrown back past REAR at 40 and held; chest heaving; tremor; fists at 46-48
    c.k(36, neck=V(4, 0, 0), head=V(16, 0, 0)); c.k(40, neck=V(5, 0, 0), head=V(20, 0, 0)); c.k(48, neck=V(5, 0, 0), head=V(18, 0, 0))   # v3: -25 deg
    c.k(40, waist=V(30, 0, 0), sp1=V(13, 0, 0), sp2=V(8, 0, 0)); c.k(44, sp2=V(5, 0, 0)); c.k(48, waist=V(28, 0, 0), sp1=V(12, 0, 0), sp2=V(8, 0, 0))
    c.k(34, hip=V(0.03, -0.01, 0.065)); c.k(40, hip=V(0.03, -0.015, 0.07)); c.k(48, hip=V(0.03, -0.01, 0.065))
    c.k(36, lhand=V(-0.47, 0.14, 0.76), rhand=V(0.52, 0.10, 0.76)); c.k(46, lhand=V(-0.46, 0.14, 0.74), rhand=V(0.50, 0.10, 0.74))
    c.k(36, lclav=V(0, 10, -6), rclav=V(0, -10, 6)); c.k(44, lclav=V(0, 6, -4), rclav=V(0, -6, 4)); c.k(48, lclav=V(0, 10, -5), rclav=V(0, -10, 5))
    fing(c, 44, "SPLAY", "l"); fing(c, 44, "SPLAY", "r"); fing(c, 47, "FIST", "l"); fing(c, 47, "FIST", "r")
    for chn, comp, amp, ph in (("sp1", 0, 1.2, 0.0), ("sp2", 1, 1.0, 1.3), ("lclav", 2, 1.5, 0.5), ("rclav", 2, 1.5, 2.0), ("neck", 1, 1.2, 0.9)):
        tremor(c, chn, comp, 30, 50, amp, 4.0, ph)
    # 52 squeal: head snaps forward to level, jerks side to side; hackles; arms beat down in front of the chest
    c.k(50, neck=V(5, 0, 0), head=V(17, 0, 0)); c.k(53, neck=V(-6, 0, 0), head=V(8, 0, 0))
    c.k(55, neck=V(-6, 0, 14), head=V(8, 4, 4)); c.k(58, neck=V(-6, 0, -14), head=V(8, -4, -4)); c.k(61, neck=V(-6, 0, 12), head=V(8, 3, 3))
    c.k(64, neck=V(-10, 0, 0), head=V(4, 0, 0))
    c.k(50, waist=V(27, 0, 0), sp1=V(12, 0, 0), sp2=V(8, 0, 0)); c.k(54, waist=V(20, 0, 0), sp1=V(8, 0, 0), sp2=V(-2, 0, 0))
    c.k(53, lclav=V(0, 14, -12), rclav=V(0, -14, 12)); c.k(60, lclav=V(0, 4, -4), rclav=V(0, -4, 4))
    c.k(52, lhand=V(-0.43, 0.15, 0.75), rhand=V(0.47, 0.10, 0.76)); c.k(56, lhand=V(-0.12, 0.30, 0.66), rhand=TA(0.31, 0.20, 0.66))
    c.k(60, lhand=(V(-0.18, 0.30, 0.42), 'l'), rhand=(TA(0.33, 0.22, 0.44), 'l')); c.k(54, lhpole=V(-0.4, -0.3, 0.6), rhpole=V(0.4, -0.3, 0.6))
    c.k(54, lhoff=V(0, 0, 0), rhoff=V(0, 0, 0))
    c.k(52, hip=V(0.03, -0.005, 0.06)); c.k(60, hip=V(0.03, 0.01, 0.035))
    # 60-70 hunches over, still upright, shaking; heave at 64
    c.k(66, waist=V(4, 0, 0), sp1=V(2, 0, 0), sp2=V(-4, 0, 0)); c.k(70, waist=V(-2, 0, 0), sp1=V(0, 0, 0), sp2=V(-6, 0, 0))
    c.k(61, lclav=V(0, 0, 0), rclav=V(0, 0, 0)); c.k(64, lclav=V(0, 7, -3), rclav=V(0, -7, 3)); c.k(68, lclav=V(0, 0, 0), rclav=V(0, 0, 0))   # FIX: slower heave (L forearm popped 14 deg)
    c.k(66, lhand=V(-0.20, 0.28, 0.46), rhand=TA(0.33, 0.22, 0.44)); c.k(70, lhand=V(-0.24, 0.32, 0.45), rhand=TA(0.35, 0.26, 0.44))   # FIX: higher (the L arm hung straight: elbow flip 66-67)
    c.k(70, hip=V(0.03, 0.03, 0.0))
    for chn, comp, amp, ph in (("sp2", 1, 1.4, 0.0), ("neck", 2, 2.0, 1.0)): tremor(c, chn, comp, 60, 72, amp, 4.0, ph)
    # 70-80 falls forward; PALM slam at 80 (linear into the impact), 3 f settle
    # FIX (clip pass 2): the R hand keys 56-88 in the TRUE frame (TA): the slam at (0.21, 0.21) was at true (0.08, 0.29), under the
    # falling head (R arm through the mane, cheek and ear 67-100); now the R palm slams out at true (0.31, 0.24)
    lhS = V(-0.27, 0.28, HZ["PALM_l"]); rhS = TA(0.35, 0.22, HZ["PALM_r"])
    c.k(76, lhand=V(-0.27, 0.34, 0.22), rhand=TA(0.39, 0.27, 0.25)); c.k(80, lhand=(lhS, 'l'), rhand=(rhS, 'l'))
    c.k(70, lhpole=V(-0.4, -0.3, 0.6), rhpole=V(0.4, -0.3, 0.6)); c.k(80, lhpole=F["lhpole"], rhpole=F["rhpole"])
    c.k(72, lhw=0.0, rhw=0.0); c.k(78, lhw=1.0, rhw=1.0); c.k(0, lhori=PALM_DOWN_L, rhori=PALM_DOWN_R)
    fing(c, 64, "FIST", "l"); fing(c, 64, "FIST", "r"); fing(c, 76, "SPLAY", "l"); fing(c, 76, "SPLAY", "r"); fing(c, 80, "PALM", "l"); fing(c, 80, "PALM", "r")
    c.k(80, hip=(V(0.03, 0.05, -0.14), 'l')); c.k(82, hip=V(0.03, 0.05, -0.155)); c.k(85, hip=V(0.03, 0.045, -0.138))
    c.k(80, waist=(V(-30, 0, 0), 'l'), sp1=(V(-12, 0, 0), 'l'), sp2=(V(-8, 0, 0), 'l'))
    c.k(82, waist=V(-32, 0, 0), sp1=V(-13, 0, 0), sp2=V(-10, 0, 0)); c.k(86, waist=V(-29, 0, 0), sp1=V(-12, 0, 0), sp2=V(-8, 0, 0))
    c.k(76, neck=V(-6, 0, 0), head=V(14, 0, 0)); c.k(80, neck=(V(-12, 0, 0), 'l'), head=(V(16, 0, 0), 'l')); c.k(83, neck=V(-2, 0, 0), head=V(30, 0, 0))
    c.k(86, neck=V(-4, 0, 0), head=V(24, 0, 0))
    lfF, rfF = F["lfoot"], F["rfoot"]                         # feet shuffle back while he falls (L 72-76, R 74-78)
    # FIX: the shuffle steps lift clear (5.5 cm, claws pitched 6 deg: at 3.5 cm / 14 deg the claws dragged 18 cm)
    c.k(72, lfoot=add(lfR, V(-0.01, 0, 0))); c.k(74, lfoot=add(lfR, V(-0.01, -0.03, 0.055))); c.k(76, lfoot=lfF)
    c.k(72, lfrot=V(0, 0, 0)); c.k(74, lfrot=V(-6, 0, 0)); c.k(76, lfrot=V(0, 0, 0))
    c.k(74, rfoot=rfR); c.k(76, rfoot=add(rfR, V(0, -0.03, 0.055))); c.k(78, rfoot=rfF)
    c.k(74, rfrot=V(0, 0, 0)); c.k(76, rfrot=V(-6, 0, 0)); c.k(78, rfrot=V(0, 0, 0))
    # 80-100 settle into FOURS exactly; snort at 92; breathing heave; hands roll up from flat palms to the FOURS claws
    c.k(88, lhand=lhS, rhand=rhS); c.k(88, lhw=1.0, rhw=1.0); fing(c, 88, "PALM", "l"); fing(c, 88, "PALM", "r")
    c.k(91, lhand=add(F["lhand"], V(0.0, 0.0, -0.005)), rhand=add(F["rhand"], V(0.0, 0.0, -0.005))); c.k(91, lhw=1.0, rhw=1.0)
    c.k(90, lhl=0.0, rhl=0.0); c.k(95, lhl=1.0, rhl=1.0); c.k(97, lhl=1.0, rhl=1.0); c.k(100, lhl=1.0, rhl=1.0)   # FIX: held (= the FOURS hand orientation of frame 100; letting go rolled the planted L hand 3.4 cm)
    fing(c, 92, "LOOSE", "l"); fing(c, 92, "LOOSE", "r")
    c.k(95, lhw=0.0, rhw=0.0); c.k(94, rhand=add(F["rhand"], V(0, 0, 0.03))); c.k(97, lhand=F["lhand"], rhand=F["rhand"])
    c.k(95, lhand=add(F["lhand"], V(0, 0, 0.015)))
    fing(c, 95, "REST", "l"); fing(c, 98, "REST", "r")      # FIX: the L fingers settle before the hand plants (they dragged 3.4 cm)
    c.k(90, neck=V(-4, 0, 0), head=V(24, 0, 0)); c.k(92, neck=V(-2, 0, 0), head=V(34, 0, 0)); c.k(94, neck=V(-4, 0, 0), head=V(24, 0, 0))
    c.k(89, lclav=V(0, 0, 0), rclav=V(0, 0, 0)); c.k(91, lclav=V(0, 5, 0), rclav=V(0, -5, 0)); c.k(94, lclav=V(0, 0, 0), rclav=V(0, 0, 0))
    c.k(88, hip=V(0.03, 0.045, -0.145)); c.k(92, hip=V(0.03, 0.043, -0.13))
    c.pose_at(100, {k: F[k] for k in mpb.CH})
    overlap(c)
    addch(c, "neck", 72, 78, 90, 99, (10, 0, 0)); addch(c, "head", 72, 78, 90, 99, (-10, 0, 0))   # FIX: the head stays up over the slam (mane on the R arm)
    shift(c, "rhand", 88, 91, 95, 100, (0.06, -0.02, 0))   # FIX: the R hand rolls up into the FOURS claws 6 cm further out (fingers into the hanging hair)
    CONTACTS["rage_scream"] = [("R_Foot", 0, 16), ("R_Foot", 20, 74), ("R_Foot", 78, 100), ("L_Foot", 0, 21), ("L_Foot", 24, 72),
                               ("L_Foot", 76, 100), ("L_Hand", 80, 88), ("R_Hand", 80, 88)]
    return c, "stalk", "fours"

# =====================================================================================================
# RETIRED (2026-12-13): death v4 is built by build_anim_c.py; this v3 is kept for reference and no longer exported.
def death():
    c = Clip("death", 135, "stalk")
    EVENTS["death"] = {"hit": 0, "choke": 14, "knees": 56, "palm": 66, "body": 98, "kick1": 104, "kick2": 110, "kick3": 118, "last_breath": 126}
    c.pose_at(0, S)
    lf0, rf0 = S["lfoot"], S["rfoot"]
    # 0-12 lethal hit: rears back 30 % toward REAR, arms flung up/out, R foot steps back at 8
    c.k(3, hip=(V(0.03, 0.0, -0.01), 'l')); c.k(8, hip=V(0.03, -0.04, 0.0)); c.k(12, hip=V(0.025, -0.05, -0.01))
    c.k(3, waist=(V(4, 0, 0), 'l'), sp1=(V(2, 0, 0), 'l'), sp2=(V(4, 0, 0), 'l')); c.k(8, waist=V(8, 0, 0), sp1=V(4, 0, 0), sp2=V(6, 0, 0))
    c.k(3, neck=(V(14, 0, 0), 'l'), head=(V(34, 0, 0), 'l')); c.k(7, neck=V(18, 0, 0), head=V(40, 0, 0))
    c.k(4, lhand=V(-0.44, 0.06, 0.55), rhand=V(0.46, 0.0, 0.58)); c.k(8, lhand=V(-0.48, 0.02, 0.64), rhand=V(0.50, -0.02, 0.66))
    c.k(4, lhpole=V(-0.2, -0.5, 0.4), rhpole=V(0.2, -0.5, 0.4)); c.k(4, lhoff=V(30, 0, 0), rhoff=V(30, 0, 0))
    fing(c, 3, "SPLAY", "l"); fing(c, 3, "SPLAY", "r")
    rf1 = V(0.11, -0.33, 0.131)
    c.k(3, rfoot=rf0); c.k(5, rfoot=V(0.10, -0.29, 0.17)); c.k(8, rfoot=rf1); c.k(3, rfrot=V(0, 0, 0)); c.k(5, rfrot=V(-15, 0, 0)); c.k(8, rfrot=V(0, 0, 0))
    # 12-40 clutches throat/chest (GRIP), choking; staggers back/sideways (L 22, R 32), knees going soft, head lolling
    c.k(16, lhand=V(-0.02, 0.22, 0.66), rhand=V(0.20, 0.18, 0.66)); c.k(16, lhpole=V(-0.35, -0.25, 0.45), rhpole=V(0.35, -0.25, 0.45))
    c.k(16, lhoff=V(-35, 0, 0), rhoff=V(-35, 0, 0)); fing(c, 14, "GRIP", "l"); fing(c, 14, "GRIP", "r")
    c.k(16, waist=V(-2, 0, 0), sp1=V(-2, 0, 0), sp2=V(-6, 0, 0)); c.k(16, neck=V(10, 0, 0), head=V(30, 0, 0))
    c.k(20, neck=V(6, 14, 4), head=V(20, 10, 0)); c.k(28, neck=V(2, -14, -6), head=V(14, -10, 0)); c.k(36, neck=V(0, 12, 4), head=V(8, 8, 0))
    c.k(18, hip=V(0.02, -0.07, -0.03)); c.k(24, hip=V(0.0, -0.10, -0.05)); c.k(32, hip=V(0.0, -0.15, -0.08)); c.k(38, hip=V(0.0, -0.16, -0.10))
    c.k(20, hiprot=V(0, 2, 0)); c.k(28, hiprot=V(0, -3, -6)); c.k(36, hiprot=V(0, 3, -8))
    lf1 = V(-0.22, -0.25, 0.131); rf2 = V(0.06, -0.40, 0.131)
    c.k(18, lfoot=lf0); c.k(20, lfoot=V(-0.20, -0.18, 0.17)); c.k(22, lfoot=lf1); c.k(18, lfrot=V(0, 0, 0)); c.k(20, lfrot=V(-12, 0, 0)); c.k(22, lfrot=V(0, 0, 0))
    c.k(28, rfoot=rf1); c.k(30, rfoot=V(0.09, -0.37, 0.17)); c.k(32, rfoot=rf2); c.k(28, rfrot=V(0, 0, 0)); c.k(30, rfrot=V(-12, 0, 0)); c.k(32, rfrot=V(0, 0, 0))
    c.k(24, lhand=V(-0.04, 0.20, 0.62), rhand=V(0.18, 0.17, 0.64)); c.k(34, lhand=V(-0.03, 0.20, 0.58), rhand=V(0.19, 0.18, 0.60))
    # 40-56 legs buckle: drops to his knees (knee contact 56), kneels upright like a man, arms dropping
    KN = V(-0.01, -0.21, -0.20)                                # kneeling hip (delta); knees ~0.00-0.01 u above the floor
    c.k(44, hip=V(0.0, -0.18, -0.13)); c.k(52, hip=add(KN, V(0, 0.005, 0.02))); c.k(56, hip=(add(KN, V(0, 0, -0.008)), 'l')); c.k(59, hip=add(KN, V(0, 0, 0.004))); c.k(62, hip=KN)
    c.k(44, hiprot=V(0, 2, -6)); c.k(56, hiprot=V(4, 3, -4))
    c.k(46, waist=V(-6, 0, 0), sp1=V(-2, 0, 0), sp2=V(-4, 0, 0)); c.k(56, waist=V(16, 0, 0), sp1=V(5, 0, 0), sp2=V(-2, 0, 0)); c.k(59, waist=V(13, 0, 0))
    c.k(46, neck=V(-6, -10, 0), head=V(4, -6, 0)); c.k(56, neck=V(-26, 8, 0), head=V(-6, 8, 0)); c.k(59, neck=V(-22, 6, 0), head=V(-2, 6, 0))
    c.k(42, lhand=V(-0.10, 0.10, 0.52), rhand=V(0.22, 0.08, 0.52)); c.k(50, lhand=V(-0.28, -0.12, 0.34), rhand=V(0.34, -0.14, 0.34))
    c.k(58, lhand=V(-0.30, -0.24, 0.27), rhand=V(0.36, -0.26, 0.28))
    c.k(50, lhoff=V(0, 0, 0), rhoff=V(0, 0, 0)); fing(c, 48, "LOOSE", "l"); fing(c, 48, "LOOSE", "r")
    c.k(50, lhpole=V(-0.3, -0.5, 0.6), rhpole=V(0.3, -0.5, 0.6))
    lfK = V(-0.17, -0.60, 0.085); rfK = V(0.10, -0.62, 0.085)            # kneeling: insteps flat behind the knees
    c.k(40, lfoot=lf1, rfoot=rf2); c.k(46, lfoot=V(-0.18, -0.36, 0.215), rfoot=V(0.08, -0.44, 0.19)); c.k(51, lfoot=V(-0.175, -0.52, 0.18), rfoot=V(0.09, -0.56, 0.16)); c.k(56, lfoot=lfK, rfoot=rfK)
    c.k(40, lfrot=V(0, 0, 0), rfrot=V(0, 0, 0)); c.k(46, lfrot=V(-40, 0, 0), rfrot=V(-40, 0, 0)); c.k(51, lfrot=V(-100, 0, 0), rfrot=V(-100, 0, 0)); c.k(56, lfrot=V(-125, 0, 0), rfrot=V(-125, 0, 0))
    c.k(40, lfpole=S["lfpole"], rfpole=S["rfpole"]); c.k(56, lfpole=V(-0.05, 0.6, 0.05), rfpole=V(0.05, 0.6, 0.05))
    # 56-66 sways; right hand goes down and plants PALM at 66; 66-84 the propping arm trembles; head lifts once (72-78)
    c.k(62, hiprot=V(2, 6, -4)); c.k(66, hiprot=V(-4, 8, -6)); c.k(76, hiprot=V(-4, 9, -6)); c.k(84, hiprot=V(-6, 11, -7))
    rhP = V(0.36, -0.08, HZ["PALM_r"])
    c.k(62, rhand=V(0.38, -0.14, 0.25)); c.k(66, rhand=(rhP, 'l')); c.k(62, rhw=0.0); c.k(65, rhw=1.0); c.k(0, rhori=V(0, 0, -20))
    c.k(62, rhpole=V(0.3, -0.5, 0.6)); c.k(66, rhpole=V(0.35, -0.3, 0.7))
    fing(c, 60, "LOOSE", "r"); fing(c, 63, "SPLAY", "r"); fing(c, 66, "PALM", "r"); fing(c, 86, "PALM", "r")
    c.k(66, waist=V(4, 6, 0), sp1=V(0, 3, 0), sp2=V(-4, 0, 0)); c.k(66, hip=add(KN, V(0.025, 0.0, -0.01)))
    c.k(66, neck=V(-30, 0, 0), head=V(-8, 0, 0)); c.k(72, neck=V(-26, 0, 0), head=V(-6, 0, 0)); c.k(76, neck=V(-6, 0, 0), head=V(14, 0, 0))
    c.k(78, neck=V(-8, 0, 0), head=V(12, 0, 0)); c.k(84, neck=V(-30, 4, 0), head=V(-8, 0, 0))
    c.k(66, lhand=V(-0.31, -0.22, 0.24)); c.k(80, lhand=V(-0.32, -0.22, 0.22))
    tremor(c, "rhpole", 0, 66, 86, 0.08, 4.0); tremor(c, "rclav", 1, 66, 86, 1.5, 4.0, 1.0); tremor(c, "sp2", 1, 68, 86, 0.8, 4.0, 0.3)
    c.k(82, hip=add(KN, V(0.04, 0.0, -0.02))); c.k(82, waist=V(0, 8, 0))
    # 84-98 the arm gives out: topples onto his left side and forward; body impact at 98 (linear in), bounce-settle
    LY = V(-0.10, 0.02, -0.43)                                  # lying hip (delta); ground-fixed afterwards
    LR = V(-6, -80, -38)                                        # lying body: roll onto the left side, turned to face forward-left
    c.k(86, rhand=rhP); c.k(88, rhand=V(0.38, -0.04, 0.17)); c.k(86, rhw=1.0); c.k(90, rhw=0.0)
    # v3: the topple paced like a fall (it starts slow at 86 and accelerates into the impact at 98), bounce 100-104
    def kl(t): return tuple(a + (b - a) * t for a, b in zip(KN, LY))
    c.k(88, hip=add(KN, V(0.03, 0.01, -0.012))); c.k(91, hip=add(kl(0.12), V(0.02, 0.02, 0))); c.k(94, hip=add(kl(0.40), V(0.01, 0.02, 0)))
    c.k(96, hip=add(kl(0.70), V(0.005, 0.02, 0))); c.k(98, hip=(LY, 'l')); c.k(100, hip=add(LY, V(0, 0, 0.022))); c.k(102, hip=add(LY, V(0, 0, -0.004))); c.k(104, hip=LY)
    c.k(88, hiprot=V(-8, 6, -8)); c.k(91, hiprot=V(-9, -8, -11)); c.k(94, hiprot=V(-9, -32, -20)); c.k(96, hiprot=V(-8, -56, -29))
    c.k(98, hiprot=(LR, 'l')); c.k(100, hiprot=add(LR, V(0, 6, 0))); c.k(102, hiprot=add(LR, V(0, -1, 0))); c.k(104, hiprot=LR)
    c.k(90, waist=V(-6, 0, 0), sp1=V(-4, 0, 0), sp2=V(-6, 0, 0)); c.k(98, waist=(V(-14, 0, 0), 'l'), sp1=(V(-6, 0, 0), 'l'), sp2=(V(-4, 0, 0), 'l'))
    c.k(100, waist=V(-11, 0, 0)); c.k(103, waist=V(-14, 0, 0))
    c.k(90, neck=V(-14, 0, 0), head=V(0, 0, 0)); c.k(98, neck=(V(-4, 6, 0), 'l'), head=(V(6, 4, 0), 'l')); c.k(100, neck=V(4, 10, 0), head=V(14, 6, 0)); c.k(103, neck=V(-4, 6, 0), head=V(6, 4, 0))
    lfL = V(-0.40, -0.30, 0.18); rfL = V(-0.30, -0.42, 0.24)
    c.k(84, lfoot=lfK, rfoot=rfK); c.k(91, lfoot=V(-0.28, -0.50, 0.17)); c.k(98, lfoot=(lfL, 'l'), rfoot=(rfL, 'l'))
    c.k(84, lfrot=V(-125, 0, 0), rfrot=V(-125, 0, 0)); c.k(98, lfrot=V(-60, -70, -30), rfrot=V(-60, -70, -30))
    c.k(84, lfpole=V(-0.05, 0.6, 0.05), rfpole=V(0.05, 0.6, 0.05)); c.k(98, lfpole=V(-0.2, 0.6, 0.1), rfpole=V(0.0, 0.6, 0.5))
    lhL = V(-0.62, 0.30, 0.15); rhL = V(-0.18, 0.18, 0.36)
    c.k(86, lhand=V(-0.32, -0.12, 0.26)); c.k(98, lhand=(lhL, 'l'), rhand=(rhL, 'l')); c.k(90, lhpole=V(-0.3, -0.5, 0.6), rhpole=V(0.3, -0.5, 0.6))
    c.k(98, lhpole=V(-0.1, -0.5, 0.0), rhpole=V(0.1, -0.2, 0.9))
    fing(c, 90, "SPLAY", "r"); fing(c, 98, "LOOSE", "r"); fing(c, 90, "LOOSE", "l"); fing(c, 98, "LOOSE", "l")
    # 98-124 convulsions: hog death kicks (104, 110, 118, decaying), R fingers spasm 106-116, head jerk at 108
    for f, amp in ((104, 1.0), (110, 0.8), (118, 0.62)):      # v3: kicks of 0.4-0.7 m (were 0.13-0.2), fast out, slower back
        c.k(f - 2, rfoot=rfL, lfoot=lfL); c.k(f, rfoot=add(rfL, V(-0.04 * amp, -0.30 * amp, 0.10 * amp)), lfoot=add(lfL, V(-0.02 * amp, -0.22 * amp, 0.04 * amp)))
        c.k(f + 3, rfoot=rfL, lfoot=lfL)
    for f, sh in ((106, "GRIP"), (108, "SPLAY"), (110, "GRIP"), (112, "SPLAY"), (114, "GRIP"), (116, "LOOSE")): fing(c, f, sh, "r")
    c.k(106, neck=V(-4, 6, 0), head=V(6, 4, 0)); c.k(108, neck=V(6, 8, 6), head=V(14, 6, 0)); c.k(111, neck=V(-4, 6, 0), head=V(6, 4, 0))
    # 124-135 last breath (heave peaks 126), release, sink; the right arm slides off the body and goes limp at 130
    c.k(122, sp1=V(-6, 0, 0), sp2=V(-4, 0, 0)); c.k(126, sp1=V(-2, 0, 0), sp2=V(0, 0, 0)); c.k(132, sp1=V(-7, 0, 0), sp2=V(-5, 0, 0))
    c.k(122, lclav=V(0, 0, 0), rclav=V(0, 0, 0)); c.k(126, lclav=V(0, 5, 0), rclav=V(0, -6, 0)); c.k(132, lclav=V(0, 0, 0), rclav=V(0, 0, 0))
    c.k(124, hip=LY); c.k(126, hip=add(LY, V(0, 0, 0.006))); c.k(133, hip=add(LY, V(0, 0, -0.01))); c.k(135, hip=add(LY, V(0, 0, -0.01)))
    c.k(126, rhand=rhL); c.k(130, rhand=V(-0.10, 0.36, 0.11)); c.k(135, rhand=V(-0.10, 0.37, 0.105)); c.k(126, rhw=0.0); c.k(130, rhw=1.0); c.k(98, rhori=V(0, 0, -20)); c.k(129, rhori=V(0, -20, 40)); c.k(126, rhpole=V(0.1, -0.2, 0.9)); c.k(130, rhpole=V(0.1, 0.0, 0.9))
    fing(c, 126, "LOOSE", "r"); fing(c, 132, "REST", "r")
    overlap(c, start_frame=1)
    CONTACTS["death"] = [("L_Foot", 0, 18), ("R_Foot", 8, 28), ("L_Foot", 22, 40), ("R_Foot", 32, 40), ("R_Hand", 66, 86),
                         ("L_Foot", 56, 84), ("R_Foot", 56, 84)]
    GROUND["death"] = (98, 135, ("body", "head", "L_calf", "R_calf"))      # v3: from the impact (95 is mid-fall now)
    return c, "stalk", None

# =====================================================================================================
@clip
def spawn_emerge():
    c = Clip("spawn_emerge", 75, "fours"); EVENTS["spawn_emerge"] = {"sniff1": 14, "sniff2": 17, "sniff3": 20, "tilt": 30, "grunt": 50, "fists": 56}
    c.pose_at(0, F, neck=V(-34, 0, 0), head=V(0, 0, 0))
    c.k(0, lhl=1.0, rhl=1.0); c.k(39, rhl=1.0); c.k(42, rhl=0.0); c.k(44, lhl=1.0); c.k(47, lhl=0.0)
    # 0-12 rooting nudges: snout sweeps +-10 deg along the floor with little shoves of the shoulders
    for f, y in ((3, 10), (7, -10), (11, 8)):
        c.k(f, neck=V(-34, 0, y), head=V(-2, 0, 0), hip=add(F["hip"], V(0, 0.01, -0.005)))
        c.k(f + 2, neck=V(-31, 0, y * 0.7), head=V(3, 0, 0), hip=F["hip"])
    # 14-20 head lifts, three sniffs
    c.k(13, neck=V(-10, 0, 0), head=V(14, 0, 0))
    for f in (14, 17, 20):
        c.k(f, neck=V(4, 0, 0), head=V(38, 0, 0)); c.k(f + 1, neck=V(2, 0, 0), head=V(31, 0, 0))
    c.k(14, lclav=V(0, 0, 0), rclav=V(0, 0, 0)); c.k(15, lclav=V(0, 3, 0), rclav=V(0, -3, 0)); c.k(18, lclav=V(0, 3, 0), rclav=V(0, -3, 0)); c.k(22, lclav=V(0, 0, 0), rclav=V(0, 0, 0))
    # 22-30 freeze, then a slow human head tilt (roll 15) at 30, held 30-38
    c.k(22, neck=V(2, 0, 0), head=V(32, 0, 0)); c.k(25, neck=V(2, 0, 0), head=V(32, 0, 0))
    c.k(30, neck=V(0, 13, 8), head=V(30, 22, 0)); c.k(38, neck=V(0, 14, 8), head=V(30, 23, 0))
    # 38-56 rises to STALK, one hand at a time: R hand lifts at 40, L hand walks back to its knuckle crutch at 50
    c.k(38, hip=F["hip"], waist=F["waist"], sp1=F["sp1"], sp2=F["sp2"])
    c.k(48, hip=V(0.03, 0.035, -0.07), waist=V(-18, 0, 0), sp1=V(-8, 0, 0), sp2=V(-5, 0, 0)); c.k(56, hip=V(0.03, 0.03, -0.035), waist=V(-11, 0, 0), sp1=V(-5, 0, 0), sp2=V(-3, 0, 0))
    c.k(60, hip=S["hip"], waist=S["waist"], sp1=S["sp1"], sp2=S["sp2"])
    c.k(44, neck=V(-2, 4, 4), head=V(20, 6, 0)); c.k(48, neck=V(0, 0, 0), head=V(12, 0, 0))
    c.k(39, rhand=F["rhand"]); c.k(40, rhand=add(F["rhand"], V(0, 0, 0.01))); c.k(46, rhand=V(0.27, 0.10, 0.34)); c.k(52, rhand=S["rhand"])
    # FIX: the L hand stays up until the body has nearly risen (it landed at 50 and the rising body rolled the knuckles 20 cm)
    c.k(44, lhand=F["lhand"]); c.k(47, lhand=V(-0.255, 0.18, 0.26)); c.k(53, lhand=add(S["lhand"], V(-0.01, 0.0, 0.05)))
    c.k(59, lhand=add(S["lhand"], V(0, 0, 0.006))); c.k(62, lhand=S["lhand"])
    fing(c, 40, "REST", "r"); fing(c, 44, "LOOSE", "r"); fing(c, 52, "REST", "r"); fing(c, 44, "REST", "l"); fing(c, 47, "LOOSE", "l"); fing(c, 53, "LOOSE", "l"); fing(c, 59, "REST", "l")
    lfF, rfF = F["lfoot"], F["rfoot"]
    c.k(44, lfoot=lfF); c.k(46, lfoot=add(lfF, V(-0.005, 0.03, 0.03))); c.k(48, lfoot=S["lfoot"])
    c.k(44, lfrot=V(0, 0, 0)); c.k(46, lfrot=V(-10, 0, 0)); c.k(48, lfrot=V(0, 0, 0))
    c.k(47, rfoot=rfF); c.k(49, rfoot=add(rfF, V(0, 0.01, 0.025))); c.k(51, rfoot=S["rfoot"])
    c.k(47, rfrot=V(0, 0, 0)); c.k(49, rfrot=V(-8, 0, 0)); c.k(51, rfrot=V(0, 0, 0))
    # 50-60 hackles roll + neck crack (+-12), both fists at 56, then the hands hang open
    c.k(50, lclav=V(0, 0, 0), rclav=V(0, 0, 0)); c.k(53, lclav=V(0, 7, -5), rclav=V(0, -6, 5)); c.k(57, lclav=V(0, 2, 3), rclav=V(0, -2, -3)); c.k(61, lclav=V(0, 0, 0), rclav=V(0, 0, 0))
    c.k(51, neck=V(0, 0, 0), head=V(12, 0, 0)); c.k(53, neck=V(-2, 12, 0), head=V(10, 8, 0)); c.k(56, neck=V(-2, -12, 0), head=V(10, -8, 0))
    c.k(58, neck=V(0, 0, 0), head=V(12, 0, 0))
    # FIX: only the free R hand makes the fist (the L knuckle crutch closing on the floor dragged its fingers 13 cm); the R hand
    # hangs 4 cm higher while it opens again so the uncurling fingers clear the floor (they brushed it: 10 cm)
    fing(c, 53, "REST", "r"); fing(c, 56, "FIST", "r"); fing(c, 59, "FIST", "r"); fing(c, 64, "LOOSE", "r"); fing(c, 70, "REST", "r")
    c.k(56, rhand=add(S["rhand"], V(0, 0, 0.02))); c.k(60, rhand=add(S["rhand"], V(0, 0, 0.04))); c.k(69, rhand=add(S["rhand"], V(0, 0, 0.04)))
    c.k(62, neck=V(0, 0, 0), head=S["head"])
    c.pose_at(75, {k: S[k] for k in mpb.CH})
    shift(c, "rhand", -1, 0, 38, 46, (0.15, -0.08, 0))   # FIX: the rooting head (neck -34) sat on the R hand 0-45: the hand props further out
    overlap(c, start_frame=1, ramp=8)
    CONTACTS["spawn_emerge"] = [("L_Foot", 0, 44), ("L_Foot", 48, 75), ("R_Foot", 0, 47), ("R_Foot", 51, 75), ("L_Hand", 0, 44), ("L_Hand", 62, 75), ("R_Hand", 0, 39)]
    return c, None, "stalk"      # FIX: no exact FOURS frame 0 (spawn is never blended into; the exact frame popped the rooting head 60 deg)

ANIM_A = os.path.join(OUT, "manpig_anim_a.glb")   # build_anim_a.py first, same out dir
MATCH = {}
def sample_anim_a(clip_name, frame):
    """local pose of ANIM-A's clip at a frame (same rig, same bone names), or None if ANIM-A's GLB is not there yet"""
    if not os.path.exists(ANIM_A): return None
    before = set(bpy.data.objects); acts_before = set(bpy.data.actions)
    bpy.ops.import_scene.gltf(filepath=ANIM_A)
    new_objs = [o for o in bpy.data.objects if o not in before]; act = bpy.data.actions.get(clip_name)
    out = None
    if act is not None:
        C.reset(); C.arm.animation_data.action = act
        if hasattr(C.arm.animation_data, "action_slot") and len(act.slots): C.arm.animation_data.action_slot = act.slots[0]
        bpy.context.scene.frame_set(frame)
        out = {pb.name: (pb.rotation_quaternion.copy(), pb.location.copy()) for pb in C.P}
        C.arm.animation_data.action = None; C.reset()
    for o in new_objs: bpy.data.objects.remove(o, do_unlink=True)
    for a in list(bpy.data.actions):
        if a not in acts_before: bpy.data.actions.remove(a)
    return out

def blend_in_from(c, ref, nframes=3):
    """bite starts exactly on charge_run frame 8 and eases into the authored motion over the first frames"""
    def fn(i):
        if i >= nframes: return
        t = i / float(nframes); w = 1.0 - t * t * (3 - 2 * t)   # AUDIT: smoothstep (was (1 - t)^2 over 3 f: fingers popped 60-90 deg 0->1)
        for pb in C.P:
            q, l = ref[pb.name]; q0 = pb.rotation_quaternion.copy()
            if q0.dot(q) < 0: q = -q
            pb.rotation_quaternion = q0.slerp(q, w); pb.location = pb.location.lerp(l, w)
        C.upd()
    c.after_pose = fn

# =====================================================================================================
def mesh_regions():
    vg = {g.index: g.name for g in MESH.vertex_groups}
    dom = np.array([vg[max(v.groups, key=lambda g: g.weight).group] if v.groups else "" for v in MESH.data.vertices])
    reg = {}
    for side in "LR":
        reg[side + "_hand"] = np.array([d.startswith(side + "_") and (d.endswith("Hand") or any(f in d for f in mpb.FING)) for d in dom])
        reg[side + "_foot"] = np.array([d in (side + "_Foot", side + "_ToeBase") for d in dom])
        reg[side + "_calf"] = np.array([d in (side + "_Calf",) for d in dom])
    reg["head"] = dom == "Head"
    reg["body"] = np.array([d in ("Pelvis", "Waist", "Spine01", "Spine02", "L_Clavicle", "R_Clavicle", "L_Thigh", "R_Thigh") for d in dom])
    return reg

def summarize(bad):
    out = {}
    for f, r, z in bad:
        o = out.setdefault(r, [f, f, z]); o[1] = f; o[2] = min(o[2], z)
    return out

def check(names):
    MESH.modifiers[0].show_viewport = True
    reg = mesh_regions(); res = {}
    rest = np.array([v.co[:] for v in MESH.data.vertices]); hm = reg["head"]
    SNOUT = int(np.where(hm)[0][np.argmax(rest[hm, 1])])
    scn = bpy.context.scene
    for nm in names:
        act = bpy.data.actions[nm]; C.reset(); C.arm.animation_data.action = act
        if hasattr(C.arm.animation_data, "action_slot") and len(act.slots): C.arm.animation_data.action_slot = act.slots[0]
        n = int(act.frame_range[1])
        heads = {b: [] for b in ("L_Foot", "R_Foot", "L_ToeBase", "R_ToeBase", "L_Hand", "R_Hand", "L_Mid3", "R_Mid3", "L_Index2", "R_Index2", "Hip")}
        minz = []; regmin = {k: [] for k in reg}; twist = []; snout = []; low = []
        for f in range(n + 1):
            scn.frame_set(f)
            dg = bpy.context.evaluated_depsgraph_get(); ev = MESH.evaluated_get(dg); me = ev.to_mesh()
            co = np.empty(len(me.vertices) * 3); me.vertices.foreach_get("co", co); ev.to_mesh_clear(); co = co.reshape(-1, 3)
            rad = float(np.linalg.norm(co[:, :2], axis=1).max())
            minz.append(float(co[:, 2].min())); snout.append([round(float(x), 3) for x in co[SNOUT]])
            for k, m in reg.items(): regmin[k].append(float(co[m, 2].min()))
            if minz[-1] < -0.01:
                worst = min(reg, key=lambda k: co[reg[k], 2].min()); low.append((f, worst, round(minz[-1], 3)))
            for b in heads: heads[b].append(list(C.P[b].head))
            for side in "LR":     # wrist: hand rotation relative to the forearm (rest relation = 0)
                twist.append((f, side, round(math.degrees(C.P[side + "_Hand"].rotation_quaternion.angle), 1),
                              round(math.degrees(C.P[side + "_Hand"].rotation_quaternion.to_euler('XZY').y), 1)))
        # contacts
        slide = []
        for bone, f0, f1 in CONTACTS.get(nm, []):
            keyb = [bone] + ({"L_Foot": ["L_ToeBase"], "R_Foot": ["R_ToeBase"], "L_Hand": ["L_Mid3", "L_Index2"], "R_Hand": ["R_Mid3", "R_Index2"]}[bone])
            per = []
            for b in keyb:
                P = np.array(heads[b][f0:f1 + 1]); d = np.linalg.norm(P - P[0], axis=1).max(); per.append(round(d * 200, 2))
            slide.append((bone, f0, f1, per))           # cm in game (x2 scale): [wrist/ankle, toe/fingertips...]
        bad = low
        res[nm] = {"frames": n, "min_z_u": round(min(minz), 4), "min_z_frame": int(np.argmin(minz)),
                   "frames_below_-0.01u": bad[:20], "below_summary": summarize(bad), "slide_cm": slide,
                   "region_min": {k: round(min(v), 4) for k, v in regmin.items()},
                   "region_min_frame": {k: int(np.argmin(v)) for k, v in regmin.items()},
                   "hip_end": [round(x, 4) for x in heads["Hip"][-1]], "regmin_per_frame": {k: [round(z, 3) for z in v] for k, v in regmin.items()}, "hip_start": [round(x, 4) for x in heads["Hip"][0]],
                   "wrist_max_deg": max(t[2] for t in twist), "wrist_twist_max_deg": max(abs(t[3]) for t in twist), "wrist_worst": max(twist, key=lambda t: t[2]), "minz_per_frame": [round(z, 4) for z in minz], "snout": snout,
                   "head_end": [round(x, 3) for x in C.P["Head"].head], "end_radius_u": round(rad, 3)}
        res[nm]["ik_unreached"] = mpb.IKERR.get(nm, [])
        print("CHECK", nm, json.dumps({k: v for k, v in res[nm].items() if k != "minz_per_frame"}))
    C.arm.animation_data.action = None
    MESH.modifiers[0].show_viewport = False
    return res

def ground_fix(c, st, en, rng):
    """measure the lowest vertex of the given regions per frame and lift/lower the hip so it rests at z=+0.004"""
    f0, f1, regs = rng
    reg = mesh_regions(); m = np.zeros(len(MESH.data.vertices), bool)
    for r in regs: m |= reg[r]
    act = bpy.data.actions[c.name]; C.reset(); C.arm.animation_data.action = act
    if hasattr(C.arm.animation_data, "action_slot") and len(act.slots): C.arm.animation_data.action_slot = act.slots[0]
    MESH.modifiers[0].show_viewport = True; off = np.zeros(c.n + 1)
    for f in range(f0, f1 + 1):
        bpy.context.scene.frame_set(f)
        dg = bpy.context.evaluated_depsgraph_get(); ev = MESH.evaluated_get(dg); me = ev.to_mesh()
        co = np.empty(len(me.vertices) * 3); me.vertices.foreach_get("co", co); ev.to_mesh_clear()
        off[f] = 0.004 - co.reshape(-1, 3)[m, 2].min()
    MESH.modifiers[0].show_viewport = False; C.arm.animation_data.action = None
    ramp = np.clip((np.arange(c.n + 1) - (f0 - 3)) / 3.0, 0, 1); off[:f0] = off[f0]; off *= ramp
    print("GROUNDFIX", c.name, "offsets", np.round(off[f0:f1 + 1:5], 3).tolist())
    def fn(ch, frames): ch["hip"][:, 2] += off
    c.post.append(fn)
    bpy.data.actions.remove(act)
    mpb.build(c, exact_start=mpb.EXACT.get(st), exact_end=mpb.EXACT.get(en))

# =====================================================================================================
t0 = time.time(); built = []
for fn in CLIPS:
    if ONLY and fn.__name__ not in ONLY: continue
    c, st, en = fn()
    if c.name == "bite":
        ref = sample_anim_a("charge_run", 8)
        if ref: blend_in_from(c, ref, 6); MATCH["bite"] = "frame 0 = anim_a charge_run frame 8 (blended out over 6 f)"; print("MATCHED bite to anim_a charge_run f8")
        else: MATCH["bite"] = "anim_a GLB not found: authored gathered pose"
    mpb.build(c, exact_start=mpb.EXACT.get(st), exact_end=mpb.EXACT.get(en))
    if c.name in GROUND: ground_fix(c, st, en, GROUND[c.name])
    built.append(c.name); print("BUILT", c.name, c.n, "frames", round(time.time() - t0, 1), "s")
res = check(built) if CHECK else {}
os.makedirs(OUT, exist_ok=True)
json.dump({"events": EVENTS, "contacts": CONTACTS, "match": MATCH, "check": res}, open(os.path.join(OUT, "check_b.json" if not ONLY else "check_b_partial.json"), "w"), indent=1)
for a in list(bpy.data.actions):
    if a.name not in built: bpy.data.actions.remove(a)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "manpig_anim_b.blend"))
glb = os.path.join(OUT, "manpig_anim_b.glb")
C.export(glb); shutil.copyfile(glb, os.path.join(OUT, "clips_b.glb"))
print("EXPORTED", glb, "clips", built, round(time.time() - t0, 1), "s")
