#!/usr/bin/env bash
# Rebuilds gallery/photos.json from a local copy of the Bunny photo folder,
# then (after confirmation) commits it to the gallery-photos branch and pushes.
#
#   ./portfolio/scripts/update-gallery.sh ~/Downloads/kosmiha-images
#
# The folder must directly contain the country folders (Belgium/, Finland/, ...).
set -euo pipefail

PHOTOS="${1:?usage: $0 /path/to/photos-folder}"
BASE="https://kosmiha-images.b-cdn.net"
REPO="$(cd "$(dirname "$0")/../.." && pwd)"
BRANCH="gallery-photos"

cd "$REPO/portfolio"

# 1. Install dependencies once (the manifest script needs image-size).
[ -d node_modules ] || npm install

# 2. Build the manifest from the local photos (writes portfolio/data/photos.json).
node scripts/build-manifest.mjs "$PHOTOS"

# 3. Write gallery/photos.json with the Bunny URL in every src.
node -e 'const fs=require("fs");const b=process.argv[1];const p=JSON.parse(fs.readFileSync("data/photos.json"));for(const x of p)x.src=b+"/"+x.src;fs.writeFileSync("../gallery/photos.json",JSON.stringify(p,null,2)+"\n")' "$BASE"

# 4. Put the portfolio's own manifest back; only the gallery file should change.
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

# 5. Confirm before touching git remotes.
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
