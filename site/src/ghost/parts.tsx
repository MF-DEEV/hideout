// The ghost from the logo, cut into parts that poses can move on their own.
// Coordinates are the logo's own (see docs/media/logo-white.svg): the ghost
// leans right, its tail ends near (-250, 18) and the brim tip near (-18, -74).
import { motion, type MotionValue, type Transition } from "motion/react";
import { createContext, useContext, type CSSProperties, type ReactNode } from "react";

import { logo } from "../brand/logo.ts";
import type { Eye } from "../brand/parse.ts";

/** The logo's line width, in logo units. */
export const LINE = 4.5;

export const EYES = logo.eyes;

/** Where the face sits: between the eyes, a little lower. */
export const FACE = {
  x: (EYES[0].cx + EYES[1].cx) / 2,
  y: EYES[0].cy + 20,
};

/**
 * In the logo the body stops at the brim, so a lifted hat would show a flat
 * head. This swaps the two segments along the brim for a round crown that
 * stays inside the hat's silhouette while the hat sits on it.
 */
const BRIM_SEGMENTS =
  "c-14.33,-1.3 -32.39,-4.79 -52.31,-9.37c-34.46,-6.73 -63.68,-13.89 -74.11,-22.59";
const CROWN =
  "C-51,-84 -57,-96 -60,-106" +
  "C-63,-118 -76,-124 -95,-124" +
  "C-113,-124 -126,-119 -130,-110" +
  "C-133,-104 -156,-104 -174.68,-102.56";

export const HEAD_BODY = (() => {
  if (!logo.body.includes(BRIM_SEGMENTS)) {
    throw new Error("ghost: the logo's body changed; redraw CROWN in parts.tsx");
  }
  return logo.body.replace(BRIM_SEGMENTS, CROWN);
})();

// ---------- Silhouettes ----------

type Layer = "stroke" | "fill" | "solo";
const LayerContext = createContext<Layer>("solo");

/**
 * Draws its shapes as one outline: every shape's stroke first, then every
 * shape's fill on top, so where an arm joins the body there is no line, the
 * way a sheet ghost's arm is part of the sheet.
 */
export function Union({ children }: { children: ReactNode }) {
  return (
    <>
      <LayerContext.Provider value="stroke">{children}</LayerContext.Provider>
      <LayerContext.Provider value="fill">{children}</LayerContext.Provider>
    </>
  );
}

const LAYER_CLASS: Record<Layer, string> = {
  stroke: "g-sil-stroke",
  fill: "g-sil-fill",
  solo: "g-shape",
};

/** A closed shape that joins the Union around it (or stands alone outside one). */
export function Shape({
  d,
  transition,
}: {
  /** One path, or keyframes with the same commands. */
  d: string | string[];
  transition?: Transition;
}) {
  const layer = useContext(LayerContext);
  if (typeof d === "string") return <path d={d} className={LAYER_CLASS[layer]} />;
  return (
    <motion.path
      className={LAYER_CLASS[layer]}
      initial={{ d: d[0] }}
      animate={{ d }}
      transition={transition}
    />
  );
}

type Point = readonly [number, number];

const fmt = (n: number) => n.toFixed(2);

/**
 * A ghost's arm: a soft flap from a wide root (hidden in the body) to a round
 * tip. `bend` pushes its middle sideways, positive to the left of travel.
 */
export function flap(
  root: Point,
  tip: Point,
  rootWidth: number,
  tipWidth: number,
  bend = 0,
): string {
  const [x0, y0] = root;
  const [x1, y1] = tip;
  const length = Math.hypot(x1 - x0, y1 - y0);
  const ux = (x1 - x0) / length;
  const uy = (y1 - y0) / length;
  const nx = uy;
  const ny = -ux;
  const r0 = rootWidth / 2;
  const r1 = tipWidth / 2;
  const mx = (x0 + x1) / 2 + nx * bend;
  const my = (y0 + y1) / 2 + ny * bend;
  const rm = (r0 + r1) / 2;
  const p = (x: number, y: number) => `${fmt(x)},${fmt(y)}`;
  return (
    `M${p(x0 + nx * r0, y0 + ny * r0)}` +
    ` Q${p(mx + nx * rm, my + ny * rm)} ${p(x1 + nx * r1, y1 + ny * r1)}` +
    ` A${fmt(r1)},${fmt(r1)} 0 0 1 ${p(x1 - nx * r1, y1 - ny * r1)}` +
    ` Q${p(mx - nx * rm, my - ny * rm)} ${p(x0 - nx * r0, y0 - ny * r0)} Z`
  );
}

// ---------- Body parts ----------

export function Hat({ style, className }: { style?: CSSProperties; className?: string }) {
  return (
    <g className={className} style={style}>
      <path d={logo.hat} className="g-shape" />
      <path d={logo.band} className="g-line" />
    </g>
  );
}

export type EyeMode = "open" | "closed" | "wide";

function ClosedEye({ eye }: { eye: Eye }) {
  const w = eye.rx + 1.5;
  return (
    <path
      d={`M${fmt(eye.cx - w)},${fmt(eye.cy - 1)} Q${fmt(eye.cx)},${fmt(eye.cy + 7)} ${fmt(eye.cx + w)},${fmt(eye.cy - 1)}`}
      className="g-line"
    />
  );
}

/**
 * Both eyes. They blink on their own (CSS) and, when given motion values,
 * look toward the pointer.
 */
export function Eyes({
  mode = "open",
  lookX,
  lookY,
  blink = true,
}: {
  mode?: EyeMode;
  lookX?: MotionValue<number>;
  lookY?: MotionValue<number>;
  blink?: boolean;
}) {
  if (mode === "closed") {
    return (
      <g>
        <ClosedEye eye={EYES[0]} />
        <ClosedEye eye={EYES[1]} />
      </g>
    );
  }
  const grow = mode === "wide" ? 1.45 : 1;
  return (
    <motion.g style={{ x: lookX, y: lookY }}>
      <g className={blink ? "g-blink" : undefined}>
        {EYES.map((e) => (
          <ellipse
            key={e.cx}
            cx={e.cx}
            cy={e.cy}
            rx={e.rx * grow}
            ry={e.ry * grow}
            className="g-dot"
          />
        ))}
      </g>
    </motion.g>
  );
}

/** A round-capped bar for props (a magnifier's handle), outlined like everything else. */
export function Bar({ d, width = 8 }: { d: string; width?: number }) {
  return (
    <g>
      <path d={d} className="g-tube-out" style={{ strokeWidth: width + LINE * 2 }} />
      <path d={d} className="g-tube-in" style={{ strokeWidth: width }} />
    </g>
  );
}

/**
 * The ghost as in the logo: body (with any `limbs` joined to it), eyes, hat.
 * `behind` draws before the body, `front` after the eyes.
 */
export function LogoGhost({
  behind,
  limbs,
  front,
  eyes,
  hat,
}: {
  behind?: ReactNode;
  limbs?: ReactNode;
  front?: ReactNode;
  eyes?: ReactNode;
  hat?: ReactNode;
}) {
  return (
    <g>
      {behind}
      <Union>
        <Shape d={HEAD_BODY} />
        {limbs}
      </Union>
      {eyes ?? <Eyes />}
      {front}
      {hat ?? <Hat />}
    </g>
  );
}
