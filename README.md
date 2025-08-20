# tag_from_gnudb

A simple script to fetch metadata from [gnudb.org](https://gnudb.org) and apply it to FLAC files ripped with `abcde` or other tools.

## Features
- Fetches album/track info using discid from gnudb.org
- Writes Vorbis comments into FLAC files
- Renames files based on track number and title

## Usage

```bash
./tag_from_gnudb.sh /path/to/flac_directory <discid>
```

Example:

```bash
./tag_from_gnudb.sh ~/Music/Unknown_Artist-Unknown_Album 8008749b
```

This will tag all FLACs in the directory and rename them according to track order.

## Requirements
- `curl`
- `metaflac` (from `flac` package)
- `bash`

## Notes
- This script uses the GNUnet CDDB interface, not freedb (which is shut down).
- Ensure the discid is correct (use `cd-discid`).
- Originally written to compensate for abcde not retrieving metadata from gnudb.
