// The Hideout logo, drawn from its own paths. With `draw`, the lines write
// themselves in (the letters one after another) on mount or when the logo
// scrolls into view, then the eyes pop.
import { motion, useReducedMotion } from "motion/react";

import { logo } from "./logo.ts";

const EASE = [0.65, 0, 0.35, 1] as const;

export function Wordmark({
  draw = false,
  ghost = true,
  keepFrame = false,
  className,
  label = "Hideout",
  delay = 0,
}: {
  /** Write the lines in on mount, or once the logo is in view. */
  draw?: false | "mount" | "view";
  ghost?: boolean;
  /** Without the ghost, keep the full logo frame (to lay a ghost over it). */
  keepFrame?: boolean;
  className?: string;
  label?: string;
  delay?: number;
}) {
  const reduce = useReducedMotion() ?? false;
  const animate = draw !== false && !reduce;
  const [x, y, w, h] = logo.viewBox.split(" ").map(Number) as [number, number, number, number];
  const view =
    ghost || keepFrame ? logo.viewBox : `-6 ${String(y)} ${String(x + w + 6)} ${String(h)}`;
  const target = draw === "view" ? "whileInView" : "animate";
  const line = (d: string, i: number, duration: number) => (
    <motion.path
      key={i}
      d={d}
      initial={animate ? { pathLength: 0 } : false}
      {...{ [target]: { pathLength: 1 } }}
      viewport={{ once: true, amount: 0.4 }}
      transition={{ duration, delay: delay + i * 0.25, ease: EASE }}
    />
  );
  return (
    <svg viewBox={view} className={className} role="img" aria-label={label}>
      <g
        fill="none"
        stroke="currentColor"
        strokeWidth="4.5"
        strokeLinejoin="round"
        strokeLinecap="round"
      >
        {ghost && [logo.body, logo.hat, logo.band].map((d, i) => line(d, i, 1.1))}
        {line(logo.wordmark, ghost ? 2 : 0, 2.2)}
      </g>
      {ghost &&
        logo.eyes.map((e, i) => (
          <motion.ellipse
            key={e.cx}
            cx={e.cx}
            cy={e.cy}
            rx={e.rx}
            ry={e.ry}
            fill="currentColor"
            initial={animate ? { scale: 0 } : false}
            {...{ [target]: { scale: 1 } }}
            viewport={{ once: true, amount: 0.4 }}
            style={{ transformBox: "fill-box", originX: "50%", originY: "50%" }}
            transition={{
              type: "spring",
              stiffness: 420,
              damping: 13,
              delay: delay + 1.3 + i * 0.08,
            }}
          />
        ))}
    </svg>
  );
}

/** Where the ghost sits inside the full logo frame, as CSS percentages. */
export function ghostBoxInLogo(ghostView: string): {
  left: string;
  top: string;
  width: string;
  height: string;
} {
  const [lx, ly, lw, lh] = logo.viewBox.split(" ").map(Number) as [number, number, number, number];
  const [gx, gy, gw, gh] = ghostView.split(" ").map(Number) as [number, number, number, number];
  const pct = (n: number) => `${(n * 100).toFixed(3)}%`;
  return {
    left: pct((gx - lx) / lw),
    top: pct((gy - ly) / lh),
    width: pct(gw / lw),
    height: pct(gh / lh),
  };
}
