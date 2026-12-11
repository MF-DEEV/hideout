import { expect, test } from "bun:test";
import { join } from "node:path";

import { parseLogo } from "../src/brand/parse.ts";

const svg = await Bun.file(join(import.meta.dir, "../../docs/media/logo-white.svg")).text();

test("the logo splits into wordmark, body, hat, band and two eyes", () => {
  const logo = parseLogo(svg);
  expect(logo.viewBox).toBe("-259.16 -158.5 986.21 193");
  expect(logo.wordmark.startsWith("M36.11,11.76")).toBe(true);
  expect(logo.body.startsWith("M-187.24,6.95")).toBe(true);
  expect(logo.hat.startsWith("M-120.67,-148.84")).toBe(true);
  expect(logo.band.startsWith("M-135.61,-114.51")).toBe(true);
  expect(logo.eyes).toEqual([
    { cx: -103.04, cy: -64.78, rx: 6.31, ry: 8.25 },
    { cx: -72.95, cy: -64.78, rx: 6.31, ry: 8.25 },
  ]);
});

test("the black logo has the same shapes", () => {
  return Bun.file(join(import.meta.dir, "../../docs/media/logo-black.svg"))
    .text()
    .then((black) => {
      const a = parseLogo(svg);
      const b = parseLogo(black);
      expect(b.wordmark).toBe(a.wordmark);
      expect(b.body).toBe(a.body);
      expect(b.eyes).toEqual(a.eyes);
    });
});

test("a logo with a missing part is refused", () => {
  expect(() => parseLogo(svg.replace(/<path d="[^"]+"\/>\s*<\/g>\s*<g/, "</g><g"))).toThrow();
});
