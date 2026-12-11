/**
 * How many copies of a logo set a marquee needs so the strip always covers
 * its box: enough to fill it, plus one that slides in while the first slides
 * out. Never fewer than two.
 */
export function marqueeCopies(boxWidth: number, setWidth: number): number {
  if (!(setWidth > 0) || !(boxWidth > 0)) return 2;
  return Math.max(2, Math.ceil(boxWidth / setWidth) + 1);
}
