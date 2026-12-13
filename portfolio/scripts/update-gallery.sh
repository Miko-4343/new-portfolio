#!/usr/bin/env bash
# Rebuilds gallery/photos.json from a local copy of the Bunny photo folder.
#   1. Makes ~600px thumbnails (macOS sips) mirroring the photo folder.
#   2. Uploads thumbnails to Bunny under thumbs/ (needs BUNNY_STORAGE_PASSWORD),
#      or prints the folder to upload by hand.
#   3. Writes gallery/photos.json with full image and thumbnail URLs.
#   4. After confirmation, commits and pushes to the gallery-photos branch.
#
#   BUNNY_STORAGE_PASSWORD=xxxx ./portfolio/scripts/update-gallery.sh ~/Downloads/kosmiha-images
#
# The folder must directly contain the country folders (Belgium/, Finland/, ...).
set -euo pipefail

PHOTOS="${1:?usage: $0 /path/to/photos-folder}"
BASE="https://kosmiha-images.b-cdn.net"
ZONE="kosmiha-images"
THUMBS_DIR="${THUMBS_DIR:-$HOME/Downloads/kosmiha-thumbs}"
BRANCH="gallery-photos"
REPO="$(cd "$(dirname "$0")/../.." && pwd)"

command -v sips >/dev/null || { echo "sips not found (this script needs macOS)"; exit 1; }

cd "$REPO/portfolio"

# 0. Install dependencies once (the manifest script needs image-size).
[ -d node_modules ] || npm install

# 1. Build the manifest from the local photos (writes portfolio/data/photos.json).
node scripts/build-manifest.mjs "$PHOTOS"

# 2. Thumbnails: same folder structure, longest side 600px, skip ones already made.
echo "Making thumbnails in $THUMBS_DIR ..."
while IFS= read -r -d '' src; do
  rel="${src#"$PHOTOS"/}"
  out="$THUMBS_DIR/$rel"
  if [ ! -f "$out" ]; then
    mkdir -p "$(dirname "$out")"
    sips -Z 600 -s formatOptions 80 "$src" --out "$out" >/dev/null
  fi
done < <(find "$PHOTOS" -mindepth 2 -maxdepth 2 -type f \
  \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' -o -iname '*.avif' \) -print0)

# 3. Upload thumbnails to Bunny storage, if a password was given.
if [ -n "${BUNNY_STORAGE_PASSWORD:-}" ]; then
  echo "Uploading thumbnails to Bunny (thumbs/) ..."
  ( cd "$THUMBS_DIR" && find . -type f -print0 ) | while IFS= read -r -d '' f; do
    rel="${f#./}"
    curl -sS -f -X PUT \
      -H "AccessKey: $BUNNY_STORAGE_PASSWORD" \
      -H "Content-Type: application/octet-stream" \
      --data-binary "@$THUMBS_DIR/$rel" \
      "https://storage.bunnycdn.com/$ZONE/thumbs/$rel" >/dev/null \
      || echo "  failed: $rel"
  done
else
  echo "BUNNY_STORAGE_PASSWORD not set. Upload $THUMBS_DIR to the thumbs/ folder on Bunny by hand (FileZilla)."
fi

# 4. Write gallery/photos.json with full image and thumbnail URLs.
node -e '
const fs = require("fs");
const base = process.argv[1];
const p = JSON.parse(fs.readFileSync("data/photos.json"));
for (const x of p) {
  x.src = base + "/" + x.src;
  x.thumb = base + "/thumbs/" + x.src.slice(base.length + 1);
}
fs.writeFileSync("../gallery/photos.json", JSON.stringify(p, null, 2) + "\n");
' "$BASE"

# 5. Put the portfolio's own manifest back; only the gallery file should change.
cd "$REPO"
git checkout -- portfolio/data/photos.json

echo
echo "Photos in gallery manifest: $(grep -c '"src"' gallery/photos.json)"
echo "Changed files:"
git status --short
echo

if git diff --quiet -- gallery/photos.json; then
  echo "No changes to gallery/photos.json. Nothing to commit."
  exit 0
fi

# 6. Confirm before touching git remotes.
read -r -p "Commit and push gallery/photos.json to $BRANCH? [y/N] " ans
if [[ ! "$ans" =~ ^[Yy]$ ]]; then
  echo "Stopped. The file is updated locally; commit it when you're ready."
  exit 0
fi

git checkout -B "$BRANCH"
git add gallery/photos.json
git commit -m "Update Bunny photo manifest for gallery"
git push -u origin "$BRANCH"

echo
echo "Pushed to $BRANCH. Open a PR into main on GitHub and merge it to deploy."
