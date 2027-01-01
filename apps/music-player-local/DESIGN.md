# Design — So7o Music

<!-- impeccable:design-schema 1 -->

Mode: **Operate** (native desktop app; quiet chrome, unmistakable state).

## World

A three-pane desktop music player: navigation on the left, the library in the middle,
the song and its lyrics on the right. Neutral, high-contrast surfaces from the selected
palette (Blood Dark, Blood Dark Red, Blood Light by default, or one of the 43
hc-watchtower schemes); one
saturated colour (that palette's `primary`) reserved for playing state, the play button
and sung lyric words. Omarchy palettes add their theme wallpaper behind translucent
panes, tuned by a Wallpaper opacity slider. No decorative gradients, no dashboard widgets.

## Layout

| Region | Size | Contents |
|---|---|---|
| Root | window frame | 34 pt top inset for the full-size-content macOS titlebar; 1 pt border hairlines between panes; backdrop image cover-fitted preserving its aspect ratio and clipped |
| Sidebar | 232 pt fixed, `panel` surface; auto-collapsed below 940 pt viewport width with a PanelLeft toggle in every view header; when opened in compact mode it is an opaque 233 pt overlay drawer over the content with a click-to-close scrim (does not reflow content) | brand row, Open folder (full-width outline button), Library nav (Songs/Recent/Albums/Artists), separator, Playlists header + inline create form + list (Liked Songs default), separator, Theme/Settings/About rows, folder path + Rescan |
| Center | fill, `bg` surface | header (title, count, optional back, optional Delete, Play all), tools (search input + sort segments + order + shuffle; sort hidden on Recent), optional inline add-to-playlist bar, list, status line |
| Right | 336 pt fixed, `panel` surface | Now playing (76 pt art tile + meta, seek slider, times, transport, volume) or empty state; separator; Lyrics pane (header with source badge + refresh, body states, lyrics window) |

## Tokens (`ui_kit.blood`)

`AppTheme` (plain struct, borrowed through draw calls) maps the hc-watchtower CSS
variables onto the app's roles in `themes.blood`:

| Role | Source | Use |
|---|---|---|
| `bg` | `--color-background` (or Blood Dark/Light token) | window and center surface |
| `panel` / `card` | `--color-card` | sidebar, right pane, album-art tile, badge fill |
| `hover` | `primary` over `bg` at 0.16 | row/button hover |
| `selected` | `--color-accent` | selected nav/segment step |
| `border` / `input` | `--color-border` / `--color-input` | 1 pt hairlines, input borders |
| `text` / `muted` / `faint` | `--color-foreground` / `--color-muted-foreground` / muted over bg 0.66 | hierarchy: titles, secondary, hints |
| `primary` / `primary_fg` | `--color-primary` / `--color-primary-foreground` | primary buttons, active chips |
| `secondary` / `secondary_fg` | `--color-secondary` / `--color-secondary-foreground` | secondary buttons, badges |
| `accent` / `accent_fg` | `--color-primary` / `--color-primary-foreground` | play button, playing indicator, sung lyrics |
| `accent_soft` | `primary` over `bg` at 0.18 | current track row, add-to-playlist bar, active theme row |
| `destructive` / `destructive_fg` | `--color-destructive` / `--color-destructive-foreground` | destructive buttons, theme swatch stripe |
| `ring` | `--color-ring` | focus colour carried for future focus rings |
| `light` | scheme mode | window chrome (`ui.tokens.Theme.Light/Dark`) and slider thumb |

Typography: macOS system sans (`ui.Font.sized`), weights Regular / Medium / Semibold /
Bold. Scale: 10–11.5 hint, 12–13 body/labels, 13.5–15 rows/titles, 17 current lyric,
22 view title. Single-line labels in fixed rows pass through `clip_str` (UTF-8-safe
ellipsis); the current lyric line is measured with `measure_text` and wrapped manually.

## Components (adapted from the BloodUI registry at blood-ui.com)

- **Button** (`button`, `button_sized`, `button_icon`, `button_wide_icon`, `icon_button`,
  `row_icon`): variants Primary / Secondary / Outline / Ghost / Destructive; sizes Sm 28,
  Default 34, Lg 40; radius 8 (Sm 6); pointer cursor, hover/pressed fill derived by
  mixing the foreground over the fill; focusable via `ui.View.button_box` for text
  buttons; icon-only buttons use `describe_click_label` for accessible names.
- **Badge** (`badge`): pill, 10 pt semibold, 1 pt border — source badges (`whisper`,
  `LRC file`), `LOCAL`, theme mode.
- **Slider** (`slider`): track/fill/thumb clone of `ui.kit.slider` themed with
  `AppTheme` (`accent` fill, `text`/`card` thumb, 16 pt thumb, 4 pt capsule track), with
  drag scrubbing and Left/Right/Down/Up/Page/Home/End keyboard stepping.
- **Separator** (`separator`): 1 pt hairline in `border`.
- **Input**: `v.field` with 8 pt radius, 1 pt `input` border, 10 pt horizontal padding,
  32 pt height (sidebar new-playlist field 30 pt).
- **Card**: playlist panel / now-playing spacing follows the shadcn rhythm; there are no
  nested cards. The album-art tile is the only framed tile.
- **Nav row** (`nav_row`): 32 pt row, 6 pt radius, leading 16 pt Lucide glyph, optional
  trailing count or current theme label.
- **Track row**: 42 pt row, 7 pt radius, `accent_soft` when current; leading state is the
  animated equalizer (playing), `audio-lines` (paused current) or track number; title +
  `artist · album`; trailing lyrics marker (captions icon) or spinner, then `+` (add to
  playlist) / `x` (remove). The click target is the inner main row so trailing actions
  never nest clicks.
- **Group row**: 44 pt row, album/artist glyph, name, `N tracks`, chevron.
- **Theme row**: 44 pt row with a 46×26 swatch (theme background, primary stripe,
  destructive stripe, `Aa` in foreground), name, Light/Dark badge and accent check when
  active.
- **Button text alignment**: every button label uses `ui.Font.aligned(..., .Center)` with
  `text_trim: .Cap` so labels optically center against fixed-height boxes and icon+label
  buttons line up; row labels keep left alignment.
- **Wallpaper blend slider**: under the Theme view header — "Wallpaper opacity", themed
  slider, percent readout; beside it the **Adapt to theme** BloodUI checkbox.
- **Backgrounds panel**: bordered panel (226 pt) with a header row ("Backgrounds" +
  Upload icon button) and a scrollable list of selectable rows in four sections: **No
  background**, **Omarchy theme** (every bundled background for a built-in Omarchy theme or every
  background from a pulled theme; the selected background per built-in theme persists in
  `bg-theme-<slug>.txt`),
  **Default backgrounds** (Ember, Oxblood, Midnight, Moss, Dusk) and **Your backgrounds**
  (uploaded images, saved under Application Support, each with a trailing trash control).
  Selected row uses `accent_soft`, accent bold text and a check; labels are left-aligned.
- **Tabs** (`tab_bar`, BloodUI Tabs): Blood · Curated · Omarchy · Pulled (N) triggers,
  30 pt high, 6 pt radius, active trigger filled `accent_soft` with accent text; the
  theme list below shows only the active tab.
- **Pull row**: input field "Theme slug or URL from themes.omarchy.org" + Pull icon button
  (spinner replaces it while the detached job runs), with a status line beneath.
- **Recent view**: flat track list newest-first by `added_at`, with 30 pt date header rows
  before each date group; no sort controls.
- **Flat track list**: clipped column with a fixed 20 pt clickable column-header row (Title /
  Plays / Loved / 16 pt lyrics slot / 24 pt action slot), then a 16-row slice from `list_top`;
  wheel/keys through `on_input` and global keys (Up/Down 1 row, PageUp/PageDown 10,
  Home/End; 12-row window clamp), auto-revealed only when the playing row leaves the window.
  Count line shows the visible row range. Track row layout: 28 pt leading slot (equalizer /
  current icon / centred 3-digit number), fill title + subtitle, 44 pt right-aligned Plays
  count, 38 pt clickable heart (accent when Loved), fixed 16 pt lyrics marker/spinner slot,
  24 pt add/remove action. Fixed slots keep every column aligned under its header.
- **Sort control**: themed `segmented` control (accent-soft active pill, accent label,
  176 pt for 3 segments or 236 pt with a leading Recent / Album segment), plus an Asc/Desc
  text button (Sm outline); default direction ascending for Title/Album, descending for
  Plays/Loved/Recent. Column headers (Title / Plays / Loved) are clickable sort controls with
  hover fills; Plays/Loved hearts in rows are 24 pt clickable toggles of the Loved playlist.
  Plays/Loved sort tie-breaks are always title-ascending.
- **Tooltips**: `tip_on` attaches `on_input` Move/Leave to the just-closed node and sends
  `Msg.Tip(text, x, y)` from the input event's rect position; a 380 ms `TipShow` timer
  delays display, view changes clear the pending/visible tip, and the root overlay positions
  the chip at `(x + 12, y + 18)` clamped to the window, drawn with `overlay: true,
  blocks_input: false`.
- **Now playing**: artist and album use one link style (12 pt muted + 11 pt chevron-right,
  hover fill) opening `OpenArtist` / `OpenAlbum`; the art tile shows the uppercased initial
  of the album/artist/title in the accent colour when no cover art is extracted. The Back
  control is a labelled Outline button ("‹ Back").
- **Back navigation**: `history: Vec<ViewPos>` snapshots playlist/nav/drill/query before
  group drill, playlist pick, and now-playing artist/album jumps; Back pops the snapshot
  and restores the list.
- **Now-playing transport**: heart (Loved playlist toggle, accent when loved), shuffle,
  previous, play/pause, next, add-to-playlist — six 34 pt icons in one row.
- **Settings view**: bordered cards inside the center scroll — Listening stats (total plays,
  listening time, unique tracks, top 5 tracks and artists), Library (key/value
  counts: tracks, folders, playlists, cached lyrics, themes), Scanned folders (folder glyph,
  path, track count, Rescan current button) and Storage (library DB, lyrics cache, app data
  total with sizes and paths, backgrounds/pulled counts). Header has Done.
- **About view**: brand card (40 pt cassette-tape glyph, name, tagline, description), Maker &
  source card (external-link rows to jan.so7o.dev and github.com/jan5o7o/so7o-music-player)
  and Tech & libraries card (external-link rows for Blood, Lucide, BloodUI; info rows for
  AVFoundation, whisper.cpp + ffmpeg, SQLite, hc-watchtower). Sidebar footer has Theme,
  Settings and About rows.
- **Library cache**: `~/Library/Application Support/So7o Music/library.sqlite` stores
  `tracks(path, folder, title, artist, album, genre, year, track, disc)` and `folders(folder)`;
  album drill-down sorts by disc then track number (original release order); opening a
  folder scans recursively, tags files, upserts its rows and reloads the full cached library
  so playlists resolve tracks from any previously opened folder. A pencil icon in the Lyrics
  header switches the pane to the line editor: time label + field per line, `+ Line`,
  `Save`, `Cancel`.
- **Add-to-playlist dropdown**: the track row's `+` opens a bar with the track title, a
  "Choose playlists / N selected" dropdown trigger (chevron-down) and close `×`. The menu
  is a scrollable 190 pt panel of playlist rows, each with a 16 pt checkbox, left-aligned
  name and track count; clicking toggles membership, stays open for adding to several
  playlists, and updates the bar's selected count and status line.

## States

- **Empty library**: centered folder glyph, explanatory line, Open folder primary button.
- **Empty playlist**: centered explanation pointing at the `+` in Songs.
- **Empty view**: "No collections match the search." / "No tracks match the search."
- **Lyrics**: idle ("Play a song to see its lyrics." + how auto-transcription works) →
  transcribing (spinning arc + "Transcribing lyrics…" + local whisper hint) → synced lines
  (current line wrapped, sung words on a solid accent pill in accent-fg bold, neighbours muted,
  far lines faint) or
  error/empty with "Transcribe with whisper" retry.
- **Nothing playing**: thin-stroke cassette-tape face (28 pt, faint) + "Nothing playing" +
  "Pick a track from the list to begin." in the now-playing slot.
- **Status line**: last action/result (folder opened, playlist created/added/removed, etc.)
  in faint text at the bottom of the center pane.

## Motion

Only state-bearing motion: the equalizer bars and spinner drift continuously with the
frame clock; no entrance choreography. Selection/nav changes are instant.

## Icons

Lucide stroke icons (ISC, `icons/LICENSE`), 24×24 viewBox, stroke-width 2, round caps:
`play`, `pause`, `skip-back`, `skip-forward`, `shuffle`, `repeat`, `folder-open`,
`search`, `cassette-tape`, `volume-1`, `volume-2`, `volume-x`, `mic`, `captions`, `list-music`,
`library`, `disc-3`, `users`, `plus`, `x`, `trash-2`, `sun`, `moon`, `arrow-up`,
`arrow-down`, `check`, `refresh-cw`, `audio-lines`, `chevron-left`, `chevron-right`,
`palette`. `tools/gen_icons.py` flattens paths/arcs/circles/rects into `[f32]` polyline
tables in `src/icons.blood`; `paint_icon` strokes them on `ui.canvas`. The spinner is an
authored arc, not a Lucide glyph.

## Accessibility

Body text and hints keep ≥ 4.5:1 contrast: the generated `faint` role blends the muted
foreground 28% toward the foreground colour (raised further for the Blood defaults), and
the scrim/panel alpha curves keep text readable over wallpapers at every opacity;
true focusable controls use `button_box` (segmented, buttons), while icon rows rely on
click targets + accessible labels; the lyric highlight combines colour with weight/position; icon
buttons carry `describe_click_label`/`describe_image` names; sliders expose range/label
via `describe_label`/`describe_u64`; the current nav row and active theme row carry
`ui.SELECTED`. Keyboard: Space toggles playback, arrows change track.

## Theme sources

`tools/gen_themes.py` writes all 45 palettes into `src/themes.blood`:

| Indices | Section | Source |
|---|---|---|
| 0–2 | Blood default | Blood Dark (zinc + amber), Blood Dark Red (oxblood surfaces + blood-red accent), Blood Light |
| 3–22 | Curated | `hc-watchtower/site/themes.css` + `themes.json` (20 schemes, registry order) |
| 23–45 | Omarchy | the 23 Omarchy palettes from the same registry |

`theme.txt` stores the chosen id (e.g. `blood-dark`, `github-dark`, `omarchy-lupine`).
First launch with no saved theme follows the macOS appearance: **Blood Dark** when dark,
**Blood Light** when light. Omarchy ids resolve to a wallpaper via `theme_wallpaper_slug()`
and `assets/omarchy/<slug>.jpg` (attribution in `assets/omarchy/README.md`). The backdrop
is uploaded as an `ui.ImageId` and drawn behind the panes with a scrim; the Wallpaper
opacity slider (0–100%, default 30%, persisted in `bg-opacity.txt`) interpolates:

- scrim alpha = `0.84 − 0.44 × opacity`
- sidebar/right panel alpha = `0.99 − 0.20 × opacity`
- center surface alpha = `0.97 − 0.52 × opacity`

At 0 the image is hidden and the theme's opaque surfaces apply; at 100 the wallpaper is
most visible (`scrim 0.40`, panels 0.79, center 0.45, tuned so text keeps contrast).

Backdrops are drawn cover-fitted: `iw = vh * ar` (or `vw`), `ih` matching, centred in a
clipped root stack from the image's decoded aspect ratio, so resizing the window never
stretches the picture. Marketplace themes are pulled on demand from themes.omarchy.org (`Pull`), stored under
`~/Library/Application Support/So7o Music/omarchy-themes/<slug>/` (legacy cache folder is
migrated on launch), and their palette is parsed from `colors.toml` (falling back to the
marketplace page's `--p-*` CSS variables). User-uploaded backgrounds live in
`~/Library/Application Support/So7o Music/backgrounds/`, can be deleted from the list, and
can be selected on any theme; the selected background overrides the theme's own, persisted
in `bg-user.txt` / `bg-builtin.txt` / `bg-none.txt` (No background).
When **Adapt to theme** is on, `adapt_pixels` recolours the decoded RGBA artwork before
upload: duotone from bg to fg by luminance, mixed 20–44% toward the accent, then mixed 72%
with the original image. The 23 built-in Omarchy themes each ship multiple backgrounds in
`assets/omarchy/<slug>/<stem>.jpg` (98 images, fetched from Omarchy v4.5.0 and downscaled by
`tools/fetch_omarchy_backgrounds.py`).
