/** Which of `count` channels is on for a scroll progress p in [0, 1]. */
export function channelAt(p: number, count: number): number {
  if (!Number.isFinite(p) || count < 1) return 0;
  return Math.min(count - 1, Math.max(0, Math.floor(p * count)));
}

/** The progress at which channel `index` is comfortably on (its middle). */
export function progressFor(index: number, count: number): number {
  const i = Math.min(count - 1, Math.max(0, index));
  return (i + 0.5) / count;
}
