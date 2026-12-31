#!/usr/bin/env python3
"""Generate the five built-in So7o Music backgrounds (authored abstract geometry).

Writes SVG sources and 1280x720 JPEGs into assets/backgrounds/:
ember, oxblood, midnight, moss, dusk. Requires rsvg-convert and magick (ImageMagick).
"""
import os
import subprocess

HERE = os.path.dirname(os.path.abspath(__file__))
APP = os.path.dirname(HERE)
OUT = os.path.join(APP, "assets", "backgrounds")
os.makedirs(OUT, exist_ok=True)

W, H = 1280, 720

SPECS = {
    "ember": {
        "bg": "#0B0B0D",
        "glow1": ("#F5C451", 0.55, 820, 240, 420, 300),
        "glow2": ("#E08A2C", 0.40, 380, 560, 360, 260),
        "glow3": ("#3A2410", 0.55, 1040, 570, 380, 240),
        "rings": ("#F5C451", 0.16, 840, 300),
        "line": "#F5C451",
    },
    "oxblood": {
        "bg": "#120708",
        "glow1": ("#E5484D", 0.42, 920, 260, 460, 320),
        "glow2": ("#7A1A1E", 0.55, 260, 520, 420, 300),
        "glow3": ("#2A0C0E", 0.60, 680, 700, 520, 240),
        "rings": ("#E5484D", 0.14, 900, 330),
        "line": "#FF7B72",
    },
    "midnight": {
        "bg": "#070B18",
        "glow1": ("#3B6FD4", 0.45, 880, 220, 440, 300),
        "glow2": ("#1B2E63", 0.55, 300, 600, 480, 300),
        "glow3": ("#58A6FF", 0.16, 640, 380, 300, 200),
        "rings": ("#7FB2FF", 0.16, 900, 310),
        "line": "#7FB2FF",
    },
    "moss": {
        "bg": "#07120D",
        "glow1": ("#3E8E62", 0.42, 860, 260, 440, 300),
        "glow2": ("#1D4D36", 0.55, 320, 560, 460, 280),
        "glow3": ("#A7C080", 0.14, 600, 400, 320, 200),
        "rings": ("#A7C080", 0.15, 900, 320),
        "line": "#A7C080",
    },
    "dusk": {
        "bg": "#150A1E",
        "glow1": ("#8E4FB5", 0.42, 860, 240, 460, 300),
        "glow2": ("#E5484D", 0.30, 360, 520, 420, 280),
        "glow3": ("#F0A06A", 0.22, 980, 600, 360, 220),
        "rings": ("#F0A06A", 0.15, 900, 320),
        "line": "#F0A06A",
    },
}


def svg(spec):
    bg = spec["bg"]
    parts = [
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">',
        "<defs>",
        f'<linearGradient id="base" x1="0" y1="0" x2="0.35" y2="1"><stop offset="0" stop-color="{bg}"/><stop offset="1" stop-color="{bg}"/></linearGradient>',
        f'<radialGradient id="vig" cx="0.5" cy="0.45" r="0.75"><stop offset="0.55" stop-color="#000000" stop-opacity="0"/><stop offset="1" stop-color="#000000" stop-opacity="0.55"/></radialGradient>',
        '<filter id="soft" x="-60%" y="-60%" width="220%" height="220%"><feGaussianBlur stdDeviation="70"/></filter>',
        '<filter id="soft2" x="-60%" y="-60%" width="220%" height="220%"><feGaussianBlur stdDeviation="42"/></filter>',
        "</defs>",
        f'<rect width="{W}" height="{H}" fill="url(#base)"/>',
    ]
    for key, filt in (("glow1", "soft"), ("glow2", "soft"), ("glow3", "soft2")):
        color, op, cx, cy, rx, ry = spec[key]
        parts.append(f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="{color}" opacity="{op}" filter="url(#{filt})"/>')
    # concentric arcs (record-groove motif) on the right
    color, op, cx, cy = spec["rings"]
    for i in range(1, 11):
        r = 70 + i * 46
        parts.append(f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="{color}" stroke-opacity="{op * 0.5:.3f}" stroke-width="1.4"/>')
    # a soft arc band across the lower third
    line = spec["line"]
    parts.append(f'<path d="M0 {H*0.78:.0f} C {W*0.28:.0f} {H*0.60:.0f}, {W*0.52:.0f} {H*0.94:.0f}, {W} {H*0.66:.0f}" fill="none" stroke="{line}" stroke-opacity="0.22" stroke-width="2"/>')
    parts.append(f'<path d="M0 {H*0.86:.0f} C {W*0.30:.0f} {H*0.72:.0f}, {W*0.58:.0f} {H*1.0:.0f}, {W} {H*0.76:.0f}" fill="none" stroke="{line}" stroke-opacity="0.12" stroke-width="1.4"/>')
    parts.append(f'<rect width="{W}" height="{H}" fill="url(#vig)"/>')
    parts.append("</svg>")
    return "\n".join(parts)


for name, spec in SPECS.items():
    svg_path = os.path.join(OUT, name + ".svg")
    png_path = os.path.join(OUT, name + ".png")
    jpg_path = os.path.join(OUT, name + ".jpg")
    with open(svg_path, "w") as fh:
        fh.write(svg(spec))
    subprocess.run(["rsvg-convert", "-w", str(W), "-h", str(H), svg_path, "-o", png_path], check=True)
    subprocess.run(["magick", png_path, "-quality", "88", jpg_path], check=True)
    os.remove(png_path)
    print("wrote", jpg_path)
