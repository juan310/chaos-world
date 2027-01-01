S2 = lambda u, k=1, ph=0: math.sin(2 * math.pi * (k * u + ph))
def breathe(a=1):
    def fn(c, u):
        return dict(hz=.022 * S2(u), cp=1.3 * S2(u, 1, .05), np=2.2 * S2(u, 1, -.1), hdp=-2.2 * S2(u, 1, -.14), ny=5 * S2(u, 1, .3) * a, hdy=4 * S2(u, 1, .2) * a, ty=5.5 * S2(u, 1, .15), tp=1.5 * S2(u, 1, .4), lift=2.2 * S2(u, 1, -.05), jaw=-2 * (1 + S2(u, 1, .1)), hx=.03 * S2(u, 1, .5)).get(c, 0)
    return fn
CLIPS = {}
def clip(name, length, keys, **k): CLIPS[name] = Clip(name, length, keys, **k)
clip('Idle', 3.6, [(0, {})], loop=True, fn=breathe())
ALERT = dict(hz=-.2, hp=6, cp=8, np=26, hdp=-38, jaw=-9, fold=.72, lift=10, tp=-6, wp=-8)
clip('Idle_Combat', 2.6, [(0, ALERT)], loop=True, fn=lambda c, u: breathe(.6)(c, u) * 1.25)

# ---- the walk: two feet, one always down; the hips swing over the standing foot, head and tail answer
def gait(stride, lift, duty, side):
    def f(c, u):
        ph = (u + (.5 if side == 'R' else 0)) % 1.0
        if ph < duty: w = ph / duty; y = -stride / 2 + stride * w; z = 0; p = 22 * smooth((w - .72) / .28) * -1; tp = -28 * smooth((w - .78) / .22)
        else: w = (ph - duty) / (1 - duty); y = stride / 2 - stride * smooth(w); z = lift * math.sin(math.pi * w) ** .9; p = -22 * (1 - smooth(w / .5)) + 16 * math.sin(math.pi * w); tp = -28 * (1 - smooth(w / .35)) + 24 * math.sin(math.pi * smooth((w - .35) / .65))
        return dict(y=y, z=z, p=p, t=tp)[c]
    return f
def walkfn(stride, lift, duty, sway, bob, a=1.0):
    gl, gr = gait(stride, lift, duty, 'L'), gait(stride, lift, duty, 'R')
    def fn(c, u):
        if c in ('Ly', 'Lz', 'Lp', 'Lt'): return gl(c[1], u) - (REST['Ly'] if c == 'Ly' else 0)
        if c in ('Ry', 'Rz', 'Rp', 'Rt'): return gr(c[1], u) - (REST['Ry'] if c == 'Ry' else 0)
        return dict(hx=sway * S2(u, 1, 0), hz=bob * S2(u, 2, -.08), hr=3.2 * a * S2(u, 1, .02), hyaw=-7 * a * S2(u, 1, .25), cy=6 * a * S2(u, 1, .25), ny=8 * a * S2(u, 1, .3), hdy=-7 * a * S2(u, 1, .3), np=3 * a * S2(u, 2, .2), hdp=-3 * a * S2(u, 2, .2), ty=9 * a * S2(u, 1, .1), tp=2 * S2(u, 2, .1), lift=4 * a * S2(u, 2, .05), jaw=-1.5 * (1 + S2(u, 2))).get(c, 0)
    return fn
clip('Walking_A', 1.3, [(0, dict(hz=-.16, Lx=-.16, Rx=.16, Lyaw=2, Ryaw=-2, np=14, hdp=-20, tp=5))], loop=True, fn=walkfn(1.7, .42, .6, .13, .05))

# ---- bites: the head draws back high with the jaw open, then the whole body throws it down and forward
def bite(s):
    q = dict
    return [(0, q(ALERT)),
        (.34, q(hy=.34, hz=-.3, hp=10, cp=12, np=44, ny=10 * s, hdp=-58, hdy=-6 * s, hdr=-10 * s, jaw=-14, tp=-4, ty=-8 * s, fold=.5, lift=16)),
        (.62, q(hy=.42, hz=-.36, hp=12, cp=14, np=52, ny=14 * s, hdp=-62, hdy=-8 * s, hdr=-14 * s, jaw=-34, tp=-8, ty=-12 * s, fold=.42, lift=22)),
        (.72, q(hy=.2, hz=-.34, hp=4, cp=2, np=22, ny=8 * s, hdp=-34, jaw=-40)),
        (.84, q(hy=-.66, hz=-.42, hp=-7, cp=-9, np=-15, ny=-6 * s, hdp=6, hdy=2 * s, hdr=8 * s, jaw=-36, tp=10, ty=6 * s, fold=.8, lift=-4)),
        (.89, q(jaw=0)),
        (.96, q(hy=-.7, hz=-.44, hp=-8, cp=-10, np=-17, ny=-10 * s, hdp=2, hdy=-6 * s, hdr=14 * s, jaw=2, tp=14)),
        (1.14, q(hy=-.5, hz=-.38, hp=-7, cp=-9, np=-12, ny=8 * s, hdp=-8, hdy=12 * s, hdr=-12 * s, jaw=0, tp=6, ty=-8 * s)),
        (1.32, q(ny=-2 * s, hdy=-4 * s, hdr=4 * s, jaw=-6, lift=6)),
        (1.95, q(ALERT, hy=0, ny=0, hdy=0, hdr=0, ty=0))]
clip('Bite', 1.95, bite(1), hit=.85); clip('Bite_2', 1.95, bite(-1), hit=.85)

# ---- the tail: the body winds up one way, steps round and whips the tail across the whole front and side
clip('TailSweep', 2.3, [(0, dict(ALERT)),
    (.5, dict(hyaw=-34, hx=.1, hz=-.34, hr=-5, cy=-14, ny=-34, hdy=-24, np=22, hdp=-26, ty=-20, tp=4, fold=.6, lift=12, Lz=0, Rz=0)),
    (.72, dict(hyaw=-42, hz=-.4, hr=-7, cy=-18, ny=-40, hdy=-28, ty=-27, tp=2, jaw=-6)),
    (.9, dict(hyaw=6, hz=-.36, hr=4, cy=0, ny=-10, hdy=-10, ty=-26, tp=0, Lz=.18, Ly=-.1, Lyaw=8)),
    (1.02, dict(hyaw=46, hr=10, cy=16, ny=22, hdy=12, ty=16, tp=-2, fold=.35, lift=18, jaw=-22, Lz=0, Ly=.55, Lx=.25, Lyaw=46, Rz=0)),
    (1.16, dict(hyaw=62, hz=-.34, hr=8, cy=20, ny=34, hdy=22, ty=34, tp=0, Lz=0, Rz=.16, Ry=-.1)),
    (1.3, dict(hyaw=60, ty=30, Rz=0, Ry=-.42, Rx=.12, Ryaw=36, jaw=-8)),
    (1.6, dict(hyaw=40, hr=0, cy=8, ny=10, hdy=4, ty=6, tp=6, fold=.6, lift=10, Lz=0, Ly=.55, Lx=.25, Lyaw=46, Rz=0, Ry=-.42, Rx=.12, Ryaw=36)),
    (1.78, dict(Lz=.2, Ly=.1, Lyaw=24)), (1.94, dict(Lz=0, Ly=-.22, Lx=.10, Lyaw=8, Rz=0, Ry=-.42, Rx=.12, Ryaw=36)),
    (2.1, dict(Rz=.18, Ry=0, Ryaw=10, hyaw=8)), (2.3, dict(ALERT, Lz=0, Ly=-.22, Lx=.10, Lyaw=8, Rz=0, Ry=.24, Rx=-.10, Ryaw=-8, hyaw=0, hx=0, hr=0, cy=0, ny=0, hdy=0, ty=0))], hit=1.04)

# ---- both wings: up on its toes, wings high, then the claws come down on the ground in front
clip('WingSlam', 2.5, [(0, dict(ALERT)),
    (.45, dict(hy=.3, hz=.02, hp=26, cp=16, np=14, hdp=-44, jaw=-12, fold=.15, lift=8, wp=-34, tp=-10)),
    (.85, dict(hy=.42, hz=.12, hp=36, cp=18, np=8, hdp=-44, jaw=-26, fold=0, lift=6, wp=-58, sweep=0, tp=-12, Lp=-10, Lt=10, Rp=-10, Rt=10)),
    (.97, dict(hy=.3, hz=.1, hp=33, lift=8, wp=-56, sweep=0)),
    (1.12, dict(hy=-.42, hz=-.4, hp=-5, cp=-5, np=6, hdp=-8, jaw=-20, fold=.3, lift=-90, wp=-14, sweep=0, tp=-2, Lp=0, Lt=0, Rp=0, Rt=0)),
    (1.2, dict(hy=-.48, hz=-.5, hp=-8, cp=-8, np=2, hdp=-2, lift=-100, wp=-10, tp=4)),
    (1.36, dict(hz=-.44, hp=-4, cp=-4, np=26, hdp=-28, jaw=-38, lift=-97, tp=0)),
    (1.6, dict(hy=-.44, hz=-.42, hp=-3, cp=-3, np=30, hdp=-32, lift=-96, wp=-11, tp=-2, jaw=-34)),
    (1.98, dict(hy=-.2, hz=-.3, hp=2, cp=2, lift=-22, wp=-8, sweep=0, fold=.5, jaw=-8)),
    (2.5, dict(ALERT, hy=0, sweep=0))], hit=1.13)

# ---- fire: breath drawn in with the neck coiled back, held a moment, then poured out from one side to the other
clip('FireBreath', 3.4, [(0, dict(ALERT)),
    (.5, dict(hy=.36, hz=-.22, hp=14, cp=16, np=50, hdp=-52, ny=16, hdy=6, jaw=-4, fold=.35, lift=12, wp=-24, tp=-6)),
    (.95, dict(hy=.48, hz=-.26, hp=18, cp=20, np=60, hdp=-56, ny=22, hdy=8, jaw=-8, fold=.2, lift=12, wp=-34, tp=-10, shake=0)),
    (1.02, dict(shake=.9)), (1.12, dict(hy=.42, np=52, jaw=-14)),
    (1.27, dict(hy=-.34, hz=-.36, hp=2, cp=2, np=14, hdp=-16, ny=32, hdy=16, jaw=-38, fold=.1, lift=10, tp=8, shake=1.4)),
    (1.5, dict(hy=-.38, ny=30, hdy=14, np=13, hdp=-15)), (2.35, dict(hy=-.36, ny=-34, hdy=-16, np=13, hdp=-15, jaw=-38, shake=1.4, ty=10, lift=14)),
    (2.5, dict(shake=0, jaw=-30)), (2.75, dict(hy=-.2, ny=-22, hdy=-8, np=6, hdp=-22, jaw=-10, fold=.5)),
    (3.4, dict(ALERT, hy=0, ny=0, hdy=0, ty=0, shake=0))], hit=1.3)

# ---- the roar
clip('Roar', 2.8, [(0, dict(ALERT)),
    (.4, dict(hy=.2, hz=-.42, hp=-4, cp=-6, np=10, hdp=-46, jaw=-4, fold=.8, lift=0, tp=12)),
    (.62, dict(hy=.26, hz=-.46, np=12, hdp=-50)),
    (.9, dict(hy=-.1, hz=0, hp=20, cp=18, np=34, hdp=-26, jaw=-42, fold=0, lift=12, wp=-36, tp=-10, shake=1.2)),
    (1.1, dict(hz=.02, hp=22, np=38, hdp=-22, lift=16, wp=-40, ny=8, shake=1.8)), (1.5, dict(ny=-9, hdr=6, lift=12)), (1.85, dict(hp=20, np=34, hdp=-26, ny=5, hdr=-5, jaw=-42, lift=16, shake=1.5)),
    (2.1, dict(jaw=-18, shake=0, hz=-.1)), (2.8, dict(ALERT, hy=0, ny=0, hdr=0))], hit=.95)

# ---- the charge: a foot rakes the ground, head low, then a run
def runfn(t0, t1, n, stride, lift):
    gl, gr = gait(stride, lift, .42, 'L'), gait(stride, lift, .42, 'R')
    def fn(c, u):
        t = u * CHARGE
        w = smooth((t - t0) / .12) * smooth((t1 - t) / .16)
        if w <= 0: return 0
        ph = (t - t0) / (t1 - t0) * n
        if c in ('Ly', 'Lz', 'Lp', 'Lt'): return w * gl(c[1], ph)
        if c in ('Ry', 'Rz', 'Rp', 'Rt'): return w * gr(c[1], ph)
        return w * dict(hx=.07 * S2(ph), hz=.09 * S2(ph, 2, -.1), hr=5 * S2(ph), hyaw=-8 * S2(ph, 1, .25), cy=7 * S2(ph, 1, .25), np=6 * S2(ph, 2, .2), hdp=-5 * S2(ph, 2, .2), ty=12 * S2(ph, 1, .1), lift=8 * S2(ph, 2)).get(c, 0)
    return fn
CHARGE = 3.0
clip('Charge', CHARGE, [(0, dict(ALERT, Ly=-.22, Ry=.24)),
    (.35, dict(hy=.3, hz=-.36, hp=-4, cp=-2, np=4, hdp=-22, jaw=-10, fold=.6, lift=12, tp=10, Rz=.0, Ry=.24)),
    (.5, dict(Rz=.34, Ry=-.35, Rt=20)), (.7, dict(Rz=0, Ry=.55, Rt=-20, Rp=-14, hy=.4, hz=-.42)), (.8, dict(Rz=.3, Ry=-.3, Rt=15, Rp=0)), (.97, dict(Rz=0, Ry=.5, Rt=-20, Rp=-14, hy=.46, hz=-.46, jaw=-22)),
    (1.1, dict(hy=.1, hz=-.34, hp=-8, cp=-8, np=-4, hdp=-10, jaw=-26, fold=.55, lift=26, tp=6, Ry=0, Ly=0, Rt=0, Rp=0)),
    (1.9, dict(hy=-.1, hz=-.34, hp=-8, cp=-8, np=-8, hdp=-6, jaw=-36, Ry=0, Ly=0)), (2.0, dict(jaw=-10)),
    (2.16, dict(hy=.3, hz=-.44, hp=12, cp=4, np=18, hdp=-28, lift=34, fold=.2, tp=14, Ly=-.5, Ry=-.1)),
    (2.4, dict(hy=.1, hz=-.3, hp=4, Ly=-.5, Ry=-.1)), (2.6, dict(Ry=.1, Rz=.16)), (2.75, dict(Ry=.24, Rz=0, Ly=-.36)), (3.0, dict(ALERT, hy=0, Ly=-.22, Ry=.24))], hit=1.6, fn=runfn(1.05, 2.15, 2, 2.2, .55))

# ---- the pounce: down, up off the ground on two wing beats (the game carries it), talons first
clip('Pounce', 2.9, [(0, dict(ALERT)),
    (.45, dict(hz=-.62, hy=.1, hp=-6, cp=-4, np=24, hdp=-26, fold=0, lift=14, wp=-10, tp=0, jaw=-8)),
    (.62, dict(hz=-.68, lift=20, wp=-14)),
    (.8, dict(hz=.12, hp=16, cp=8, np=6, hdp=-20, lift=-46, tp=-14, Lp=-30, Rp=-30, Lt=-24, Rt=-24, Lz=0, Rz=0, Ly=-.22, Ry=.24)),
    (.95, dict(hz=.3, hp=22, lift=-30, Lz=.5, Rz=.5, Ly=.25, Ry=.4, Lp=-45, Rp=-45)),
    (1.1, dict(hz=.3, hp=30, lift=14, wp=-34, Lz=.8, Rz=.8, Ly=0, Ry=.05, Lp=-15, Rp=-15, Lt=10, Rt=10)),
    (1.25, dict(hz=.25, hp=34, cp=6, np=-6, hdp=-34, jaw=-34, lift=-36, wp=-30, Lz=.7, Rz=.7, Ly=-.8, Ry=-.75, Lp=34, Rp=34, Lt=30, Rt=30)),
    (1.42, dict(hz=-.35, hp=14, lift=18, Lz=0, Rz=0, Ly=-.55, Ry=-.35, Lp=0, Rp=0, Lt=0, Rt=0, tp=10)),
    (1.52, dict(hz=-.62, hp=-4, cp=-8, np=4, hdp=-18, lift=8, tp=18, jaw=-30)),
    (1.8, dict(hz=-.5, hp=0, lift=14, fold=.3, tp=6, jaw=-12)), (2.2, dict(Lz=0, Rz=0, Ly=-.55, Ry=-.35)), (2.36, dict(Ry=-.05, Rz=.16)), (2.5, dict(Ry=.24, Rz=0, Ly=-.55, Lz=0)), (2.66, dict(Ly=-.4, Lz=.12)),
    (2.9, dict(ALERT, Ly=-.22, Lz=0, hy=0))], hit=1.42)

# ---- hurt, and the end
clip('Hit_A', 1.1, [(0, dict(ALERT)), (.09, dict(hy=.3, hx=-.1, hz=-.34, hr=-8, hp=10, cp=6, cy=12, np=34, ny=26, hdp=-20, hdy=22, hdr=18, jaw=-32, fold=.4, lift=20, ty=-16, tp=-6)),
    (.22, dict(hy=.34, hz=-.44, hr=-10, ny=30, hdy=26, hdr=22, jaw=-26, ty=-20, lift=12)), (.5, dict(hr=-4, ny=8, hdy=2, hdr=4, jaw=-10, ty=6, hz=-.34)), (1.1, dict(ALERT, hy=0, hx=0, hr=0, cy=0, ny=0, hdy=0, hdr=0, ty=0))])
clip('Death_A', 3.2, [(0, dict(ALERT)), (.25, dict(hy=.24, hz=-.1, hp=18, cp=14, np=40, hdp=-10, ny=16, jaw=-38, fold=.1, lift=26, tp=-12, shake=1)),
    (.7, dict(hy=.3, hz=-.2, hp=14, np=46, ny=-14, hdr=-14, hdp=-4, lift=18, jaw=-36, shake=.6, Lz=0, Lx=.10)), (.9, dict(shake=0)),
    (1.25, dict(hx=-.35, hz=-.82, hr=-10, hp=2, cp=2, cr=-4, np=10, ny=-20, hdr=-10, hdp=-14, fold=.5, lift=-6, oneL=6, tp=4, Ly=-.5, Lx=.4)),
    (1.55, dict(hx=-.5, hz=-1.24, hr=-17, hp=-4, cp=-8, cr=-4, np=-20, ny=-24, hdr=-14, hdp=6, fold=.75, lift=-24, oneL=19, oneR=-8, tp=7, jaw=-20, Ly=-.75, Lx=.62, Rx=-.3, Ry=.3)),
    (1.75, dict(hz=-1.2, np=-14, hdp=2, tp=3)), (2.0, dict(hx=-.52, hz=-1.26, hr=-18, hp=-5, cp=-10, np=-25, hdp=9, lift=-28, oneL=22, oneR=-21, tp=9, ty=8, jaw=-16)),
    (3.2, dict(hz=-1.27, hr=-18, hp=-5, cp=-10, np=-26, ny=-26, hdr=-16, hdp=10, lift=-30, oneL=25, oneR=-26, fold=.9, tp=9, ty=12, jaw=-12, Ly=-.75, Lx=.62))])
