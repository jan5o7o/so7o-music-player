# So7o Music (`apps/music-player-local`)

A purely local macOS music player written in Blood 0.0.30. Open one folder of
`mp3` / `flac` / `m4a` / `wav` files and play it: no server, no locker, no accounts, no
network. Synced lyrics come from a sidecar `.lrc`, the local SQLite cache, or an
automatic whisper.cpp transcription started the first time a track plays without cached
lyrics.

This is the local-only sibling of `apps/music-player` (which keeps the remote
remote locker). Both share the media/lyrics/cache core in `apps/music-player-core`.

## Layout

Three panes, left to right:

| Pane | Contents |
|---|---|
| Sidebar (232 pt, auto-collapsing under 940 pt window width) | Brand, **Open folder**, Library (**Songs / Recent / Albums / Artists**), saved **Playlists** (create with `+`, includes the default **Liked Songs** playlist), **Theme / Settings / About** rows, current folder path + Rescan |
| Center | View header with title, track/collection count and **Play all**; search field, sort (Title / Artist / Album) + direction, shuffle toggle; the track list or collection list; inline status line |
| Right (336 pt) | Now playing (art tile, title/artist/album, seek slider, transport, volume) and the synced **Lyrics** pane |

Current track is marked with the accent-tinted row and an animated equalizer while
playing. Rows show a small captions glyph when lyrics are already available, and a
spinning arc while a transcript is running. Clicking a row plays it; clicking the
current row toggles pause.

## Features

- **Open a folder** with the native folder picker. The scan is recursive: every subfolder
  under the opened folder is walked (hidden entries skipped, depth capped) and every
  mp3/flac/m4a/wav file is read for ID3v1/ID3v2/FLAC tags. A **Rescan** icon next to the
  folder path repeats the scan.
- **Library cache (SQLite)**: every scanned folder is persisted to
  `~/Library/Application Support/So7o Music/library.sqlite`
  (`tracks(path, folder, title, artist, album, genre, year, track, disc, added_at)` +
  `folders(folder)` + `play_stats(path, title, artist, album, plays, listened_ms, last_played)`;
  `track`/`disc` come from ID3 TRCK/TPOS and FLAC/Vorbis `tracknumber`/`discnumber`;
  `added_at` is the unix time the path was first scanned and is preserved across rescans).
  `Songs` lists the whole cached library, so opening another folder only adds/refreshes its
  tracks — tracks from earlier folders stay indexed, and playlists keep pointing to and
  playing their actual files after switching folders. Missing files are reported inline
  instead of failing silently. The last folder is remembered and reopened on launch.
- **Song info** — the info icon on every track row (full and compact lists) opens a centered modal with the file name, path, format, size, a **Locate in Finder** button, and editable tag fields (Title, Artist, Album, Genre, Year, Track #, Disc #). Save writes tags to the file for **MP3** (ID3v2.4, UTF-8) and **FLAC** (Vorbis comments) with atomic writes, and updates the library index for every format (M4A/WAV update library info only). Audio files are never deleted.
- **Duplicate handling**: duplicate copies are hidden from song lists automatically by default using a read-only content fingerprint (file size + first 8 KiB / last 4 KiB hash; metadata fallback). Nothing is ever deleted — audio files and library rows stay on disk. Settings → Library has a **Show duplicate songs** toggle plus a duplicate count, and the Library header has a duplicate button with count; hidden duplicates are excluded from Songs, Recent, Albums and Artists lists (playlists stay explicit).
- **Collections**: Albums and Artists are derived from tags; search and sort work across
  songs and inside opened collections.
- **Saved playlists** persisted in `~/.config/so7o-music/playlists.txt`: create in
  the sidebar, add a song with the row's `+` button. The picker is a scrollable dropdown of
  every playlist with a checkbox per playlist, so one song can be toggled into several
  playlists at once without closing the menu. Remove with `x` in an open playlist, delete
  from the playlist header. Playlists store absolute audio paths, so they keep working when
  the same folder is reopened.
- **Auto-transcribe**: when a track starts and no lyrics are cached and no `.lrc` sidecar
  exists, whisper.cpp runs locally (ffmpeg → 16 kHz mono WAV → `whisper-cli -ojf`) and the
  result is cached; the lyrics pane shows an inline "Transcribing lyrics…" status and the
  row shows a spinner, with no modal. A refresh button in the lyrics header forces a
  re-transcription. Repeated identical segments from whisper loops are capped at three.
- **Word-by-word lyrics**: enhanced LRC `<mm:ss.xx>` word timings highlight the sung words
  of the current line on a solid accent pill with accent-foreground bold text; the current
  line is 17 pt and wrapped to the pane width, neighbours are dimmed, and the window
  follows the active line.
- **Edit lyrics**: the pencil button in the Lyrics header opens a line editor for the
  current track (one field per line with its timestamp, **+ Line**, **Save**, **Cancel**).
  Saving rebuilds an LRC with the preserved/new line timestamps, stores it in the lyrics
  cache with source `edited`, re-interpolates word timing, and updates the display; empty
  lines are dropped. Works when the track has no lyrics yet (starts with one empty line).
- **Liked Songs**: default hearted-tracks playlist (legacy "Loved" migrates automatically), protected from deletion. Playback stats count a play only after more than one minute actually listened. **Settings → Reset** is a two-step checklist to clear Playback stats, Lyrics cache, Songs & library, Playlists, Themes, Wallpapers & backgrounds, or Everything without touching audio files.
- **Audio visualization**: semi-transparent borderless strip at the bottom of the now-playing/lyrics pane (no box, label or tooltip); click cycles the enabled types, hovering shows prev/next buttons on the right. 24 types: Wave, Bars, Pulse, VU meter + 20 experimental (Radial halo, Mirror waveform, Ferrofluid blobs, Cymatic rings, Wireframe terrain, Neon tunnel, Starfield vortex, Alien horizons, Lissajous knots, Raymarched fractal, CRT VHS glitch, Cassette deck, Weather diorama, Kinetic typography, Paper-cut parallax, LED matrix chase, Spectrogram, Voronoi glass, Vector laser, Stem-split stage). Settings → Now playing has Show toggle, opacity slider (default 25%), Random visualization on song change, and a two-column enable/disable checklist (All / Core / None; Core 4 default).
- **Compact view + menu bar**: hide to the menu bar with the brand chevron; left-clicking the menu-bar note toggles the compact window (hidden → 400 pt single-pane window anchored below the icon like a dropdown; visible → hides it). Tabs: Now Playing, Playlists, Library, Theme, Settings, About; Full view returns to the three-pane layout; right-click gives Show Compact View / Show Full View / Hide Window / Quit.
- **Random theme / wallpaper on song change**: checkboxes in the Themes and Wallpaper tabs.
- **Playback**: AVFoundation via `mac/audio_shim.m`; play/pause, previous/next, shuffle,
  seek and volume sliders; auto-advance when a track finishes.
- **Fully offline (macOS 26+, arm64)**: the release bundle is self-contained — whisper.cpp (`whisper-cli` + its
  dylibs), a speech model and LLVM libomp ship inside the app (`Contents/Resources/bin`,
  `models`, `licenses`) and audio is converted with macOS `/usr/bin/afconvert`, so automatic
  lyric transcription works with no Homebrew, no network and no install dependencies. Two
  release variants ship from the same source: **Standard** (bundled `ggml-base.en-q5_1`,
  ~60 MB) and **Bigger Lyrics Model** (bundled `ggml-small.en-q5_1`, ~190 MB, noticeably more
  accurate on music). (Marketplace `Pull` needs macOS Command Line Tools for
  `curl`/`git`/`sips`.)
- **Themes**: 46 built-in palettes — the player's own **Blood Dark**, **Blood Dark Red**
  and **Blood Light** defaults, plus all 43 schemes from the
  [hc-watchtower](../../../hc-watchtower) theme
  registry: the 20 curated schemes (GitHub Dark/Light, One Dark/Light, Dracula, Night Owl,
  Tokyo Night Dark/Light, Gruvbox Dark/Light, Nord, Solarized Dark/Light, Catppuccin
  Mocha/Latte, Everforest Dark/Light, Ayu Light, Rosé Pine Dawn, PaperColor Light) and the
  23 Omarchy palettes. The Theme view groups them under **tabs**: Blood · Curated · Omarchy ·
  Pulled (N). Pick one; it applies immediately and persists. On first launch (no saved
  theme) the player follows the macOS appearance: **Blood Dark** when dark, **Blood Light**
  when light.
- **Pull themes from themes.omarchy.org**: paste a marketplace theme slug (`harbordark`) or
  its URL (`https://themes.omarchy.org/themes/harbordark`) into the Theme view's pull field
  and press **Pull**. A detached job fetches the marketplace page, finds the theme's GitHub
  repo, clones it, reads `colors.toml` as the palette and collects **every** image in the
  repo's `backgrounds/` folder into `~/.cache/so7o-music/omarchy-themes/<slug>/`
  (downscaled to 1280 px JPEG via `sips`). The theme lands under the Pulled tab; its
  backgrounds appear in the Backgrounds list and can be picked individually.
- **Theme view tabs**: a top-level segmented switch **Themes | Wallpaper**. *Themes* has the
  Blood / Curated / Omarchy / Pulled category tabs and the theme list (each theme row shows a
  small image-count indicator when it ships backgrounds; the Pull field lives in the Pulled
  tab). *Wallpaper* shows everything for the active theme — Opacity slider, Adapt-to-theme
  checkbox and the Backgrounds list (No background, Omarchy theme backgrounds, 5 default
  backgrounds, Your backgrounds with Upload/delete) — so background controls are never buried
  under long theme lists.
- **Background list**: the Theme view has a **Backgrounds** panel with, in order:
  **No background** (solid theme surfaces), **Omarchy theme** (the active theme's own
  images: multiple bundled wallpapers for built-in Omarchy palettes — 98 images across the
  23 themes — and every file from a pulled theme's `backgrounds/`), **Default backgrounds** (five built-in wallpapers usable on any
  theme: Ember, Oxblood, Midnight, Moss, Dusk) and **Your backgrounds** — images the user
  uploaded with **Upload** (PNG/JPG, native picker, multiple files, downscaled to 1280 px
  JPEG). Uploaded backgrounds are saved in the app's Application Support data
  (`~/Library/Application Support/So7o Music/backgrounds/<stem>.jpg`), each has a delete
  (trash) control, and the choice persists. Clicking any row switches the wallpaper live.
- **Adapt colours to theme** checkbox (next to Wallpaper opacity): recolours the wallpaper
  toward the active palette — a duotone ramp from the theme background to its foreground
  pushed through the accent colour, mixed 72% with the original pixels so detail survives.
  Toggling it or switching themes re-grades the image. Persisted in `bg-adapt.txt`.
- **Wallpaper backdrop**: Omarchy palettes carry their theme wallpaper
  (`assets/omarchy/<slug>.jpg`, from hc-watchtower's Omarchy set) drawn behind translucent
  panes with a scrim. The Theme view has a **Wallpaper opacity** slider (0–100%, default
  30%) that controls how strongly the image blends through the UI (0 hides it, opaque
  theme surfaces). The value persists in `bg-opacity.txt`.

## Keyboard

| Key | Action |
|---|---|
| `Space` | Play / pause (starts the first visible track when nothing is playing) |
| `←` | Previous track in the current list |
| `→` | Next track in the current list |

## Files on disk

| Path | Purpose |
|---|---|
| `~/.cache/so7o-music/lyrics.sqlite` | Lyrics cache (`lyrics(path, lrc, synced, source)`; `source` = `stt` / `lrc`) |
| `~/.cache/so7o-music/stt/<ns>/` | One whisper job: `run.sh`, `out.json`, `done` / `failed`, `err.txt` |
| `~/.config/so7o-music/playlists.txt` | Saved playlists (`[playlist]` / `name=` / `path=` lines) |
| `~/.config/so7o-music/local-folder.txt` | Last opened folder |
| `~/.config/so7o-music/theme.txt` | Selected theme id (e.g. `blood-dark`, `github-dark`, `omarchy-lupine`) |
| `~/.config/so7o-music/bg-opacity.txt` | Wallpaper blend strength, 0–100 percent (default 30) |
| `~/.config/so7o-music/bg-adapt.txt` | `1` when Adapt colours to theme is on |
| `~/Library/Application Support/So7o Music/library.sqlite` | Scanned-track library cache (paths + tags + folders) |
| `~/Library/Application Support/So7o Music/backgrounds/<stem>.jpg` | User-uploaded background library (deletable in the Theme view) |
| `~/Library/Application Support/So7o Music/omarchy-themes/<slug>/` | Pulled marketplace themes: `colors.toml`, `page.html`, `meta.txt`, `backgrounds/*.jpg`, `selected.txt` |
| `~/.cache/so7o-music/omarchy-pull/<ns>/` | One marketplace pull job: `run.sh`, `page.html`, `slug.txt`, `done` / `failed`, `log.txt` |
| `~/.config/so7o-music/bg-builtin.txt` | Stem of the selected default background |
| `~/.config/so7o-music/bg-none.txt` | `1` when No background is selected |
| `~/.config/so7o-music/bg-user.txt` | Stem of the selected uploaded background |

Environment overrides (legacy `EARL_*` names are still accepted; first launch migrates
`~/.config/earl-music-player` and `~/.cache/earl-music-player` to `so7o-music`):
`SO7O_MUSIC_DIR` (folder to open instead of the remembered one),
`SO7O_MUSIC_STT_MODEL` (whisper ggml model path), `SO7O_MUSIC_APPEARANCE` (`dark` or `light`, overrides
the macOS appearance for first launch), `SO7O_MUSIC_OMARCHY_DIR` (folder holding
`<slug>.jpg` wallpapers; otherwise the app looks in `apps/music-player-local/assets/omarchy`
and `assets/omarchy` relative to the working directory or `argv[0]`).

STT needs `ffmpeg` and `whisper-cli` on `/opt/homebrew/bin` and a model in
`~/.cache/so7o-music/models` or `~/Library/Application Support/So7o Music/models`
(`ggml-base.en-q5_1.bin`, `ggml-small.en-q5_1.bin`, `ggml-large-v3-turbo-q5_0.bin`).
Without a model the lyrics pane reports it inline; playback still works.
Two release variants are produced from the same source by model:
**Standard** bundles `ggml-base.en-q5_1.bin` (60 MB) and **Bigger Lyrics Model** bundles
`ggml-small.en-q5_1.bin` (190 MB, much better lyric accuracy on music).
`SO7O_MUSIC_STT_MODEL` overrides the model at runtime and the whisper job derives the
matching DTW preset from the model filename (`base.en`, `small.en`, `large.v3.turbo`, …)
for word-level timings. `make-app.sh` accepts `SO7O_VARIANT=standard|bigger` (or
`SO7O_MODEL_NAME=…`) and `make-all.sh` builds both variants.

## Source layout

| File | Role |
|---|---|
| `src/main.blood` | State, `draw` three-pane UI, `on` update (playback, lyrics, playlists, themes, transcription poll), window shell, startup |
| `src/stt.blood` | Whisper JSON → enhanced LRC (token merge, DTW timings, annotation stripping, repeat cap), job script, model lookup |
| `src/playlists.blood` | Saved playlists, last folder, theme/opacity preference files + tests |
| `src/marketplace.blood` | Pulled theme model, `colors.toml` / marketplace page palette parsing, pulled theme + user background loading, wallpaper colour adaption, legacy data migration |
| `src/library_db.blood` | SQLite library index (`library.sqlite`): save a scanned folder, load the whole cached library, folder stats and on-disk size helpers |
| `tools/publish-public.sh` + `tools/public/` | Export a clean public repo tree (`apps/music-player-local` + `apps/music-player-core`) with public README, attributions, workspace and `.gitignore` |
| `src/ui_kit.blood` | `AppTheme` roles and BloodUI-adapted `ui.app` components: buttons (variants/sizes/icon), badge, tabs, checkbox, chip, separator, themed slider, icon canvas helpers |
| `src/themes.blood` | Generated 46-theme palette table + wallpaper slugs (`tools/gen_themes.py`) |
| `src/icons.blood` | Generated Lucide icon polylines + icon/spinner painters (`tools/gen_icons.py`) |
| `mac/audio_shim.{h,m}` | AVPlayer-backed `blood_audio_*` FFI service (copied from `apps/music-player`) |
| `icons/*.svg` | Lucide sources (ISC License, `icons/LICENSE`) |
| `assets/omarchy/<slug>/*.jpg` | Multiple Omarchy theme backgrounds per built-in theme (98 images, 1280 px JPEG, attribution in `assets/omarchy/README.md`) |
| `tools/gen_icons.py`, `tools/gen_themes.py`, `tools/gen_backgrounds.py` | Generators for icons, theme palettes and the 5 default backgrounds |
| `tools/fetch_omarchy_backgrounds.py` | Fetch/downscale the 23 built-in Omarchy themes' backgrounds from Omarchy v4.5.0 |

Shared modules used from `apps/music-player-core`: `scan_folder`, `load_local_tags`,
`Track` / `Group`, `parse_lrc`, `active_line`, `sung_words`, `words_span`, `fmt_time`,
`matching`, `sort_indices`, `groups_for`, `rand_index`, `cache_get`, `cache_put`,
`cache_lyric_paths`.

UI components follow the [BloodUI](https://blood-ui.com) registry vocabulary (shadcn-style
tokens, button variants, badge, tabs, checkbox, separator, progress/slider, input, card). The registry
targets BloodUI's own `bloodui` engine; this app carries the same tokens and component
shapes as `ui.app` helpers so it keeps the native `ui.app` Runner window and AVFoundation
service. Icons are real Lucide glyphs (ISC), flattened to stroke polylines and painted on
`ui.canvas` — no emoji or system symbol substitutes. See `DESIGN.md` and `PRODUCT.md`.

## Build, test, run

```sh
export PATH="$HOME/.blood/bin:$PATH"
blood check apps/music-player-local
blood lint  apps/music-player-local     # 0 findings expected
blood test  apps/music-player-local
blood build music_player_local.main -o ./music-player-local
SO7O_MUSIC_DIR="$HOME/Music" ./music-player-local &
```

Regenerate generated sources after editing icons or themes:

```sh
cd apps/music-player-local
python3 tools/gen_icons.py      # icons/*.svg -> src/icons.blood
python3 tools/gen_themes.py     # Blood defaults + hc-watchtower site/themes.{css,json} -> src/themes.blood
python3 tools/gen_backgrounds.py       # 5 built-in default backgrounds -> assets/backgrounds/
python3 tools/fetch_omarchy_backgrounds.py  # Omarchy v4.5.0 theme backgrounds -> assets/omarchy/<slug>/
```

## Network

The player itself is local (folders, playback, lyrics cache, STT, playlists). The only
network use is the explicit **Pull** action in the Theme view, which runs `curl` (marketplace
page), `git clone --depth 1` (theme repo) and `sips` (background downscaling) on the host.


## System requirements

| | Requirement |
|---|---|
| Architecture | **Apple silicon (arm64) only** — the app binary, whisper-cli and every bundled dylib/plugin are thin arm64 Mach-O; no Intel/x86_64 or Rosetta build |
| macOS | **macOS 26.0 (Tahoe) or newer** for the shipped offline build |
| Why 26.0 | The player binary itself is built with `minos 15.0`, but the bundled transcription stack (`whisper-cli`, `libwhisper.1.dylib`, `libggml.0.dylib`, `libggml-base.0.dylib`, the ggml plugins and `libomp.dylib`) is built with `minos 26.0` (Homebrew bottles from the macOS 26 SDK). `make-app.sh` sets `LSMinimumSystemVersion = 26.0` to match what actually loads |
| Older macOS | Running from source (`blood build`) works from macOS 15.0+ for playback/lyrics cache/themes/backgrounds; transcription then needs a locally built whisper.cpp on that OS (the bundled 26.0 binaries will not load). Supporting macOS 15–25 offline would require rebuilding whisper.cpp + ggml + libomp with an older `MACOSX_DEPLOYMENT_TARGET` |

## Release build for macOS

```sh
apps/music-player-local/make-all.sh
```

Builds both binaries attached to one release (each runs `make-app.sh`):

| Build | Bundled model | Artifacts (`dist/`) |
|---|---|---|
| Standard (`SO7O_VARIANT=standard`) | `ggml-base.en-q5_1.bin` (~60 MB) | `So7o Music.app`, `So7o-Music-0.2.1.dmg`, `So7o-Music-0.2.1.zip` |
| Bigger Lyrics Model (`SO7O_VARIANT=bigger`) | `ggml-small.en-q5_1.bin` (~190 MB) | `So7o Music (Bigger Lyrics Model).app`, `So7o-Music-0.2.1-BiggerLyricsModel.dmg`, `So7o-Music-0.2.1-BiggerLyricsModel.zip` |

To build one binary: `apps/music-player-local/make-app.sh` (Standard) or
`SO7O_VARIANT=bigger apps/music-player-local/make-app.sh`; `SO7O_MODEL_NAME=…` overrides
the model file. The build machine needs macOS 26 on Apple silicon, Xcode Command Line
Tools, Homebrew `whisper-cpp`, `ggml`, `libomp`, `librsvg` and `python3` (override with
`SO7O_WHISPER_CLI` / `SO7O_LIBWHISPER` / `SO7O_LIBGGML` / `SO7O_LIBGGML_BASE` /
`SO7O_LIBOMP`); the model is copied from `~/.cache/so7o-music/models`,
`~/Library/Application Support/So7o Music/models` or `.stt-cache/`, or downloaded once
from Hugging Face (network needed for the first build).

The bundle carries the release binary (`Contents/MacOS/So7o Music`), the generated app icon
(`Contents/Resources/AppIcon.icns`), every bundled Omarchy theme background
(`Contents/Resources/omarchy/<slug>/`), the 5 built-in default backgrounds
(`Contents/Resources/backgrounds/`), the self-contained STT engine and model
(`Contents/Resources/bin/whisper-cli` + dylibs, `Contents/Resources/models/<variant model>`,
with their licenses under `Contents/Resources/licenses/`), the Lucide license and copies of
`README.md`, `DESIGN.md` and `PRODUCT.md`. It is ad-hoc signed (`codesign --force --deep --sign -`); on another Mac
Gatekeeper blocks first launch (no Developer ID/notarisation here): open **System Settings →
Privacy & Security**, scroll to **Security**, click **Open Anyway** for the blocked
*"So7o Music"* entry, authenticate and confirm; or clear the flag with
`xattr -dr com.apple.quarantine "/Applications/So7o Music.app"`. The public README's Install
section carries the full step-by-step (and the Files & Folders note: the app only reads
folders picked with Open folder). Public screenshots live in `tools/public/`
(`screenshot.png` full view, `screenshot-compact.png`, `screenshot-themes.png`,
`screenshot-settings.png`) and are copied to `assets/` by `publish-public.sh`.

The app itself needs no install dependencies: the release bundle includes the whisper engine,
dylibs and model, and uses macOS `afconvert` to decode audio for STT. (macOS Command Line
Tools are needed by the marketplace `Pull` action for `curl`/`git`/`sips`.)

Regenerate after source changes with the same script; it rebuilds the icon with
`rsvg-convert`/`sips`/`iconutil`, signs the bundle, and recreates the DMG and ZIP.


## Settings & About views

Sidebar footer rows open two center views:

- **Settings** — **Library** counts (tracks, scanned folders, playlists, cached lyrics,
  themes), a **Scanned folders** list (from `library.sqlite`'s `tracks.folder` grouping;
  each row shows the folder name, its parent path, per-folder track count and a Rescan
  current folder button), **Listening stats** (total plays, listening time, unique tracks,
  most played, top artists) and **Storage** sizes: `library.sqlite`, `lyrics.sqlite` and
  total app data under Application Support, plus background and pulled-theme counts. The
  paths are shown under each size.
- **About** — the maker link ([jan.so7o.dev](https://jan.so7o.dev)), source/release link
  ([github.com/jan5o7o/so7o-music-player](https://github.com/jan5o7o/so7o-music-player)),
  theme links ([themes.omarchy.org](https://themes.omarchy.org/),
  [hc-watchtower.so7o.app](https://hc-watchtower.so7o.app/)) and the tech/libraries used (Blood, AVFoundation, whisper.cpp + afconvert, SQLite, Lucide,
  BloodUI, hc-watchtower), with external-link rows opened via `/usr/bin/open`.

## Public release repository

The upstream development repository stays private; the public repo
`jan5o7o/so7o-music-player` contains only the player and its core. To assemble and
update the public tree:

```sh
export PATH="$HOME/.blood/bin:$PATH"
apps/music-player-local/tools/publish-public.sh ../so7o-music-player --check
```

The script rsyncs `apps/music-player-local` (without `dist/`) and
`apps/music-player-core`, installs the public `README.md`, `ATTRIBUTIONS.md`,
`workspace.blood` and `.gitignore` from `apps/music-player-local/tools/public/`, refreshes
`package.lock`, optionally runs `blood check && blood lint && blood test`, and prints the
`git init` / `gh repo create jan5o7o/so7o-music-player --public ...` commands for a new
checkout (or commit/push steps for an existing one). The export strips the private
locker/HTTP core client and runs a leak guard before writing the tree. Public release
binaries belong on one GitHub Release per version, built with `make-all.sh`: both the
Standard (`ggml-base.en-q5_1`) and Bigger Lyrics Model (`ggml-small.en-q5_1`) DMG/ZIP
are attached to the same release tag.

## Future considerations

Metadata lookup services (MusicBrainz, AcoustID/Chromaprint, iTunes Search, Deezer,
Discogs) were evaluated but are **not implemented**. See
[`METADATA-LOOKUP.md`](METADATA-LOOKUP.md) for the comparison, limits, keys, guardrails
and recommendation; the app stays offline-first and local song-info editing comes first.

## Known limits

- One folder at a time; tracks outside the open folder don't appear (playlists still hold
  their paths for later).
- Pulled themes have no delete affordance yet; remove their folder under
  `~/.cache/so7o-music/omarchy-themes/` and restart.
- A pull copies the whole theme repo once (themes with large `backgrounds/` can take a few
  seconds); the clone temp directory is removed after copying.
- Uploading backgrounds converts with `sips` (JPG/PNG/TIFF/BMP); WebP uploads may be
  refused by the picker.
- No embedded cover-art extraction — the now-playing tile is a neutral drawn placeholder.
- No repeat mode; shuffle and auto-advance only.
- Old cached whisper transcripts keep any repetition whisper produced before the repeat
  cap; press the refresh button in the lyrics header to re-transcribe one track.
- Omarchy wallpapers are decoded in pure Blood on the theme switch (a short pause the
  first time a palette is picked); the image is drawn at the default 1120×760 window
  size and centred when resized.
