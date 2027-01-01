# Product

<!-- impeccable:product-schema 1 -->

## Platform

macOS 26.0+ (Tahoe), Apple silicon (arm64) only — native desktop, Blood `ui.app` Runner window. The player binary targets minos 15.0, but the bundled whisper.cpp/ggml/libomp transcription stack targets minos 26.0, so the shipped offline app requires macOS 26.0+.

## Stack

Blood 0.0.30 · `ui.app` + `ui.kit` · UI components adapted from the [BloodUI](https://blood-ui.com) registry (shadcn-style tokens and component vocabulary) · [Lucide](https://lucide.dev) stroke icons drawn as vector canvases · shared `apps/music-player-core` (tags, LRC parsing, SQLite lyrics cache) · AVFoundation shim.

## Users

One person at their Mac listening to a folder of their own music files. Files are often loosely tagged (artist/album present, no cover art, no lyrics file). They want to press play and see what is playing, what is next, and the lyrics as they are sung — without signing in, configuring a server, or waiting on a manual step.

## Product Purpose

A purely local music player: open a folder of mp3/flac/m4a/wav files and play it. No server, no locker, no accounts, no network. Synced lyrics are generated on this machine (whisper.cpp) the first time a track plays and cached locally, so the player is useful on a fresh machine with zero setup.

Success: a track plays within seconds of opening a folder, the current track is unmistakable, playlists are easy to find and use, and lyrics appear and follow the song without being asked.

## Positioning

The local-only sibling of `apps/music-player`: same media core and lyric cache, none of the remote locker half. Its automatic local transcription (whisper.cpp → enhanced LRC → word-level karaoke highlight) works offline with no lyrics provider.

## Operating Context

- Opened from a folder picker (`Open folder`), or resumed from the last folder (`~/.config/so7o-music/local-folder.txt`), or `SO7O_MUSIC_DIR`.
- Lyrics cache: `~/.cache/so7o-music/lyrics.sqlite`, keyed by absolute track path, `source` = `stt` / `lrc` / `none`.
- STT: `ffmpeg` + `whisper-cli` at `/opt/homebrew/bin`; models in `~/.cache/so7o-music/models` or `~/Library/Application Support/So7o Music/models` (`SO7O_MUSIC_STT_MODEL` overrides).
- Saved playlists: `~/.config/so7o-music/playlists.json`.
- Used at a desk, usually in the evening; dark and light appearances both exist and the app follows the macOS appearance at launch, with a toggle.

## Capabilities and Constraints

- Pure local library (network is used only by the explicit theme Pull action): folder scan (two levels), ID3v1/ID3v2/FLAC tag reading, album/artist auto-grouping, search, sort, shuffle.
- Themes view has top-level Themes | Wallpaper tabs (Jev-selected layout) so wallpaper and background controls stay discoverable even with long Curated/Omarchy lists; theme rows show a background-count hint.
- Themes: Blood Dark / Blood Dark Red / Blood Light defaults plus all 43 palettes from the hc-watchtower theme registry (20 curated schemes + 23 Omarchy palettes) under Blood/Curated/Omarchy/Pulled tabs, persisted locally; first launch follows the macOS appearance (Blood Dark / Blood Light).
- Marketplace themes: pull a theme from themes.omarchy.org by slug or URL (detached curl + git + sips job); its palette becomes a selectable theme and every image in the repo's `backgrounds/` folder is listed as a pickable background.
- Backgrounds: No background, multiple per-theme Omarchy backgrounds for all 23 built-in Omarchy themes (98 images from Omarchy v4.5.0) plus every background of a pulled marketplace theme, five built-in default backgrounds (Ember, Oxblood, Midnight, Moss, Dusk), and a user-uploaded background library saved in Application Support (JPG/PNG via native picker, downscaled, listed, pickable on any theme, deletable); Wallpaper opacity slider; Adapt to theme checkbox recolours the wallpaper toward the active palette; selections persist.
- Library scan: opening a folder scans recursively through all subfolders, reads tags (including disc/track numbers), and upserts every media file into a SQLite library cache in Application Support; playlists keep pointing to and playing real files from earlier folders after switching folders; Album view sorts by original release order (disc, track). A pencil action edits the current track's lyrics line by line and saves the updated LRC to the cache.
- Diagnostics: Settings view lists scanned folders, library counts and DB/storage sizes; About view links jan.so7o.dev, github.com/jan5o7o/so7o-music-player, themes.omarchy.org, hc-watchtower.so7o.app and the tech stack.
- Distribution: development happens upstream; the public mirror jan5o7o/so7o-music-player holds only the player + local core (exported by `tools/publish-public.sh`), with one release per version carrying both DMG/ZIP binaries: Standard and Bigger Lyrics Model.
- **Liked Songs** is the default hearted-tracks playlist (migrated from the old "Loved" name) and cannot be deleted; Settings → Reset offers a two-step checklist to clear Playback stats, Lyrics cache, Songs & library, Playlists, Themes, Wallpapers & backgrounds, or Everything without touching audio files. A playback counts as a play only after over a minute actually listened.
- Song info: every row has an info button opening a centered modal with path/format/size, Locate in Finder, and editable Title/Artist/Album/Genre/Year/Track/Disc. Save writes tags to MP3 (ID3v2.4) and FLAC (Vorbis comment) files atomically and updates the library index for all formats; no audio file is ever deleted.
- Duplicate handling: duplicate copies are hidden from Songs/Recent/Albums/Artists listings by default via a read-only fingerprint (size + head/tail hash, metadata fallback); Settings → Library has a Show duplicate songs toggle and count, and the Library header has a duplicate toggle button. Nothing is deleted (audio files and index rows stay); playlists remain explicit.
- Playlists: a song can be added to several playlists at once from a scrollable multi-select dropdown with checkboxes (toggle membership without closing the menu); now-playing has a heart toggle wired to the default **Liked Songs** playlist and an add-to-playlist button.
- Recent: a Recent library view lists tracks newest-first by their first-scan `added_at` time, grouped by date.
- Stats: playback sessions are tracked in SQLite (`play_stats`) — total plays, listening time, unique tracks, most played tracks and top artists shown in Settings.
- List auto-scroll and cover-fit background: the flat track list scrolls itself to the playing row and accepts wheel input; the wallpaper is cover-fitted preserving aspect ratio and adapts on window resize.
- Track lists show Plays and Liked columns; row hearts toggle the Liked Songs playlist and column headers sort; sort options Title / Plays / Liked (plus context Recent / Album order) work on every list. Now-playing artist and album open their song lists, with a Back button returning through the view history. Hover tooltips appear next to the hovered icon/text. The left sidebar auto-collapses below 940 pt with a PanelLeft show/hide button in every header; when opened in compact mode it overlays the content with a dimmed scrim instead of pushing it.
- Compact view + menu bar: hiding to the menu bar (brand chevron), left-clicking the status-item note toggles the compact view — visible hides it, hidden opens a 400 pt single-pane window anchored just below the icon like a dropdown — with tabs Now Playing, Playlists, Library, Theme, Settings, About, a Full view button back to the three-pane layout, and an optional semi-transparent borderless audio visualization drawn over the now-playing pane background (24 types: core Wave/Bars/Pulse/VU meter + 20 experimental; Settings checklist to enable/disable each in the click cycle with All/Core/None presets, random-on-song-change, Show toggle and 0–100% opacity slider; hiding Settings-only; hover reveals prev/next buttons) synced to the song; Themes/Wallpaper tabs can randomise theme/wallpaper on each song change.
- Fully offline release: whisper.cpp binaries, dylibs and a whisper ggml model are bundled in two variants — Standard (`base.en`, ~60 MB) and Bigger Lyrics Model (`small.en`, ~190 MB) — audio decoding uses macOS afconvert; no Homebrew or network is needed for lyrics. Marketplace pull is the only network action.
- Playlists: auto collections (albums, artists) plus user-saved playlists (create, add current track, remove, delete, play), persisted locally.
- Synced lyrics: sidecar `.lrc` file, cached LRC, or automatic whisper.cpp transcription on first play with no cached lyrics; word-by-word highlight of the current line, current line highlighted and centered while singing.
- Inline transcription status (no modal); retry on failure.
- Keyboard: Space play/pause, ←/→ previous/next track.
- Out of scope: network, remote locker, accounts, radio/streaming, editing lyrics, waveform visualizers, album art extraction (placeholder art only for now).

## Brand Commitments

App name: **So7o Music** (local edition). No server branding. Component vocabulary follows BloodUI/shadcn; the colour system is Blood Dark/Light plus the hc-watchtower palette set and Omarchy wallpapers; icons are Lucide stroke icons.

## Evidence on Hand

- Existing player: `apps/music-player` (reference for audio shim, STT job, lyric parsing, cache).
- Local audio for manual checks: `~/Music/012 - Rolling Stones - Paint It Black.mp3` (may move; not shipped).
- No cover art assets; placeholder art is a drawn surface, not a claim.

## Product Principles

1. Local first: every path, cache, playlist and transcript stays on this Mac.
2. Play and it works: lyrics transcribe automatically; no button is required for the core loop.
3. The song is the hero: current track and current lyric line are always unmistakable.
4. Familiar desktop conventions over invention: sidebar, list, transport bar, right inspector.
5. Quiet surface, loud state: neutral chrome, one warm accent for playing / sung state.

## Accessibility & Inclusion

Standard macOS affordances: real window chrome, keyboard shortcuts, visible focus on fields, contrast ≥ 4.5:1 for body text in both themes. Lyric highlight uses color plus weight, not color alone.
