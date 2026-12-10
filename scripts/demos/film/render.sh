#!/bin/zsh
# Renders the README's top film into docs/media: pov.gif, pov.mp4 and pov.jpg.
# Record the takes first with `scripts/demos/record.sh pov`. The cut in src/Film.tsx uses the
# times of the takes it was made from; after a new recording, check them in Remotion Studio
# (`npx remotion studio`).
set -euo pipefail
cd "${0:A:h}"
media=../../../docs/media
[[ -d node_modules ]] || npm ci
./prepare.sh >/dev/null
npx remotion render Pov out/pov.mp4 --crf 18
rm -rf out/frames; mkdir -p out/frames
ffmpeg -loglevel error -i out/pov.mp4 -vf "fps=12,scale=960:-2:flags=lanczos" out/frames/f%04d.png
gifski --quiet --fps 12 --width 960 --quality 90 -o $media/pov.gif out/frames/f*.png
ffmpeg -loglevel error -y -i out/pov.mp4 -c:v libx264 -crf 20 -pix_fmt yuv420p -movflags +faststart -an $media/pov.mp4
# Poster: the side-by-side moment.
ffmpeg -loglevel error -y -ss 25 -i out/pov.mp4 -frames:v 1 -q:v 3 $media/pov.jpg
print "pov.gif $(( $(stat -f%z $media/pov.gif) / 1024 )) KB, pov.mp4 $(( $(stat -f%z $media/pov.mp4) / 1024 )) KB"
