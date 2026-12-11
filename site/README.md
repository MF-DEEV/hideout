# Hideout's landing page

A static page built with Vite, React, Tailwind and Motion into `dist/`, hosted on Vercel at https://hideout-mac.vercel.app (the `hideout` project on the mf-deev account).

```
bun install
bun run dev        # http://localhost:19380, and the pose sheet at /poses.html
bun run build      # dist/
bun run preview    # serves dist/ on http://localhost:19381
bun run typecheck && bun run lint && bun run format:check && bun run test
```

## What's where

- `src/sections/` has one file per section, top to bottom in `src/App.tsx`.
- `src/ghost/` holds the ghost from the logo in nine poses (`Ghost.tsx`), built from the logo's own paths (`parts.tsx`). Arms are flaps joined to the body's outline (`Union`), and a round crown sits under the hat so a lifted hat never shows a flat head. `boil.tsx` makes the lines wobble like a hand-drawn cartoon, and `look.ts` points the eyes at the pointer. `poses.html` shows every pose and the style tile; it's a dev page and isn't built.
- `src/tv/` is the cartoon TV: the set drawn in SVG (`geometry.ts`), a real `<video>` on its screen, snow between channels (`Static.tsx`), and `useClip.ts`, which loads a recording only when it comes near, plays it while it's on screen and keeps a visitor's Pause.
- `src/brand/` reads `docs/media/logo-white.svg`, so the wordmark and the ghost come from the same file as the README's logo.

## Recordings

The TVs play the README's recordings from `docs/media` (`src/media.ts` lists them). Vite copies the ones the page imports into the build, so nothing is duplicated in git. They play in black and white on purpose, to keep the page in the logo's two colors. To change one, record its scene again (`docs/media/README.md`) and rebuild.

## Icons and link preview

`bun run icons` rebuilds `public/favicon.svg`, `favicon.ico`, `apple-touch-icon.png`, `icon-192.png`, `icon-512.png`, `site.webmanifest` and `og.png` from the logo. Run it after the logo changes. The link preview tags use absolute URLs from `VITE_SITE_URL` in `.env`.

## Motion

Lenis smooths the scroll, sections pop in as they arrive, and the feature channels pin on wide screens while scrolling flips through them. Everything respects `prefers-reduced-motion`: the scroll is native, recordings wait for their Play button, the channels stack, and the ghosts hold still.

## Deploy

Vercel serves `dist/` as it is, with no build step there, because the build reads `docs/media` one folder up:

```
bun run build
cd dist
vercel link --yes --project hideout
vercel deploy --prod
```

`vercel link` writes `dist/.vercel`, which the next build deletes along with the rest of `dist/`, so link again before each deploy. Check `vercel whoami` says mf-deev first: this project belongs on that account only. The address hideout-mac.vercel.app is a domain on the project, so each production deploy moves it along.

The Download buttons point at the latest GitHub release. They work for visitors once the repository is public.
