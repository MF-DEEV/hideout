// The ghost from the logo, cut into parts that poses can move on their own.
// Coordinates are the logo's own (see docs/media/logo-white.svg): the ghost
// leans right, its tail ends near (-250, 18) and the brim tip near (-18, -74).
import { motion, type MotionValue } from "motion/react";
import type { CSSProperties, ReactNode } from "react";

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

export function Body({ className }: { className?: string }) {
  return <path d={logo.body} className={`g-shape ${className ?? ""}`} />;
}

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
      d={`M${eye.cx - w},${eye.cy - 1} Q${eye.cx},${eye.cy + 7} ${eye.cx + w},${eye.cy - 1}`}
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
  scale = 1,
  blink = true,
}: {
  mode?: EyeMode;
  lookX?: MotionValue<number>;
  lookY?: MotionValue<number>;
  scale?: number;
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
  const grow = mode === "wide" ? 1.45 * scale : scale;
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

/**
 * A rubber-hose limb: a round-capped tube drawn as a wide outline stroke with
 * an ink stroke inside. Drawn before the body, its root hides behind it.
 */
export function Tube({
  d,
  width = 10,
  className,
}: {
  d: string;
  width?: number;
  className?: string;
}) {
  return (
    <g className={className}>
      <path d={d} className="g-tube-out" style={{ strokeWidth: width + LINE * 2 }} />
      <path d={d} className="g-tube-in" style={{ strokeWidth: width }} />
    </g>
  );
}

/** A tube whose path animates between shapes (same commands in every shape). */
export function MotionTube({
  d,
  width = 10,
  transition,
}: {
  d: string[];
  width?: number;
  transition?: object;
}) {
  return (
    <g>
      <motion.path
        className="g-tube-out"
        style={{ strokeWidth: width + LINE * 2 }}
        initial={{ d: d[0] }}
        animate={{ d }}
        transition={transition}
      />
      <motion.path
        className="g-tube-in"
        style={{ strokeWidth: width }}
        initial={{ d: d[0] }}
        animate={{ d }}
        transition={transition}
      />
    </g>
  );
}

/** The ghost as in the logo: body, eyes, hat. Extra limbs go in `behind` or `front`. */
export function LogoGhost({
  behind,
  front,
  eyes,
  hat,
}: {
  behind?: ReactNode;
  front?: ReactNode;
  eyes?: ReactNode;
  hat?: ReactNode;
}) {
  return (
    <g>
      {behind}
      <Body />
      {eyes ?? <Eyes />}
      {front}
      {hat ?? <Hat />}
    </g>
  );
}
