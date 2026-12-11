// Builds the favicon set and the link preview image into public/ from the
// logo (docs/media/logo-white.svg). Run after the logo changes:
//
//   bun scripts/icons.ts
//
// favicon.svg, favicon.ico (16 + 32), apple-touch-icon.png (180),
// icon-192.png, icon-512.png and og.png (1200 x 630). The PNG icons come from
// resvg; og.png is rendered in Chrome (playwright-core), since it sets type
// in Bungee.
import { Resvg } from "@resvg/resvg-js";
import { mkdir, writeFile } from "node:fs/promises";
import { join } from "node:path";
import pngToIco from "png-to-ico";
import { chromium } from "playwright-core";

import { parseLogo } from "../src/brand/parse.ts";

const root = join(import.meta.dir, "..");
const out = join(root, "public");
const INK = "#0e1116";
const PAPER = "#f2f1ec";

const logo = parseLogo(await Bun.file(join(root, "../docs/media/logo-white.svg")).text());

/** The ghost alone, centered in a square tile, lines thick enough for 16 px. */
function iconSvg(): string {
  const eyes = logo.eyes
    .map(
      (e) =>
        `<ellipse cx="${String(e.cx)}" cy="${String(e.cy)}" rx="${String(e.rx * 1.2)}" ry="${String(e.ry * 1.15)}"/>`,
    )
    .join("");
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="-272 -196 276 276">
  <rect x="-272" y="-196" width="276" height="276" rx="62" fill="${INK}"/>
  <g transform="translate(4 4)" stroke="${PAPER}" stroke-width="10" stroke-linejoin="round" stroke-linecap="round">
    <path d="${logo.body}" fill="${INK}"/>
    <path d="${logo.hat}" fill="${INK}"/>
    <path d="${logo.band}" fill="none" stroke-width="7"/>
  </g>
  <g transform="translate(4 4)" fill="${PAPER}">${eyes}</g>
</svg>`;
}

function png(svg: string, size: number): Buffer {
  return Buffer.from(new Resvg(svg, { fitTo: { mode: "width", value: size } }).render().asPng());
}

await mkdir(out, { recursive: true });
const icon = iconSvg();
await writeFile(join(out, "favicon.svg"), icon);
await writeFile(join(out, "apple-touch-icon.png"), png(icon, 180));
await writeFile(join(out, "icon-192.png"), png(icon, 192));
await writeFile(join(out, "icon-512.png"), png(icon, 512));
await writeFile(join(out, "favicon.ico"), await pngToIco([png(icon, 16), png(icon, 32)]));
await writeFile(
  join(out, "site.webmanifest"),
  `${JSON.stringify(
    {
      name: "Hideout",
      short_name: "Hideout",
      icons: [
        { src: "/icon-192.png", sizes: "192x192", type: "image/png" },
        { src: "/icon-512.png", sizes: "512x512", type: "image/png" },
      ],
      theme_color: INK,
      background_color: INK,
      display: "standalone",
    },
    null,
    2,
  )}\n`,
);

// The link preview: the logo, the headline, on the page's ink.
const font = async (pkg: string, file: string) => {
  const bytes = await Bun.file(
    join(root, "node_modules/@fontsource", pkg, "files", `${file}.woff2`),
  ).bytes();
  return `data:font/woff2;base64,${Buffer.from(bytes).toString("base64")}`;
};
const fullLogo = await Bun.file(join(root, "../docs/media/logo-white.svg")).text();
const html = `<!doctype html><html><head><style>
@font-face { font-family: Bungee; src: url(${await font("bungee", "bungee-latin-400-normal")}); }
@font-face { font-family: "Bungee Outline"; src: url(${await font("bungee-outline", "bungee-outline-latin-400-normal")}); }
html, body { margin: 0; width: 1200px; height: 630px; background: ${INK}; color: ${PAPER}; overflow: hidden; }
body { display: flex; flex-direction: column; justify-content: center; padding: 0 88px; box-sizing: border-box;
  background: radial-gradient(ellipse 45% 60% at 22% 20%, rgb(242 241 236 / 0.08), transparent 70%), ${INK}; }
.logo svg { width: 880px; height: auto; display: block; }
h1 { font: 64px/1.05 Bungee; margin: 64px 0 0; letter-spacing: -0.01em; }
h1 span { font-family: "Bungee Outline"; }
</style></head><body><div class="logo">${fullLogo}</div><h1>Share your screen.<br><span>Keep your secrets.</span></h1></body></html>`;
const browser = await chromium.launch({ channel: "chrome", headless: true });
const page = await browser.newPage({ viewport: { width: 1200, height: 630 } });
await page.setContent(html, { waitUntil: "load" });
await page.evaluate(() => document.fonts.ready);
await page.screenshot({ path: join(out, "og.png") });
await browser.close();
console.log(
  "public/: favicon.svg, favicon.ico, apple-touch-icon.png, icon-192.png, icon-512.png, site.webmanifest, og.png",
);
