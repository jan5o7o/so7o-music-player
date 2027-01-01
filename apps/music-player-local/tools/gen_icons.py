#!/usr/bin/env python3
"""Convert Lucide SVG icons (24x24, stroke 2) into flattened polyline data for ui.canvas.

Usage: python3 tools/gen_icons.py  (run from apps/music-player-local)
Reads icons/*.svg, writes src/icons.blood. Lucide is ISC licensed (icons/LICENSE).
"""
import math
import os
import re
import xml.etree.ElementTree as ET

HERE = os.path.dirname(os.path.abspath(__file__))
APP = os.path.dirname(HERE)
ICON_DIR = os.path.join(APP, "icons")
OUT = os.path.join(APP, "src", "icons.blood")

SEG = 10  # segments per cubic/quadratic curve
ARC_STEP = math.radians(8.0)


def fmt(v):
    s = f"{v:.2f}".rstrip("0")
    if s.endswith("."):
        s += "0"
    if s == "-0.0":
        s = "0.0"
    return s or "0.0"


def flatten_cubic(p0, p1, p2, p3, out):
    for i in range(1, SEG + 1):
        t = i / SEG
        mt = 1 - t
        x = mt**3 * p0[0] + 3 * mt**2 * t * p1[0] + 3 * mt * t**2 * p2[0] + t**3 * p3[0]
        y = mt**3 * p0[1] + 3 * mt**2 * t * p1[1] + 3 * mt * t**2 * p2[1] + t**3 * p3[1]
        out.append((x, y))


def flatten_quad(p0, p1, p2, out):
    for i in range(1, SEG + 1):
        t = i / SEG
        mt = 1 - t
        x = mt**2 * p0[0] + 2 * mt * t * p1[0] + t**2 * p2[0]
        y = mt**2 * p0[1] + 2 * mt * t * p1[1] + t**2 * p2[1]
        out.append((x, y))


def arc_to_points(x1, y1, rx, ry, phi_deg, large_arc, sweep, x2, y2):
    if rx == 0 or ry == 0 or (x1 == x2 and y1 == y2):
        return [(x2, y2)]
    rx, ry = abs(rx), abs(ry)
    phi = math.radians(phi_deg % 360)
    cphi, sphi = math.cos(phi), math.sin(phi)
    dx, dy = (x1 - x2) / 2, (y1 - y2) / 2
    x1p = cphi * dx + sphi * dy
    y1p = -sphi * dx + cphi * dy
    lam = x1p**2 / rx**2 + y1p**2 / ry**2
    if lam > 1:
        s = math.sqrt(lam)
        rx *= s
        ry *= s
    num = rx**2 * ry**2 - rx**2 * y1p**2 - ry**2 * x1p**2
    den = rx**2 * y1p**2 + ry**2 * x1p**2
    coef = math.sqrt(max(0.0, num / den)) if den else 0.0
    if large_arc == sweep:
        coef = -coef
    cxp = coef * rx * y1p / ry
    cyp = -coef * ry * x1p / rx
    cx = cphi * cxp - sphi * cyp + (x1 + x2) / 2
    cy = sphi * cxp + cphi * cyp + (y1 + y2) / 2
    def ang(ux, uy, vx, vy):
        dot = ux * vx + uy * vy
        n = math.hypot(ux, uy) * math.hypot(vx, vy)
        c = max(-1.0, min(1.0, dot / n)) if n else 1.0
        a = math.acos(c)
        if ux * vy - uy * vx < 0:
            a = -a
        return a
    t1 = ang(1, 0, (x1p - cxp) / rx, (y1p - cyp) / ry)
    dt = ang((x1p - cxp) / rx, (y1p - cyp) / ry, (-x1p - cxp) / rx, (-y1p - cyp) / ry)
    if not sweep and dt > 0:
        dt -= 2 * math.pi
    elif sweep and dt < 0:
        dt += 2 * math.pi
    steps = max(2, int(math.ceil(abs(dt) / ARC_STEP)))
    pts = []
    for i in range(1, steps + 1):
        t = t1 + dt * i / steps
        x = cx + rx * math.cos(t) * cphi - ry * math.sin(t) * sphi
        y = cy + rx * math.cos(t) * sphi + ry * math.sin(t) * cphi
        pts.append((x, y))
    pts[-1] = (x2, y2)
    return pts


TOKEN_RE = re.compile(r"[MmLlHhVvCcSsQqTtAaZz]|[-+]?(?:\d*\.\d+|\d+\.?)(?:[eE][-+]?\d+)?")


def parse_path(d):
    toks = TOKEN_RE.findall(d)
    i = 0
    cmd = None
    cur = (0.0, 0.0)
    start = (0.0, 0.0)
    last_ctrl = None
    last_cmd = None
    polys = []
    poly = []

    def num():
        nonlocal i
        v = float(toks[i])
        i += 1
        return v

    def flush(closed=False):
        nonlocal poly
        if len(poly) >= 2:
            if closed and poly[0] != poly[-1]:
                poly.append(poly[0])
            polys.append(poly)
        poly = []

    while i < len(toks):
        if re.match(r"[A-Za-z]", toks[i]):
            cmd = toks[i]
            i += 1
        elif cmd is None:
            break
        rel = cmd.islower()
        c = cmd.upper()
        if c == "M":
            x, y = num(), num()
            if rel:
                x += cur[0]
                y += cur[1]
            flush()
            cur = (x, y)
            start = cur
            poly = [cur]
            # Subsequent coordinate pairs are implicit L.
            cmd = "l" if rel else "L"
            last_ctrl = None
            last_cmd = None
            continue
        if c == "Z":
            flush(closed=True)
            cur = start
            last_ctrl = None
            last_cmd = "Z"
            cmd = None
            continue
        if c == "L":
            x, y = num(), num()
            if rel:
                x += cur[0]
                y += cur[1]
            cur = (x, y)
            poly.append(cur)
            last_ctrl = None
        elif c == "H":
            x = num() + (cur[0] if rel else 0)
            cur = (x, cur[1])
            poly.append(cur)
            last_ctrl = None
        elif c == "V":
            y = num() + (cur[1] if rel else 0)
            cur = (cur[0], y)
            poly.append(cur)
            last_ctrl = None
        elif c == "C":
            p1 = (num(), num())
            p2 = (num(), num())
            p3 = (num(), num())
            if rel:
                p1 = (p1[0] + cur[0], p1[1] + cur[1])
                p2 = (p2[0] + cur[0], p2[1] + cur[1])
                p3 = (p3[0] + cur[0], p3[1] + cur[1])
            flatten_cubic(cur, p1, p2, p3, poly)
            last_ctrl = p2
            cur = p3
        elif c == "S":
            p2 = (num(), num())
            p3 = (num(), num())
            if rel:
                p2 = (p2[0] + cur[0], p2[1] + cur[1])
                p3 = (p3[0] + cur[0], p3[1] + cur[1])
            if last_cmd in ("C", "S") and last_ctrl:
                p1 = (2 * cur[0] - last_ctrl[0], 2 * cur[1] - last_ctrl[1])
            else:
                p1 = cur
            flatten_cubic(cur, p1, p2, p3, poly)
            last_ctrl = p2
            cur = p3
        elif c == "Q":
            p1 = (num(), num())
            p2 = (num(), num())
            if rel:
                p1 = (p1[0] + cur[0], p1[1] + cur[1])
                p2 = (p2[0] + cur[0], p2[1] + cur[1])
            flatten_quad(cur, p1, p2, poly)
            last_ctrl = p1
            cur = p2
        elif c == "T":
            p2 = (num(), num())
            if rel:
                p2 = (p2[0] + cur[0], p2[1] + cur[1])
            if last_cmd in ("Q", "T") and last_ctrl:
                p1 = (2 * cur[0] - last_ctrl[0], 2 * cur[1] - last_ctrl[1])
            else:
                p1 = cur
            flatten_quad(cur, p1, p2, poly)
            last_ctrl = p1
            cur = p2
        elif c == "A":
            rx, ry, rot = num(), num(), num()
            la, sw = int(num() != 0), int(num() != 0)
            x, y = num(), num()
            if rel:
                x += cur[0]
                y += cur[1]
            poly.extend(arc_to_points(cur[0], cur[1], rx, ry, rot, la, sw, x, y))
            cur = (x, y)
            last_ctrl = None
        else:
            break
        last_cmd = c
    flush()
    return polys


def parse_svg(path):
    tree = ET.parse(path)
    root = tree.getroot()
    polys = []
    for el in root.iter():
        tag = el.tag.split("}")[-1]
        if tag == "path":
            polys.extend(parse_path(el.attrib.get("d", "")))
        elif tag == "line":
            x1, y1 = float(el.attrib["x1"]), float(el.attrib["y1"])
            x2, y2 = float(el.attrib["x2"]), float(el.attrib["y2"])
            polys.append([(x1, y1), (x2, y2)])
        elif tag == "circle":
            cx, cy, r = float(el.attrib["cx"]), float(el.attrib["cy"]), float(el.attrib["r"])
            pts = [(cx + r * math.cos(2 * math.pi * k / 32), cy + r * math.sin(2 * math.pi * k / 32)) for k in range(33)]
            polys.append(pts)
        elif tag in ("polyline", "polygon"):
            nums = [float(x) for x in re.findall(r"[-+]?(?:\d*\.\d+|\d+\.?)(?:[eE][-+]?\d+)?", el.attrib["points"])]
            pts = [(nums[k], nums[k + 1]) for k in range(0, len(nums) - 1, 2)]
            if tag == "polygon" and pts:
                pts.append(pts[0])
            polys.append(pts)
        elif tag == "rect":
            x, y = float(el.attrib.get("x", 0)), float(el.attrib.get("y", 0))
            w, h = float(el.attrib["width"]), float(el.attrib["height"])
            rx = float(el.attrib.get("rx", el.attrib.get("ry", 0)))
            ry = float(el.attrib.get("ry", rx))
            if rx > 0 or ry > 0:
                rx = min(rx, w / 2)
                ry = min(ry, h / 2)
                pts = []
                corners = [
                    (x + w - rx, y + ry, -math.pi / 2, 0),
                    (x + w - rx, y + h - ry, 0, math.pi / 2),
                    (x + rx, y + h - ry, math.pi / 2, math.pi),
                    (x + rx, y + ry, math.pi, 3 * math.pi / 2),
                ]
                for cx, cy, a0, a1 in corners:
                    for k in range(7):
                        t = a0 + (a1 - a0) * k / 6
                        pts.append((cx + rx * math.cos(t), cy + ry * math.sin(t)))
                pts.append(pts[0])
                polys.append(pts)
            else:
                polys.append([(x, y), (x + w, y), (x + w, y + h), (x, y + h), (x, y)])
    return polys


def main():
    names = sorted(f[:-4] for f in os.listdir(ICON_DIR) if f.endswith(".svg"))
    lines = [
        "/// Generated Lucide stroke icons for `ui.canvas` (ISC License, see `icons/LICENSE`).",
        "/// Regenerate with `python3 tools/gen_icons.py` from `icons/*.svg` (24x24 viewBox, stroke 2).",
        "/// Flattened polylines: per polyline, point count then x,y pairs in the 24x24 viewbox.",
        "namespace music_player_local",
        "",
        f"pub const ICON_COUNT: u64 = {len(names)}u64",
        "",
    ]
    consts = []
    arms = []
    for idx, name in enumerate(names):
        polys = parse_svg(os.path.join(ICON_DIR, name + ".svg"))
        data = []
        for poly in polys:
            pts = []
            for p in poly:
                if not pts or abs(pts[-1][0] - p[0]) > 0.005 or abs(pts[-1][1] - p[1]) > 0.005:
                    pts.append(p)
            if len(pts) < 2:
                continue
            data.append(float(len(pts)))
            for x, y in pts:
                data.append(round(x, 2))
                data.append(round(y, 2))
        const = "ICON_" + re.sub(r"[^A-Za-z0-9]", "_", name).upper()
        consts.append((const, data))
        if name == "cassette-tape":
            # Brand glyph: thinner stroke at small (label-sized) sizes so the face
            # reads as a hairline next to text; 1.35 grid at display sizes.
            arms.append(
                f'        "{name}" => {{\n'
                f'            let sw = if size < 24.0 {{ 0.9 }} else {{ 1.35 }}\n'
                f'            paint_data_w(mut c, {const}, size, ink, sw)\n'
                f'        }}'
            )
        else:
            arms.append(f'        "{name}" => paint_data(mut c, {const}, size, ink)')
        if len(data) > 800:
            print(f"warn: {name} has {len(data)} floats")
    for const, data in consts:
        lines.append(f"priv const {const}: [f32; {len(data)}] = [{', '.join(fmt(v) for v in data)}]")
        lines.append("")
    lines.extend([
        "/// True when `name` is one of the bundled Lucide icons.",
        "pub fn has_icon(name: str) -> bool {",
        "    match name {",
    ])
    for name in names:
        lines.append(f'        "{name}" => true')
    lines.extend([
        "        _ => false",
        "    }",
        "}",
        "",
        "/// Paints a Lucide icon into a canvas box `size` points square, centered on the box.",
        "pub fn paint_icon(mut c: ui.canvas.Ctx, name: str, size: f32, ink: ui.Color) {",
        "    match name {",
    ])
    lines.extend(arms)
    lines.extend([
        "        _ => {}",
        "    }",
        "}",
        "",
        "/// Paints a spinning progress arc (not a Lucide glyph; authored for the transcribing state).",
        "pub fn paint_spinner(mut c: ui.canvas.Ctx, size: f32, ink: ui.Color) {",
        "    let r = size * 0.34",
        "    let cx = size * 0.5",
        "    let cy = size * 0.5",
        "    let st = ui.canvas.StrokeStyle {",
        "        width: std.num.max(1.5, size * 0.11),",
        "        ink,",
        "        caps: ui.CAP_ROUND,",
        "        drift: ui.canvas.Drift.Spin { rad_per_s: 4.2 },",
        "    }",
        "    c.arc(ui.canvas.Pt.new(cx, cy), r, 0.0, 4.6, st)",
        "}",
        "",
        "priv fn paint_data(mut c: ui.canvas.Ctx, data: [f32], size: f32, ink: ui.Color) {",
        "    let k = size / 24.0",
        "    paint_strokes(mut c, data, size, ink, std.num.max(1.15, 2.0 * k))",
        "}",
        "",
        "/// Paints a polyline icon with an explicit 24-grid stroke `sw` (no floor, so",
        "/// brand marks can stay hairline at small sizes).",
        "priv fn paint_data_w(mut c: ui.canvas.Ctx, data: [f32], size: f32, ink: ui.Color, sw: f32) {",
        "    let k = size / 24.0",
        "    paint_strokes(mut c, data, size, ink, std.num.max(0.7, sw * k))",
        "}",
        "",
        "priv fn paint_strokes(mut c: ui.canvas.Ctx, data: [f32], size: f32, ink: ui.Color, w: f32) {",
        "    let k = size / 24.0",
        "    let st = ui.canvas.StrokeStyle { width: w, ink, caps: ui.CAP_ROUND }",
        "    let i: u64 = 0",
        "    let n = data.len()",
        "    while i < n {",
        "        let count = data[i].to_u64()",
        "        i += 1",
        "        if count == 0 { continue }",
        "        if i + 1 >= n { break }",
        "        let px = data[i]",
        "        let py = data[i + 1]",
        "        i += 2",
        "        let j: u64 = 1",
        "        while j < count && i + 1 < n {",
        "            let qx = data[i]",
        "            let qy = data[i + 1]",
        "            i += 2",
        "            c.line(ui.canvas.Pt.new(px * k, py * k), ui.canvas.Pt.new(qx * k, qy * k), st)",
        "            px = qx",
        "            py = qy",
        "            j += 1",
        "        }",
        "    }",
        "}",
        "",
    ])
    with open(OUT, "w") as fh:
        fh.write("\n".join(lines))
    total = sum(len(d) for _, d in consts)
    print(f"wrote {OUT}: {len(names)} icons, {total} floats")


if __name__ == "__main__":
    main()
