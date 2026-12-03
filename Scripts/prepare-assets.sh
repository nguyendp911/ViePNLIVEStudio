#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p Resources
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
if [[ ! -f Resources/TimGM6mb.sf2 ]]; then
  curl --fail --location --retry 3 -o "$tmp/soundfont.deb" https://deb.debian.org/debian/pool/main/t/timgm6mb-soundfont/timgm6mb-soundfont_1.3-5_all.deb
  (cd "$tmp"; ar -x soundfont.deb; mkdir extracted; tar -xf data.tar.xz -C extracted)
  cp "$tmp/extracted/usr/share/sounds/sf2/TimGM6mb.sf2" Resources/
  cp "$tmp/extracted/usr/share/doc/timgm6mb-soundfont/copyright" Resources/SoundFont-Copyright.txt
fi
echo 'c5378b62028c920cb11e4803327983fee2f2cdff5dc89c708e39da417e51c854  Resources/TimGM6mb.sf2' | shasum -a 256 -c -
curl --fail --location --retry 3 -o Resources/SoundFont-GPL-2.txt https://www.gnu.org/licenses/old-licenses/gpl-2.0.txt
python3 Scripts/generate-assets.py
