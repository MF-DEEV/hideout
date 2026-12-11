import { expect, test } from "bun:test";

import { marqueeCopies } from "../src/lib/marquee.ts";

test("a set wider than the box still gets a second copy", () => {
  expect(marqueeCopies(400, 1000)).toBe(2);
});

test("a wide screen gets enough copies to never show a gap", () => {
  // The bug: 6 logos (~1050 px) in a 1290 px box left an empty stretch.
  expect(marqueeCopies(1290, 1056)).toBe(3);
  expect(marqueeCopies(3840, 1056)).toBe(5);
  for (const box of [360, 768, 1290, 1920, 2560, 3840, 5120]) {
    const n = marqueeCopies(box, 1056);
    // While sliding by one set, the visible part is n - 1 sets wide.
    expect((n - 1) * 1056).toBeGreaterThanOrEqual(box);
  }
});

test("before layout (zero sizes) it falls back to two copies", () => {
  expect(marqueeCopies(0, 0)).toBe(2);
  expect(marqueeCopies(1200, 0)).toBe(2);
  expect(marqueeCopies(Number.NaN, 500)).toBe(2);
});
