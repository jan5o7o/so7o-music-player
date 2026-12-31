#!/usr/bin/env python3
"""Fetch every background image for the 23 built-in Omarchy themes from the
Omarchy repository (https://github.com/basecamp/omarchy, MIT) and store them
downscaled as `assets/omarchy/<slug>/<stem>.jpg`.

Usage: python3 tools/fetch_omarchy_backgrounds.py [tag]
Default tag: v4.5.0 (before Omarchy moved backgrounds to the theme packages;
that tag ships every classic theme with multiple 4K backgrounds). Requires
`magick` (ImageMagick) with WebP support.
"""
import json
import os
import subprocess
import sys
import tempfile
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
APP = os.path.dirname(HERE)
OUT = os.path.join(APP, "assets", "omarchy")
TAG = sys.argv[1] if len(sys.argv) > 1 else "v4.5.0"
REPO = "omacom/omarchy"
SLUGS = [
    "catppuccin-latte", "catppuccin", "ethereal", "everforest", "flexoki-light",
    "gruvbox", "hackerman", "jade-horse", "kanagawa", "last-horizon", "lumon",
    "lupine", "matte-black", "miasma", "nord", "retro-82", "ristretto",
    "rose-pine", "solitude", "starship", "tokyo-night", "vantablack", "white",
]


def get(url):
    req = urllib.request.Request(url, headers={"User-Agent": "so7o-music-fetch"})
    with urllib.request.urlopen(req, timeout=120) as resp:
        return resp.read()


def main():
    tree = json.loads(get(f"https://api.github.com/repos/{REPO}/git/trees/{TAG}?recursive=1"))
    paths = [
        x["path"] for x in tree.get("tree", [])
        if x.get("type") == "blob"
        and x["path"].startswith("themes/")
        and "/backgrounds/" in x["path"]
        and "/intros/" not in x["path"]
        and x["path"].rsplit(".", 1)[-1].lower() in ("jpg", "jpeg", "png", "webp")
    ]
    by_slug = {}
    for p in paths:
        parts = p.split("/")
        if len(parts) != 4 or parts[1] not in SLUGS:
            continue
        by_slug.setdefault(parts[1], []).append((parts[3], p))
    total = 0
    for slug in SLUGS:
        files = sorted(by_slug.get(slug, []))
        dest_dir = os.path.join(OUT, slug)
        os.makedirs(dest_dir, exist_ok=True)
        for name, path in files:
            stem = os.path.splitext(name)[0]
            stem = "".join(c if c.isalnum() or c in "-_." else "-" for c in stem)
            dest = os.path.join(dest_dir, stem + ".jpg")
            url = f"https://raw.githubusercontent.com/{REPO}/{TAG}/{path}"
            data = get(url)
            with tempfile.NamedTemporaryFile(suffix="." + path.rsplit(".", 1)[-1], delete=False) as fh:
                fh.write(data)
                tmp = fh.name
            try:
                subprocess.run(
                    ["magick", tmp, "-resize", "1280x1280>", "-quality", "82", dest],
                    check=True,
                )
            finally:
                os.remove(tmp)
            total += 1
            print(f"{slug}/{stem}.jpg")
        print(f"-- {slug}: {len(files)} backgrounds")
    print(f"wrote {total} backgrounds for {len([s for s in SLUGS if by_slug.get(s)])} themes")


if __name__ == "__main__":
    main()
