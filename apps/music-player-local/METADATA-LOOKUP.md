# Future consideration: metadata lookup services

Status: **not implemented** (evaluated 2026; documented for later). The app stays
offline-first: song info editing is local (library index + MP3 ID3v2.4 / FLAC Vorbis
tag writing) and any lookup service would only run on an explicit per-song action.

## Candidate services

| Service | Auth / key | Limits (verify before integrating) | What it gives | Notes / trade-offs |
|---|---|---|---|---|
| **[MusicBrainz](https://musicbrainz.org/doc/MusicBrainz_API)** | None; descriptive `User-Agent` required (app/version + contact) | Strict **1 request/sec per IP**; 429 on abuse | Recording search: title, artist-credit, releases, first-release-date; release lookup adds track/disc numbers & album; cover art via separate [Cover Art Archive](https://coverartarchive.org) lookup | Open community data (CC0 core / CC-BY-SA some data). Needs matching logic (`score`) and extra release call for track numbers; genre data patchy; must attribute & throttle (queue requests, never batch-scan). Good privacy/open-data choice. |
| **[AcoustID](https://acoustid.org/webservice) + Chromaprint** | Client key (free registration) | Throttle; POST/GET lookup | Identifies a song from its audio fingerprint (best for untagged/misnamed files), then MusicBrainz lookup for metadata | Requires bundling **Chromaprint/`fpcalc`** native binary (not currently bundled; extra arch/deployment work). Fingerprint is sent to the service. Only worth it if audio fingerprinting becomes a core goal. |
| **[iTunes Search API](https://performance-partners.apple.com/search-api)** | None | Unofficial ~20 calls/min; can change anytime | `trackName`, `artistName`, `collectionName`, `releaseDate`, `trackNumber`, `discNumber`, `primaryGenreName`, `artworkUrl100` | Fastest path to auto-fill of all tag fields + artwork; no key. Terms expect store-content promotion (link `trackViewUrl`); not open data; Apple may rate-limit/change. |
| **Deezer API** | None | Undocumented; throttle | Search track metadata + album cover | Easy no-key alternative; terms less open; regional caveats; lower quality metadata than MusicBrainz. |
| **Discogs** | Personal token | Per-token limits | Rich release/label/catalog metadata | Token setup + release/release-version matching complexity; not ideal for an offline-first local app. |
| **Last.fm** | API key | Per-key limits | Scrobbles, charts, similar artists | Not canonical metadata; key required. |
| **Spotify / Apple Music API** | OAuth/dev token ($99/yr Apple Developer) | Auth flows | Full catalog + artwork | Overkill for a local player; breaks zero-setup/offline ethos. |
| **ListenBrainz** | Token | — | Scrobbling/history | Not a metadata lookup service. |

## Recommendation

1. **Ship local song info editing first** — no network, no keys, works for every file:
   - Show path, format, size, and tag fields (title, artist, album, genre, year,
     track, disc).
   - Save to the library index for all formats; write real tags for **MP3**
     (ID3v2.4 frames, UTF-8, syncsafe sizes) and **FLAC** (Vorbis comment block);
     atomic writes (`Fs.write_atomic`), never deleting or rewriting audio frames.
   - “Locate in Finder” via `/usr/bin/open -R <path>`.
2. **Optional future “Look up…” button** inside that modal:
   - **iTunes Search API** first if the goal is quick auto-fill + artwork with the
     least code; link to `trackViewUrl` for terms compliance.
   - **MusicBrainz** if open data / no key is preferred: single recording search,
     then one release lookup for track/disc; cache results locally and enforce a
     ≥1.1 s gap between requests; send a real `User-Agent`
     (`So7oMusic/<version> (https://github.com/jan5o7o/so7o-music-player)`).
   - **AcoustID** only if fingerprinting unknown files becomes a core feature —
     requires bundling Chromaprint and a registered client key.

## Integration guardrails (if added)

- Explicit per-song **Lookup** only; never scan/enrich the library in the background.
- Show candidate matches with source + score; user picks and presses **Save**;
  never silently overwrite existing tags. Cache lookups in SQLite keyed by
  path + title + artist.
- Preserve privacy claims in `README.md`/`PRODUCT.md` (offline except explicit actions);
  update them if a new network action is added.
- Use Blood `http.Client` (already provided via `http.Client.Host` with
  `tls.Unaudited`) or a detached `curl` job like the theme marketplace pull; parse
  JSON with `@derive(std.Json)`; unit-test parsing with fixtures; handle 429,
  timeouts, and missing fields gracefully.
- Attribution: MusicBrainz requires attribution and rate-limit compliance;
  Cover Art Archive images have their own licenses; Apple requires store links.

## Quick endpoint references

- MusicBrainz recording search:
  `https://musicbrainz.org/ws/2/recording/?query=recording:"TITLE" AND artist:"ARTIST"&fmt=json&limit=5`
- MusicBrainz release lookup:
  `https://musicbrainz.org/ws/2/release/<release-mbid>?inc=recordings+artist-credits&fmt=json`
- Cover Art Archive: `https://coverartarchive.org/release/<release-mbid>/front-500`
- iTunes Search: `https://itunes.apple.com/search?term=TITLE+ARTIST&entity=song&limit=5`
- Deezer Search: `https://api.deezer.com/search?q=track:"TITLE" artist:"ARTIST"&limit=5`
- AcoustID lookup: `https://api.acoustid.org/v2/lookup?client=<key>&duration=<secs>&fingerprint=<fp>&meta=recordings+releasegroups+compress`

*Details and rate limits should be re-verified against each service’s current
documentation before implementation.*
