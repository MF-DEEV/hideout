#!/bin/zsh
# Turns the two takes from `scripts/demos/record.sh pov` into constant-frame-rate files the film reads.
set -euo pipefail
cd "${0:A:h}"
takes=../out/takes
mkdir -p public
for name in you them; do
    src=$takes/pov-$name.mov; [[ -f $src ]] || src=$takes/pov-$name.mp4
    ffmpeg -loglevel error -y -i "$src" -vf fps=30 -c:v libx264 -crf 14 -preset medium -g 15 -pix_fmt yuv420p -an "public/$name.mp4"
done
cp ../../../docs/media/icon.png public/icon.png
ls -la public
