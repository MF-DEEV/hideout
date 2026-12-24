#!/bin/zsh
# Renders the README's two-view film into docs/media: pov.gif, pov.mp4 and pov.jpg.
# Record the takes first with `scripts/demos/record.sh pov`. The cut in src/Film.tsx uses the
# times of the takes it was made from; after a new recording, check them in Remotion Studio
# (`npx remotion studio`).
set -euo pipefail
cd "${0:A:h}"
media=../../../docs/media
[[ -d node_modules ]] || npm ci
./prepare.sh >/dev/null
npx remotion render Pov out/pov.mp4 --crf 16
# Full 1920 px, twice its README width, for Retina screens. ffmpeg rather than gifski: gifski
# keeps faint ghosts of old captions on the near-black background.
ffmpeg -loglevel error -y -i out/pov.mp4 \
    -vf "fps=12,split[a][b];[a]palettegen=max_colors=256:stats_mode=diff[p];[b][p]paletteuse=dither=none:diff_mode=rectangle" \
    $media/pov.gif
ffmpeg -loglevel error -y -i out/pov.mp4 -c:v libx264 -crf 20 -pix_fmt yuv420p -movflags +faststart -an $media/pov.mp4
# Poster: the side-by-side moment.
ffmpeg -loglevel error -y -ss 25 -i out/pov.mp4 -frames:v 1 -q:v 3 $media/pov.jpg
print "pov.gif $(( $(stat -f%z $media/pov.gif) / 1024 )) KB, pov.mp4 $(( $(stat -f%z $media/pov.mp4) / 1024 )) KB"
