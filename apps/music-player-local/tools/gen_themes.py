#!/usr/bin/env python3
"""Generate src/themes.blood from the hc-watchtower theme registry plus the two
default So7o Music ("blood") palettes.

Usage: python3 tools/gen_themes.py <path-to-hc-watchtower>
(or set HC_WATCHTOWER_DIR). Reads site/themes.css + site/themes.json from the
hc-watchtower checkout.

Order:
  index 0..1    default Blood Dark / Blood Light (the player's own palette)
  index 2..21   hc-watchtower curated schemes (20)
  index 22..44  Omarchy palettes (23)

Each hc-watchtower palette is mapped onto AppTheme roles: the scheme's `primary`
carries the playing / sung-lyric accent, `card` is the sidebar and now-playing
panel layer, `accent` is the selected/hover step, and the soft current-row tint
is `primary` mixed over `background`. Omarchy ids additionally resolve to a
wallpaper slug (`assets/omarchy/<slug>.jpg`).
"""
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
APP = os.path.dirname(HERE)
OUT = os.path.join(APP, "src", "themes.blood")
SRC = sys.argv[1] if len(sys.argv) > 1 else os.environ.get("HC_WATCHTOWER_DIR", "")
if not SRC or not os.path.isdir(SRC):
    sys.exit("usage: gen_themes.py <path-to-hc-watchtower> (or set HC_WATCHTOWER_DIR)")

REQ = [
    "background", "card", "muted", "accent", "border", "input", "secondary",
    "ring", "muted-foreground", "foreground", "primary", "primary-foreground",
    "destructive", "destructive-foreground", "secondary-foreground",
]

# The player's own palette before hc-watchtower themes: near-black zinc surfaces
# with a warm amber accent (dark), white/zinc with a deeper amber (light).
BLOOD = [
    {
        "id": "blood-dark", "label": "Blood Dark", "mode": "dark",
        "fields": [
            ("light", "false"), ("bg", "0x0B0B0D"), ("panel", "0x101013"),
            ("card", "0x17171B"), ("hover", "0x202025"), ("selected", "0x26262C"),
            ("border", "0x27272A"), ("input", "0x27272A"), ("text", "0xFAFAFA"),
            ("muted", "0xA1A1AA"), ("faint", "0x8E8E98"), ("primary", "0xFAFAFA"),
            ("primary_fg", "0x18181B"), ("secondary", "0x27272A"),
            ("secondary_fg", "0xFAFAFA"), ("accent", "0xF5C451"),
            ("accent_fg", "0x1C1917"), ("accent_soft", "0x2A2214"),
            ("destructive", "0xFF4057"), ("destructive_fg", "0xFAFAFA"),
            ("ring", "0xD4D4D8"),
        ],
    },
    {
        "id": "blood-dark-red", "label": "Blood Dark Red", "mode": "dark",
        "fields": [
            ("light", "false"), ("bg", "0x120708"), ("panel", "0x190A0B"),
            ("card", "0x220E10"), ("hover", "0x2E1416"), ("selected", "0x3D1A1D"),
            ("border", "0x472024"), ("input", "0x472024"), ("text", "0xFBE9E8"),
            ("muted", "0xC79C9B"), ("faint", "0xB08C8A"), ("primary", "0xF7E7E5"),
            ("primary_fg", "0x2A0B0D"), ("secondary", "0x341417"),
            ("secondary_fg", "0xFBE9E8"), ("accent", "0xE5484D"),
            ("accent_fg", "0x1A0708"), ("accent_soft", "0x3A1416"),
            ("destructive", "0xFF7B72"), ("destructive_fg", "0x1A0708"),
            ("ring", "0xE5484D"),
        ],
    },
    {
        "id": "blood-light", "label": "Blood Light", "mode": "light",
        "fields": [
            ("light", "true"), ("bg", "0xFFFFFF"), ("panel", "0xFAFAFA"),
            ("card", "0xFFFFFF"), ("hover", "0xF4F4F5"), ("selected", "0xEFEFF1"),
            ("border", "0xE4E4E7"), ("input", "0xE4E4E7"), ("text", "0x09090B"),
            ("muted", "0x52525B"), ("faint", "0x63636B"), ("primary", "0x18181B"),
            ("primary_fg", "0xFAFAFA"), ("secondary", "0xF4F4F5"),
            ("secondary_fg", "0x18181B"), ("accent", "0xB45309"),
            ("accent_fg", "0xFFFFFF"), ("accent_soft", "0xFEF3E2"),
            ("destructive", "0xDC1F3A"), ("destructive_fg", "0xFAFAFA"),
            ("ring", "0x18181B"),
        ],
    },
]


def hex_lit(v):
    v = v.strip().strip('"')
    if v.startswith("#"):
        h = v[1:]
        if len(h) == 3:
            h = "".join(c * 2 for c in h)
        return f"ui.Color.from_rgb(0x{h.upper()}u32, 1.0)"
    raise ValueError(f"unsupported color value: {v}")


def main():
    css = open(os.path.join(SRC, "site/themes.css")).read()
    meta = json.load(open(os.path.join(SRC, "site/themes.json")))
    labels = {t["id"]: (t["label"], t["mode"], "curated") for t in meta["curated"]}
    labels.update({t["id"]: (t["label"], t["mode"], "omarchy") for t in meta["hidden"]})

    entries = []
    for tid, body in re.findall(r"\[data-theme='([^']+)'\]\s*\{([^}]*)\}", css):
        vars_ = dict(re.findall(r"(--[\w-]+):\s*([^;]+);", body))
        for key in REQ:
            if f"--color-{key}" not in vars_:
                raise SystemExit(f"{tid} missing --color-{key}")
        label, mode, group = labels[tid]
        entries.append((tid, label, mode, group, vars_))
    entries.sort(key=lambda e: 0 if e[3] == "curated" else 1)

    all_ids = [b["id"] for b in BLOOD] + [e[0] for e in entries]
    all_labels = [b["label"] for b in BLOOD] + [e[1] for e in entries]
    all_modes = [b["mode"] for b in BLOOD] + [e[2] for e in entries]
    n_default = len(BLOOD)
    n_curated = sum(1 for e in entries if e[3] == "curated")
    n_omarchy = len(entries) - n_curated

    lines = [
        "/// Theme palettes: Blood Dark / Dark Red / Light (this player's defaults) plus the 20 curated",
        "/// and 23 Omarchy palettes from the hc-watchtower project",
        "/// (`site/themes.css` + `site/themes.json`, generated there from",
        "/// `apps/watchtower/src/lib/{themes,omarchy}.ts`).",
        "///",
        "/// Generated by `python3 tools/gen_themes.py`; do not edit by hand.",
        "namespace music_player_local",
        "",
        f"pub const THEME_COUNT: u64 = {len(all_ids)}u64",
        f"pub const THEME_DEFAULT_COUNT: u64 = {n_default}u64",
        f"pub const THEME_CURATED_START: u64 = {n_default}u64",
        f"pub const THEME_CURATED_COUNT: u64 = {n_curated}u64",
        f"pub const THEME_OMARCHY_START: u64 = {n_default + n_curated}u64",
        f"pub const THEME_OMARCHY_COUNT: u64 = {n_omarchy}u64",
        "",
        "/// Stable id of theme `i` (persisted in `~/.config/so7o-music/theme.txt`).",
        "pub fn theme_id(i: u64) -> str {",
        "    match i {",
    ]
    for i, tid in enumerate(all_ids):
        lines.append(f'        {i} => "{tid}"')
    lines += ['        _ => ""', "    }", "}", ""]

    lines += ["pub fn theme_label(i: u64) -> str {", "    match i {"]
    for i, label in enumerate(all_labels):
        lines.append(f'        {i} => "{label}"')
    lines += ['        _ => ""', "    }", "}", ""]

    lines += [
        '/// "default", "curated" or "omarchy".',
        "pub fn theme_group(i: u64) -> str {",
        "    match i {",
    ]
    for i in range(n_default):
        lines.append(f'        {i} => "default"')
    for i, e in enumerate(entries):
        lines.append(f'        {n_default + i} => "{e[3]}"')
    lines += ['        _ => "default"', "    }", "}", ""]

    lines += ["pub fn theme_is_light(i: u64) -> bool {", "    match i {"]
    for i, mode in enumerate(all_modes):
        lines.append(f"        {i} => {'true' if mode == 'light' else 'false'}")
    lines += ["        _ => false", "    }", "}", ""]

    lines += [
        "/// Index of theme `id`, or None when it is unknown.",
        "pub fn theme_index(id: str) -> Option<u64> {",
        "    match id {",
    ]
    for i, tid in enumerate(all_ids):
        lines.append(f'        "{tid}" => Option.Some({i})')
    lines += ["        _ => Option.None", "    }", "}", ""]

    lines += [
        "/// Wallpaper slug for an Omarchy theme (`assets/omarchy/<slug>.jpg`), or \"\".",
        "pub fn theme_wallpaper_slug(i: u64) -> str {",
        "    match i {",
    ]
    for i, e in enumerate(entries):
        if e[3] == "omarchy":
            slug = e[0].replace("omarchy-", "")
            lines.append(f'        {n_default + i} => "{slug}"')
    lines += ['        _ => ""', "    }", "}", ""]

    lines += [
        "/// Maps a palette onto the player's AppTheme roles.",
        "pub fn theme_palette(i: u64) -> AppTheme {",
        "    match i {",
    ]
    for i, b in enumerate(BLOOD):
        lines.append(f"        {i} => {{ // {b['id']}")
        lines.append("            AppTheme {")
        for name, val in b["fields"]:
            if name == "light":
                lines.append(f"                light: {val}")
            else:
                lines.append(f"                {name}: ui.Color.from_rgb({val}u32, 1.0)")
        lines += ["            }", "        }"]

    for i, (tid, _, mode, _, v) in enumerate(entries):
        idx = n_default + i
        bg = hex_lit(v["--color-background"])
        card = hex_lit(v["--color-card"])
        accent = hex_lit(v["--color-accent"])
        border = hex_lit(v["--color-border"])
        inp = hex_lit(v["--color-input"])
        secondary = hex_lit(v["--color-secondary"])
        ring = hex_lit(v["--color-ring"])
        muted_fg = hex_lit(v["--color-muted-foreground"])
        fg = hex_lit(v["--color-foreground"])
        primary = hex_lit(v["--color-primary"])
        primary_fg = hex_lit(v["--color-primary-foreground"])
        secondary_fg = hex_lit(v["--color-secondary-foreground"])
        destructive = hex_lit(v["--color-destructive"])
        destructive_fg = hex_lit(v["--color-destructive-foreground"])
        light = "true" if mode == "light" else "false"
        lines += [
            f'        {idx} => {{ // {tid}',
            f"            let bg = {bg}",
            f"            let primary = {primary}",
            "            AppTheme {",
            f"                light: {light}",
            "                bg",
            f"                panel: {card}",
            f"                card: {card}",
            "                hover: ui.Color.over_srgb(bg, primary, 0.16)",
            f"                selected: {accent}",
            f"                border: {border}",
            f"                input: {inp}",
            f"                text: {fg}",
            f"                muted: {muted_fg}",
            f"                faint: ui.Color.over_srgb({muted_fg}, {fg}, 0.28)",
            "                primary",
            f"                primary_fg: {primary_fg}",
            f"                secondary: {secondary}",
            f"                secondary_fg: {secondary_fg}",
            "                accent: primary",
            f"                accent_fg: {primary_fg}",
            "                accent_soft: ui.Color.over_srgb(bg, primary, 0.18)",
            f"                destructive: {destructive}",
            f"                destructive_fg: {destructive_fg}",
            f"                ring: {ring}",
            "            }",
            "        }",
        ]
    lines += [
        "        _ => theme_palette(0u64),",
        "    }",
        "}",
        "",
    ]
    with open(OUT, "w") as fh:
        fh.write("\n".join(lines))
    print(
        f"wrote {OUT}: {len(all_ids)} themes "
        f"({n_default} default, {n_curated} curated, {n_omarchy} omarchy)"
    )


if __name__ == "__main__":
    main()
