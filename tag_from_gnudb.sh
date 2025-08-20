#!/usr/bin/env bash
# Apply GnuDB metadata to FLACs (tag + rename)

set -euo pipefail

# sanitize_tag: remove CR and all control chars, trim, collapse spaces
sanitize_tag() {
  printf '%s' "$1" \
    | tr -d '\r' \
    | tr -d '[:cntrl:]' \
    | sed -e 's/^[[:space:]]\+//; s/[[:space:]]\+$//' -e 's/[[:space:]]\{2,\}/ /g'
}


usage() {
  echo "Usage: $0 <flac_dir> <discid|/dev/cdrom>"
  exit 1
}

[[ $# -eq 2 ]] || usage
FLAC_DIR=$1
DISC=$2

[[ -d "$FLAC_DIR" ]] || { echo "No such dir: $FLAC_DIR"; exit 2; }

# Resolve discid if device path given
if [[ -e "$DISC" ]]; then
  DISCID=$(cd-discid "$DISC" | awk '{print $1}')
else
  DISCID=$DISC
fi
[[ "$DISCID" =~ ^[0-9a-f]+$ ]] || { echo "Invalid discid: $DISCID"; exit 3; }

XMCD=$(mktemp)
curl -fsS "http://gnudb.gnudb.org/~cddb/cddb.cgi?cmd=cddb+read+data+${DISCID}&hello=$(whoami)+computer+abcde+2.9.3&proto=6" > "$XMCD"

awk 'NR==1 && $1=="210"{next} $0=="."{exit} {print}' "$XMCD" > "${XMCD}.clean" && mv "${XMCD}.clean" "$XMCD"

DTITLE=$(awk -F= '/^DTITLE=/{print substr($0,index($0,"=")+1); exit}' "$XMCD")
ARTIST=${DTITLE%% / *}
ALBUM=${DTITLE#* / }
YEAR=$(awk -F= '/^DYEAR=/{print $2; exit}' "$XMCD")
GENRE=$(awk -F= '/^DGENRE=/{print $2; exit}' "$XMCD")

mapfile -t TITLES < <(awk -F= '/^TTITLE[0-9]+=/{print substr($0,index($0,"=")+1)}' "$XMCD")
TRACKS=${#TITLES[@]}

shopt -s nullglob
mapfile -t FILES < <(find "$FLAC_DIR" -maxdepth 1 -type f -iname '*.flac' | sort -V)

(( ${#FILES[@]} == TRACKS )) || echo "Warning: ${#FILES[@]} FLACs vs $TRACKS titles; renaming in order."

echo "Tagging and renaming…"

for i in "${!FILES[@]}"; do
  tn=$((i+1))
  title="${TITLES[i]}"
  file="${FILES[i]}"
  base=$(printf "%02d - %s.flac" "$tn" "$title")

  # clean illegal filename chars
  safe_base=$(echo "$base" | sed 's#[/:*?"<>|]#_#g')

  metaflac --remove-all-tags \
           --set-tag="ARTIST=$ARTIST" \
           --set-tag="ALBUM=$ALBUM" \
           ${YEAR:+--set-tag="DATE=$YEAR"} \
           ${GENRE:+--set-tag="GENRE=$GENRE"} \
           --set-tag="TITLE=$title" \
           --set-tag="TRACKNUMBER=$tn" \
           --set-tag="TRACKTOTAL=$TRACKS" \
           "$file"

  newpath="$FLAC_DIR/$safe_base"
  mv -n "$file" "$newpath"
  echo "[$tn/$TRACKS] → $safe_base"
done

rm -f "$XMCD"

