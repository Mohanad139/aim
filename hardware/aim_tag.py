"""Aim tag enclosures: two-part, single-material, print-ready STLs. No pause, no glue.

Each design prints as a base and a cap, both flat side down, no supports.
Drop the 25 mm NFC sticker (NTAG213/215) into the round recess on the base, then press
the cap on. A ring on the base with crush ribs grips the cap, and a key tab lines it up.
The sticker and any magnets end up sealed between the two parts.

Run:  python3 hardware/aim_tag.py   (needs: pip install manifold3d trimesh numpy)
"""

import math
import pathlib
import sys

import numpy as np
import trimesh
from manifold3d import CrossSection, Manifold

OUT = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else pathlib.Path(__file__).parent / "stl")
SEG = 128

TAG_D, TAG_REC = 26.4, 0.4  # 25 mm sticker recess in the base, sticker is ~0.5 mm
RING_W = 1.6  # wall of the ring that locates the cap
RING_R = TAG_D / 2 + RING_W  # 14.8
BORE_CLEAR = 0.15  # radial clearance of the cap bore over the ring
RIB_R, RIBS = 0.4, 8  # crush ribs on the ring, they deform on press-in for a tight fit
KEY_W, KEY_D = 3.0, 1.2  # alignment tab on the ring, slot in the cap
ROOF = 1.6  # cap material above the bore, under the debossed mark

MAG_D, MAG_STACK = 6.2, 6.2  # two stacked 6 x 3 mm magnets per hole, captured by the cap


def circle(r, n=SEG):
    return CrossSection.circle(r, n)


def reticle(d):
    """Aim mark as a 2D shape, outer ring d mm across (same geometry as docs/images/logo.svg)."""
    s = d / (2 * (330 + 42))
    R, w, dot = 330 * s, 84 * s, 120 * s
    shapes = [circle(dot)]
    half_gap = (120 / 330) / 2
    for q in range(4):
        a0 = q * math.pi / 2 + half_gap
        a1 = (q + 1) * math.pi / 2 - half_gap
        ts = np.linspace(a0, a1, 48)
        outer = [((R + w / 2) * math.cos(t), (R + w / 2) * math.sin(t)) for t in ts]
        inner = [((R - w / 2) * math.cos(t), (R - w / 2) * math.sin(t)) for t in ts[::-1]]
        shapes.append(CrossSection([outer + inner]))
        for t in (a0, a1):
            shapes.append(circle(w / 2, 32).translate((R * math.cos(t), R * math.sin(t))))
    out = shapes[0]
    for sh in shapes[1:]:
        out = out + sh
    return out


def rounded_slab(section_fn, h, r_top, r_bot, steps=10):
    """Convex slab with filleted top and bottom edges: hull of inset slices."""
    slices = []
    for i in range(steps + 1):
        a = (math.pi / 2) * i / steps
        z = r_bot - r_bot * math.cos(a)
        slices.append(section_fn(r_bot - r_bot * math.sin(a)).extrude(0.01).translate((0, 0, z)))
        z = h - r_top + r_top * math.sin(a) - 0.01
        slices.append(section_fn(r_top - r_top * math.cos(a)).extrude(0.01).translate((0, 0, z)))
    return Manifold.batch_hull(slices)


def squircle(w, h, n=4.0, pts=160):
    def f(inset):
        a, b = w / 2 - inset, h / 2 - inset
        p = []
        for i in range(pts):
            t = 2 * math.pi * i / pts
            c, s = math.cos(t), math.sin(t)
            p.append((a * math.copysign(abs(c) ** (2 / n), c), b * math.copysign(abs(s) ** (2 / n), s)))
        return CrossSection([p])

    return f


def box(x0, y0, x1, y1):
    return CrossSection.square((x1 - x0, y1 - y0)).translate((x0, y0))


def split(body, split_z, ring_h, mark_d, mark_depth=0.6, magnets_r=None):
    """Cut a one-piece body into base + cap with a keyed, ribbed locating ring.

    Returns (base, cap, info). The cap is returned in print orientation (flat side down).
    """
    h = body.bounding_box()[5]
    big = 500
    lower = Manifold.cube((big, big, split_z)).translate((-big / 2, -big / 2, 0))
    base = body ^ lower
    cap = body - lower

    # base: ring with crush ribs and a key tab, sticker recess inside it
    ring = circle(RING_R) - circle(TAG_D / 2 + 0.3)  # step off the recess wall, no shared edge
    for i in range(RIBS):
        a = 2 * math.pi * (i + 0.5) / RIBS
        ring = ring + circle(RIB_R, 24).translate((RING_R * math.cos(a), RING_R * math.sin(a)))
    ring = ring + box(-KEY_W / 2, -(RING_R + KEY_D), KEY_W / 2, -(RING_R - 0.5))  # key on -Y, away from the fob hole
    base = base + ring.extrude(ring_h + 0.05).translate((0, 0, split_z - 0.05))
    base = base - circle(TAG_D / 2).extrude(TAG_REC + 0.01).translate((0, 0, split_z - TAG_REC))
    if magnets_r:
        for ang in (45, 135, 225, 315):
            x, y = magnets_r * math.cos(math.radians(ang)), magnets_r * math.sin(math.radians(ang))
            base = base - circle(MAG_D / 2, 48).extrude(MAG_STACK + 0.01).translate((x, y, split_z - MAG_STACK))

    # cap: bore for the ring, slot for the key, mark debossed on top
    bore_h = ring_h + 0.2
    rb = RING_R + BORE_CLEAR
    hole = circle(rb) + box(-(KEY_W / 2 + 0.2), -(RING_R + KEY_D + 0.2), KEY_W / 2 + 0.2, -(rb - 1.0))
    cap = cap - hole.extrude(bore_h + 0.01).translate((0, 0, split_z - 0.01))
    cap = cap - reticle(mark_d).extrude(mark_depth + 1).translate((0, 0, h - mark_depth))
    assert h - split_z - bore_h - mark_depth >= 0.9, "cap roof too thin under the mark"
    cap = cap.translate((0, 0, -split_z))

    info = {
        "tag_depth": h - split_z,  # plastic + air over the sticker
        "split_z": split_z,
        "cap_t": h - split_z,
    }
    return base, cap, info


def puck():
    """Round puck, 56 x 12 mm. Fridge or desk. Eight 6x3 magnets, stacked in pairs."""
    h = 12.0
    body = rounded_slab(lambda i: circle(28 - i), h, 4.0, 1.2)
    return split(body, h - 4.4, 2.4, 34, magnets_r=21.5)


def stone():
    """Squircle pebble, 54 x 54 x 14 mm."""
    h = 14.0
    body = rounded_slab(squircle(54, 54, 4.5), h, 5.5, 1.5)
    return split(body, h - 5.5, 2.4, 34)


def fob():
    """Keychain, 34 x 60 x 7 mm, 5.2 mm ring hole."""
    h = 7.0
    body = rounded_slab(squircle(34, 60, 5), h, 2.0, 0.8).translate((0, -6, 0))
    body = body - circle(2.6, 48).extrude(h + 2).translate((0, 19.5, -1))
    return split(body, h - 3.6, 1.6, 24, mark_depth=0.5)


DESIGNS = {"aim-puck": puck, "aim-stone": stone, "aim-fob": fob}


def to_trimesh(m):
    mesh = m.to_mesh()
    return trimesh.Trimesh(vertices=np.asarray(mesh.vert_properties)[:, :3], faces=np.asarray(mesh.tri_verts))


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for name, fn in DESIGNS.items():
        base, cap, info = fn()
        for part, m in (("base", base), ("cap", cap)):
            tm = to_trimesh(m)
            tm.export(OUT / f"{name}-{part}.stl")
            ext = tm.bounds[1] - tm.bounds[0]
            print(f"{name}-{part}: {ext[0]:.1f} x {ext[1]:.1f} x {ext[2]:.1f} mm, watertight={tm.is_watertight}")
        print(f"  sticker sits {info['tag_depth']:.1f} mm under the top")

