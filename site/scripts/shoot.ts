// Screenshots of the page at desktop and phone width, for review.
//
//   bun scripts/shoot.ts [url] [--reduced] [--name prefix] [--wait ms]
//
// Uses the installed Google Chrome with a throwaway profile (no sign-in).
// Writes shots/<prefix>-<width>.png and reports horizontal overflow and
// console errors.
import { mkdir } from "node:fs/promises";
import { join } from "node:path";
import { chromium } from "playwright-core";

const args = process.argv.slice(2);
const url = args.find((a) => a.startsWith("http")) ?? "http://127.0.0.1:19380/";
const reduced = args.includes("--reduced");
const flag = (name: string) => {
  const i = args.indexOf(name);
  return i >= 0 ? args[i + 1] : undefined;
};
const prefix = flag("--name") ?? "page";
const wait = Number(flag("--wait") ?? 2500);
const widths = (flag("--widths") ?? "1440,400").split(",").map(Number);
const out = join(import.meta.dir, "../shots");
await mkdir(out, { recursive: true });

const browser = await chromium.launch({ channel: "chrome", headless: true });
let failed = false;
for (const width of widths) {
  const context = await browser.newContext({
    viewport: { width, height: width < 700 ? 860 : 900 },
    deviceScaleFactor: width < 700 ? 2 : 1,
    reducedMotion: reduced ? "reduce" : "no-preference",
  });
  const page = await context.newPage();
  const errors: string[] = [];
  page.on("console", (m) => {
    if (m.type() === "error") errors.push(m.text());
  });
  page.on("pageerror", (e) => errors.push(e.message));
  await page.goto(url, { waitUntil: "networkidle" });
  // Scroll through so in-view animations and lazy recordings run.
  const height = await page.evaluate(() => document.documentElement.scrollHeight);
  for (let y = 0; y < height; y += 500) {
    await page.evaluate((top) => window.scrollTo(0, top), y);
    await page.waitForTimeout(120);
  }
  await page.evaluate(() => window.scrollTo(0, 0));
  await page.waitForTimeout(wait);
  const overflow = await page.evaluate(
    () => document.documentElement.scrollWidth - document.documentElement.clientWidth,
  );
  const file = join(out, `${prefix}-${String(width)}${reduced ? "-reduced" : ""}.png`);
  await page.screenshot({ path: file, fullPage: true });
  console.log(`${file}  overflow-x=${String(overflow)}px  errors=${String(errors.length)}`);
  for (const e of errors) console.log(`  console: ${e}`);
  if (overflow > 0 || errors.length > 0) failed = true;
  await context.close();
}
await browser.close();
process.exit(failed ? 1 : 0);
