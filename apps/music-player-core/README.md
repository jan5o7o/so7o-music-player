# music-player-core

Platform-independent helpers shared by So7o Music's local macOS player:

- **Tags & scan** (`src/meta.blood`) — ID3v1/ID3v2.2–2.4 and FLAC Vorbis comment
  parsing, recursive folder scan, and the library index records.
- **Lyrics** (`src/lyrics.blood`) — LRC parsing (plain and enhanced word tags),
  word-timing interpolation, line/word highlighting and LRC serialization.
- **Cache** (`src/cache.blood`) — the SQLite lyrics cache under
  `$HOME/.cache/so7o-music/lyrics.sqlite` (pure-Blood `bsqlite`), plus the
  one-time migration from the legacy `earl-music-player` cache directory.

This public mirror carries only the local-player core; the network music-locker
client used by the author's other apps is not part of this repository.
