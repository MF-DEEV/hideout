// Reads the Hideout logo (docs/media/logo-white.svg) into its parts, so the
// page draws the wordmark and the ghost from the same paths as the README.

export interface Eye {
  cx: number;
  cy: number;
  rx: number;
  ry: number;
}

export interface LogoParts {
  /** The viewBox of the whole logo. */
  viewBox: string;
  /** Every letter of HIDEOUT, one path. */
  wordmark: string;
  /** The ghost's body, closed along the hat's brim. */
  body: string;
  /** Crown and brim of the fedora. */
  hat: string;
  /** The line across the crown. */
  band: string;
  /** Left eye, then right eye. */
  eyes: [Eye, Eye];
}

const NUMBER = String.raw`(-?\d+(?:\.\d+)?)`;
/** An eye is drawn as four arcs from its leftmost point: M x,y c0,-ry ... rx,-ry ... */
const EYE = new RegExp(
  String.raw`^M${NUMBER},${NUMBER}c0,-?[\d.]+ -?[\d.]+,-?[\d.]+ ${NUMBER},${NUMBER}`,
);

function eye(d: string): Eye {
  const m = EYE.exec(d);
  if (!m) throw new Error(`logo: an eye path has an unexpected shape: ${d.slice(0, 40)}`);
  const [x, y, rx, negRy] = m.slice(1).map(Number) as [number, number, number, number];
  return { cx: round(x + rx), cy: y, rx, ry: -negRy };
}

function round(n: number): number {
  return Math.round(n * 100) / 100;
}

export function parseLogo(svg: string): LogoParts {
  const viewBox = /viewBox="([^"]+)"/.exec(svg)?.[1];
  const paths = [...svg.matchAll(/<path d="([^"]+)"/g)].map((m) => m[1] ?? "");
  if (!viewBox || paths.length !== 6) {
    throw new Error(`logo: expected a viewBox and 6 paths, found ${String(paths.length)}`);
  }
  const [wordmark, body, hat, band, left, right] = paths as [
    string,
    string,
    string,
    string,
    string,
    string,
  ];
  return { viewBox, wordmark, body, hat, band, eyes: [eye(left), eye(right)] };
}
