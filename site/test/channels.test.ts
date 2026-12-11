import { expect, test } from "bun:test";

import { channelAt, progressFor } from "../src/lib/channels.ts";

test("scroll progress maps to one of four channels", () => {
  expect(channelAt(0, 4)).toBe(0);
  expect(channelAt(0.24, 4)).toBe(0);
  expect(channelAt(0.25, 4)).toBe(1);
  expect(channelAt(0.74, 4)).toBe(2);
  expect(channelAt(0.99, 4)).toBe(3);
  expect(channelAt(1, 4)).toBe(3);
});

test("out of range progress stays on the first or last channel", () => {
  expect(channelAt(-0.3, 4)).toBe(0);
  expect(channelAt(1.7, 4)).toBe(3);
  expect(channelAt(Number.NaN, 4)).toBe(0);
  expect(channelAt(0.5, 0)).toBe(0);
});

test("jumping to a channel lands in its middle", () => {
  for (let i = 0; i < 4; i++) expect(channelAt(progressFor(i, 4), 4)).toBe(i);
  expect(progressFor(9, 4)).toBe(0.875);
  expect(progressFor(-2, 4)).toBe(0.125);
});
