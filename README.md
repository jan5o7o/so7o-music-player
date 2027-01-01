# So7o Music

A purely local macOS music player, written in [Blood](https://blood-lang.org).
Open a folder of mp3 / flac / m4a / wav files and play it: no server, no locker,
no accounts, no streaming. Synced lyrics are transcribed on this Mac with
whisper.cpp the first time a track plays without cached lyrics, and can be
edited in the app.

By [Jan So7o](https://jan.so7o.dev).

![So7o Music — full view with library, now playing and synced lyrics](assets/screenshot.png)

<p>
  <img src="assets/screenshot-compact.png" width="360" alt="So7o Music compact view — 400 pt single-pane with tabs, now playing, synced lyrics and audio visualization">
  <img src="assets/screenshot-settings.png" width="520" alt="So7o Music settings — library counts, scanned folders, listening stats and storage">
</p>

![So7o Music — themes and wallpaper views](assets/screenshot-themes.png)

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
  now-playing section has a heart button wired to the default **Liked Songs** playlist and an
  add-to-playlist button. Album view follows original disc/track order, not alphabetical.
- **Recent** — a library view of recently added songs, newest first, grouped by date.
- **Track lists** — every list shows Plays and Liked columns and sorts by Title, Plays or
  Liked (plus Recent / Album order in those views); now-playing artist and album links open
  their song lists with a Back icon button; hover tooltips sit next to the hovered control.
  **Play all** and **Back** in the song-list header are icon-only buttons.
- **Stats** — Settings shows total plays, listening time, unique tracks played, most
  played tracks and top artists (with scanned folders and database sizes). A play counts
  only after listening to a track for over a minute.
- **Song info** — the info icon on each track row opens a centered modal with file path/format/size, **Locate in Finder**, and editable Title/Artist/Album/Genre/Year/Track/Disc. Saving writes real tags for MP3 (ID3v2.4) and FLAC (Vorbis comment) files atomically and updates the library index for all formats; audio files are never deleted.
- **Duplicate handling** — duplicate copies are hidden from song lists automatically by default using a read-only content fingerprint (size + head/tail hash; metadata fallback). **No files or index rows are ever deleted** for dedup; toggle **Show duplicate songs** in Settings → Library (with duplicate count) or the Library header button to see them. Songs/Recent/Albums/Artists lists dedup; explicit playlists are left as-is.
- **Reset center** — Settings → Reset: a two-step checklist clears selected app data
  (Playback stats, Lyrics cache, Songs & library, Playlists, Themes, Wallpapers &
  backgrounds, or Everything). Audio files are never deleted; Liked Songs stays and is
  protected from deletion.
- **Audio visualization** — optional live visualization drawn semi-transparently over the
  now-playing/lyrics pane background with no box, label or tooltip (Settings → Now
  playing toggles it and sets its 0–100% opacity, default 25%). Synced to the song's
  spectrum. 24 types: core **Wave, Bars, Pulse, VU meter** plus 20 experimental types —
  Radial halo, Mirror waveform, Ferrofluid blobs, Cymatic rings, Wireframe terrain,
  Neon tunnel, Starfield vortex, Alien horizons, Lissajous knots, Raymarched fractal,
  CRT VHS glitch, Cassette deck, Weather diorama, Kinetic typography, Paper-cut
  parallax, LED matrix chase, Spectrogram, Voronoi glass, Vector laser, Stem-split
  stage. Settings has a two-column checklist to enable/disable each type in the cycle
  (All / Core / None presets; Core 4 enabled by default) plus **Random visualization on
  song change**. Clicking the visualization cycles the enabled types; hovering reveals
  prev/next buttons on the right; hiding it is Settings-only.
- **Random theme / wallpaper on song change** — toggle in the Themes and Wallpaper tabs.
- **Compact view + menu bar** — hide to the menu bar (chevron in the sidebar brand row).
  Left-clicking the menu-bar cassette icon toggles the compact view: visible hides it;
  hidden opens a 400 pt compact single-pane window anchored just below the icon like a
  dropdown, with tabs Now Playing, Playlists, Library, Theme, Settings, About. **Full view**
  returns to the three-pane layout; right-click the icon for Show Compact View / Show
  Full View / Hide Window / Quit.
- **Auto-transcribed, editable lyrics** — whisper.cpp runs locally on first
  play when nothing is cached; synced lyrics highlight word by word, with the
  current line shown larger and the sung words on a solid accent pill. A sidecar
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

Each release ships both builds of the same app together on the same release page; they
differ only in the bundled lyric-transcription model:

| Build | Bundled model | DMG / ZIP | Best for |
|---|---|---|---|
| **Standard** (v0.2.1) | `ggml-base.en-q5_1` (~60 MB) | `So7o-Music-0.2.1.dmg` / `.zip` | smaller download, faster transcription |
| **Bigger Lyrics Model** (v0.2.1) | `ggml-small.en-q5_1` (~190 MB) | `So7o-Music-0.2.1-BiggerLyricsModel.dmg` / `.zip` | noticeably better lyric accuracy on music |

1. Download either `.dmg` (or `.zip`) from the
   [Releases](https://github.com/jan5o7o/so7o-music-player/releases) page.
2. Open the `.dmg` and drag **So7o Music** into **Applications** (or unzip and move
   the app there). Install one build at a time — both use the same app name and the
   same data folder under `~/Library/Application Support/So7o Music`
   and `~/.config/so7o-music`.
3. Open **So7o Music** from Applications (see the first-launch note below).

**Requirements:** Apple silicon (arm64) only, **macOS 26.0 (Tahoe) or newer**. The
player binary itself targets macOS 15, but the bundled whisper.cpp / ggml / libomp
transcription stack (built from Homebrew bottles on the macOS 26 SDK) has a minimum of
macOS 26.0, so the offline release requires 26.0+. Intel Macs and Rosetta are not
supported.

### First launch: macOS Security & Privacy settings

The app is **ad-hoc signed** — there is no paid Apple Developer ID and no
notarisation — so a build downloaded from GitHub is quarantined and macOS refuses
it the first time:

> "So7o Music" can't be opened because Apple cannot check it for malicious software.

…or *"… cannot be opened because the developer cannot be verified."* This is
expected for an independent, offline build whose source is right here in this
repository. Nothing is wrong with the app; macOS just needs your OK.

**Allow it from System Settings (recommended):**

1. Try to open the app once (double-click **So7o Music** in Applications) and
   dismiss the warning with **Done**.
2. Open **System Settings → Privacy & Security**.
3. Scroll down to the **Security** section. macOS now lists
   *"So7o Music" was blocked from use because it is not from an identified
   developer.* Click **Open Anyway**.
4. Enter your password (or Touch ID) and confirm with **Open Anyway** / **Open**.
   The app opens and is allowed from then on.

On some macOS versions the same **Open Anyway** button appears directly in the
blocking dialog, and the setting is under **Privacy & Security → General** — if
you don't see the entry, try opening the app again and check both places.

**Alternative: clear the quarantine flag from Terminal:**

```sh
xattr -dr com.apple.quarantine "/Applications/So7o Music.app"
```

Then open the app normally. You can also right-click (Control-click) the app in
Applications → **Open** → **Open** in the warning dialog; on macOS 26 the Security
pane step above is the reliable route.

**Files & Folders permission (only when asked).** The player reads only audio
files inside folders you choose yourself with **Open folder**. If that folder
sits in Documents, Desktop, Downloads, iCloud Drive or an external disk, macOS
may prompt *"So7o Music would like to access files in …"* — allow it, or manage it
later under **Privacy & Security → Files & Folders**. No Camera, Microphone,
Accessibility or Screen Recording permission is needed, and the app never
requests network access on its own (only the explicit **Pull** button in the
Theme view goes online).

The release bundle is self-contained for transcription (bundled `whisper-cli`, its
dylibs and the variant's whisper model; audio decoded with macOS `afconvert`). When run
from source it falls back to Homebrew `whisper-cli`/`ffmpeg` and models in
`~/.cache/so7o-music/models` or `~/Library/Application Support/So7o Music/models`.
`SO7O_MUSIC_STT_MODEL` overrides the model path; the job picks the matching DTW preset from
the model filename (`base.en`, `small.en`, `large.v3.turbo`, …).

## Build from source

Requires Blood 0.0.30 on `PATH` (`~/.blood/bin`):

```sh
export PATH="$HOME/.blood/bin:$PATH"
blood check
blood lint          # 0 findings expected
blood test
apps/music-player-local/make-all.sh
```

`make-all.sh` builds both binaries for one release. Each runs `make-app.sh` with
`SO7O_VARIANT=standard|better`, assembles the app bundle under `dist/`, signs it ad-hoc,
and writes the DMG + ZIP:

```sh
apps/music-player-local/make-app.sh                    # Standard (base.en)
SO7O_VARIANT=bigger apps/music-player-local/make-app.sh # Bigger Lyrics Model (small.en)
```

Building needs macOS 26 on Apple silicon, Blood 0.0.30, Xcode Command Line Tools and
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

## Future considerations

Optional metadata lookup services (MusicBrainz, AcoustID/Chromaprint, iTunes Search,
Deezer) are evaluated but **not integrated**; see
[`apps/music-player-local/METADATA-LOOKUP.md`](apps/music-player-local/METADATA-LOOKUP.md).
The player remains offline-first: local song info/tag editing needs no network, and any
future lookup would be an explicit per-song action.

## License

No license has been chosen yet for original So7o Music code; all rights reserved.
Third-party components keep their own licenses — see [ATTRIBUTIONS.md](ATTRIBUTIONS.md)
and the license texts bundled in the app under `Contents/Resources/licenses/`.
