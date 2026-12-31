# So7o Music

A purely local macOS music player, written in [Blood](https://blood-lang.org).
Open a folder of mp3 / flac / m4a / wav files and play it: no server, no locker,
no accounts, no streaming. Synced lyrics are transcribed on this Mac with
whisper.cpp the first time a track plays without cached lyrics, and can be
edited in the app.

By [Jan So7o](https://jan.so7o.dev).

![So7o Music — themes, wallpaper, now playing and synced lyrics](assets/screenshot.png)

<img src="assets/screenshot-compact.png" width="380" alt="So7o Music compact view — 400 pt single-pane with tabs, now playing, synced lyrics and audio visualization">

> This repository is the public release mirror of the player. It contains only
> the macOS app (`apps/music-player-local`) and the shared media/lyrics/cache
> core it needs (`apps/music-player-core`).

## Features

- **Open folder, scan recursively** — every subfolder is walked and every
  mp3/flac/m4a/wav file is read for ID3v1/ID3v2/FLAC tags. A **Rescan** control
  next to the folder path repeats the scan.
- **SQLite library cache** — scanned folders are stored under
  `~/Library/Application Support/So7o Music/library.sqlite`, so the library and
  saved playlists keep pointing to real files even after switching folders.
- **Playlists** — auto collections (Albums, Artists) plus user playlists with a
  multi-select checkbox dropdown to add one song to several playlists at once; the
  now-playing section has a heart button wired to the default **Loved** playlist and an
  add-to-playlist button. Album view follows original disc/track order, not alphabetical.
- **Recent** — a library view of recently added songs, newest first, grouped by date.
- **Track lists** — every list shows Plays and Loved columns and sorts by Title, Plays or
  Loved (plus Recent / Album order in those views); now-playing artist and album links open
  their song lists with a Back button; hover tooltips sit next to the hovered control.
- **Stats** — Settings shows total plays, listening time, unique tracks played, most
  played tracks and top artists (with scanned folders and database sizes). A play counts
  only after listening to a track for over a minute.
- **Reset center** — Settings → Reset: a two-step checklist clears selected app data
  (Playback stats, Lyrics cache, Songs & library, Playlists, Themes, Wallpapers &
  backgrounds, or Everything). Audio files are never deleted; Liked Songs stays and is
  protected from deletion.
- **Audio visualization** — optional live strip at the bottom of the now-playing/lyrics
  pane (Settings → Now playing), synced to the song: Wave, Bars, Pulse, VU meter; click
  it to cycle types and None.
- **Random theme / wallpaper on song change** — toggle in the Themes and Wallpaper tabs.
- **Compact view + menu bar** — hide to the menu bar (chevron in the sidebar brand row);
  clicking the menu-bar music note opens a 400 pt compact single-pane view with tabs
  Lyrics, Playlists, Library, Theme, Settings, About. **Full view** returns to the
  three-pane layout; right-click the note for Show Compact View / Show Full View / Quit.
- **Auto-transcribed, editable lyrics** — whisper.cpp runs locally on first
  play when nothing is cached; synced lyrics highlight word by word. A sidecar
  `.lrc` next to the audio or the SQLite cache can supply lyrics; the pencil
  button edits the current lyrics line by line and saves the updated LRC.
- **Themes** — Blood Dark, Blood Dark Red and Blood Light defaults plus 43
  schemes from hc-watchtower (curated + Omarchy), under Blood / Curated /
  Omarchy / Pulled tabs; a top-level **Themes | Wallpaper** switch keeps wallpaper
  and background controls separate and always discoverable (rows show a background
  count hint).
- **Backgrounds** — No background, all of the theme's Omarchy background images (the 23 built-in Omarchy themes ship multiple each), five built-in
  default backgrounds (Ember, Oxblood, Midnight, Moss, Dusk) and a list of your
  own uploaded backgrounds (saved in Application Support, deletable). A
  wallpaper opacity slider and an **Adapt to theme** colour-adapt checkbox
  control how the image blends with the palette.
- **Marketplace pull** — pull themes from
  [themes.omarchy.org](https://themes.omarchy.org) by slug or URL; the palette
  and every image in the theme repo's `backgrounds/` folder are downloaded and
  offered as background choices.
- **Settings & About** — Settings shows Library counts, scanned folders (folder name,
  parent path, track count), listening stats and DB/storage sizes; About links the maker,
  source repo and tech stack. The list auto-scrolls
  to the currently playing song (wheel/arrow/PageUp/PageDown/Home/End), and the background
  is cover-fitted and adapts on resize. The left sidebar collapses under 940 pt width with
  a PanelLeft show/hide button; in compact mode it overlays the content with a scrim
  instead of pushing it.

The release bundle is fully offline and dependency-free: it embeds `whisper-cli`, its
dylibs and a whisper ggml model, and decodes audio with macOS `afconvert`.

## Install

Two release variants are published from the same code; they differ only in the bundled
lyric-transcription model:

| Release | Bundled model | DMG / ZIP | Best for |
|---|---|---|---|
| **v0.2.0** (Standard) | `ggml-base.en-q5_1` (~60 MB) | `So7o-Music-0.2.0.dmg` / `.zip` | smaller download, faster transcription |
| **v0.2.0-better-lyrics** (Better Lyrics) | `ggml-small.en-q5_1` (~190 MB) | `So7o-Music-0.2.0-BetterLyrics.dmg` / `.zip` | noticeably better lyric accuracy on music |

Download either variant's `.dmg` from
[Releases](https://github.com/jan5o7o/so7o-music-player/releases), open it and drag
**So7o Music** to Applications. Install one variant at a time (both use the same app name
and data folder). Ad-hoc signed: on another Mac use right-click → Open the first time.

**Requirements:** Apple silicon (arm64) only, **macOS 26.0 (Tahoe) or newer**. The
player binary itself targets macOS 15, but the bundled whisper.cpp / ggml / libomp
transcription stack (built from Homebrew bottles on the macOS 26 SDK) has a minimum of
macOS 26.0, so the offline release requires 26.0+. Intel Macs and Rosetta are not
supported.

The release bundle is self-contained for transcription (bundled `whisper-cli`, its
dylibs and the variant's whisper model; audio decoded with macOS `afconvert`). When run
from source it falls back to Homebrew `whisper-cli`/`ffmpeg` and models in
`~/.cache/so7o-music/models` or `~/Library/Application Support/So7o Music/models`.
`SO7O_MUSIC_STT_MODEL` overrides the model path; the job picks the matching DTW preset from
the model filename (`base.en`, `small.en`, `large.v3.turbo`, …).

## Build from source

Requires Blood 0.0.25 on `PATH` (`~/.blood/bin`):

```sh
export PATH="$HOME/.blood/bin:$PATH"
blood check
blood lint          # 0 findings expected
blood test
apps/music-player-local/make-all.sh
```

`make-all.sh` builds both release variants. Each runs `make-app.sh` with
`SO7O_VARIANT=standard|better`, assembles the app bundle under `dist/`, signs it ad-hoc,
and writes the DMG + ZIP:

```sh
apps/music-player-local/make-app.sh                    # Standard (base.en)
SO7O_VARIANT=better apps/music-player-local/make-app.sh # Better Lyrics (small.en)
```

Building needs macOS 26 on Apple silicon, Blood 0.0.25, Xcode Command Line Tools and
Homebrew `whisper-cpp`, `ggml`, `libomp`, `librsvg` and `python3` (override binary paths with
`SO7O_WHISPER_CLI` / `SO7O_LIBWHISPER` / `SO7O_LIBGGML` / `SO7O_LIBGGML_BASE` / `SO7O_LIBOMP`);
the model is copied from `~/.cache/so7o-music/models`,
`~/Library/Application Support/So7o Music/models`, or downloaded from
`huggingface.co/ggerganov/whisper.cpp` at build time (network needed for the first build).

## Privacy & network

The player is offline by design: opening folders, playback, lyrics cache/transcription,
themes, wallpapers, playlists and stats never touch the network. The only network action
is the explicit **Pull** button in the Theme view, which fetches a theme from
themes.omarchy.org via `curl`/`git`.

## Layout

- `apps/music-player-local` — the macOS player (Blood + `ui.app`, AVFoundation
  audio shim, whisper.cpp STT, Lucide icons, BloodUI-style components, themes,
  marketplace pull, release packaging).
- `apps/music-player-core` — platform-independent media/tag/LRC/cache helpers
  shared by the player.
- Per-app docs: `apps/music-player-local/README.md`, `DESIGN.md`, `PRODUCT.md`.

## Tech

Blood · `ui.app` · AVFoundation · whisper.cpp + bundled ggml model (afconvert audio decode; ffmpeg for source builds) · SQLite (bsqlite) ·
[Lucide](https://lucide.dev) icons · [BloodUI](https://blood-ui.com) component
vocabulary · [hc-watchtower](https://jan.so7o.dev) palettes and Omarchy
wallpapers.

## License

No license has been chosen yet for original So7o Music code; all rights reserved.
Third-party components keep their own licenses — see [ATTRIBUTIONS.md](ATTRIBUTIONS.md)
and the license texts bundled in the app under `Contents/Resources/licenses/`.
