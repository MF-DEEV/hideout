// The cartoon TV, as numbers: a 1000-unit-wide set whose screen fits a given
// aspect ratio. Its bottom edge sags like the letters of the logo.

export interface Rect {
  x: number;
  y: number;
  w: number;
  h: number;
}

export interface TvGeometry {
  /** viewBox origin and size. */
  view: Rect;
  screen: Rect;
  body: string;
  bezel: Rect;
  /** Knob centers; empty without the side panel. */
  knobs: { x: number; y: number; r: number }[];
  /** Speaker grille lines. */
  grille: { x1: number; x2: number; y: number }[];
  antennas: { base: { x: number; y: number }; tips: { x: number; y: number }[] };
  legs: string[];
  /** Where a channel label sits, inside the panel. */
  label: { x: number; y: number } | null;
}

export const TV_WIDTH = 1000;
const TOP = 60;

/** Dips along the bottom edge, as (share of width, depth) pairs, echoing the wordmark. */
const SAGS: [number, number][] = [
  [0.12, 7],
  [0.3, 13],
  [0.47, 5],
  [0.63, 15],
  [0.8, 8],
  [0.92, 11],
];

function sagEdge(left: number, right: number, y: number): string {
  // Right to left, a soft dip around each sag point.
  const width = right - left;
  let d = "";
  let x = right;
  for (const [share, depth] of [...SAGS].reverse()) {
    const sx = left + width * share;
    const w = Math.min(46, width * 0.06);
    d += ` L${(sx + w).toFixed(1)},${y} C${(sx + w * 0.5).toFixed(1)},${y} ${(sx + w * 0.35).toFixed(1)},${y + depth} ${sx.toFixed(1)},${y + depth} C${(sx - w * 0.35).toFixed(1)},${y + depth} ${(sx - w * 0.5).toFixed(1)},${y} ${(sx - w).toFixed(1)},${y}`;
    x = sx - w;
  }
  return `${d} L${Math.min(x, left).toFixed(1)},${y}`;
}

export function tvGeometry(aspect: number, panel: boolean): TvGeometry {
  if (!(aspect > 0.5 && aspect < 4))
    throw new Error(`tv: unlikely screen aspect ${String(aspect)}`);
  const left = 16;
  const right = TV_WIDTH - 16;
  const screenX = panel ? 58 : 52;
  const screenW = panel ? 700 : TV_WIDTH - 104;
  const screenH = Math.round(screenW / aspect);
  const screen = { x: screenX, y: TOP + 42, w: screenW, h: screenH };
  const bottom = screen.y + screen.h + 46;
  const r = 40;
  const body =
    `M${left + r},${TOP} H${right - r} Q${right},${TOP} ${right},${TOP + r} V${bottom - r} Q${right},${bottom} ${right - r},${bottom}` +
    sagEdge(left + r, right - r, bottom) +
    ` Q${left},${bottom} ${left},${bottom - r} V${TOP + r} Q${left},${TOP} ${left + r},${TOP} Z`;
  const bezel = { x: screen.x - 14, y: screen.y - 14, w: screen.w + 28, h: screen.h + 28 };

  const panelX = screen.x + screen.w + 34;
  const panelW = right - 30 - panelX;
  const cx = panelX + panelW / 2;
  const knobs = panel
    ? [
        { x: cx, y: screen.y + 118, r: Math.min(44, panelW / 2 - 8) },
        { x: cx, y: screen.y + 232, r: Math.min(30, panelW / 2 - 20) },
      ]
    : [];
  const grille: TvGeometry["grille"] = [];
  if (panel) {
    for (let y = screen.y + 300; y < screen.y + screen.h - 6; y += 22) {
      grille.push({ x1: panelX + 14, x2: panelX + panelW - 14, y });
    }
  }
  const base = { x: TV_WIDTH / 2, y: TOP };
  return {
    view: { x: 0, y: -120, w: TV_WIDTH, h: bottom + 62 + 120 },
    screen,
    body,
    bezel,
    knobs,
    grille,
    antennas: {
      base,
      tips: [
        { x: base.x - 118, y: -96 },
        { x: base.x + 132, y: -84 },
      ],
    },
    legs: [
      `M${left + 120},${bottom + 4} L${left + 92},${bottom + 52} H${left + 62}`,
      `M${right - 120},${bottom + 4} L${right - 92},${bottom + 52} H${right - 62}`,
    ],
    label: panel ? { x: cx, y: screen.y + 26 } : null,
  };
}

/** A rect as percentages of the viewBox, for placing HTML over the drawing. */
export function percentBox(
  r: Rect,
  view: Rect,
): { left: string; top: string; width: string; height: string } {
  const pct = (n: number) => `${(n * 100).toFixed(4)}%`;
  return {
    left: pct((r.x - view.x) / view.w),
    top: pct((r.y - view.y) / view.h),
    width: pct(r.w / view.w),
    height: pct(r.h / view.h),
  };
}
