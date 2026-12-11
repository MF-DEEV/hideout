// The Hideout logo, drawn from its own paths. With `draw`, the lines write
// themselves in on mount (the letters one after another), then the eyes pop.
import { motion, useReducedMotion } from "motion/react";

import { logo } from "./logo.ts";

const EASE = [0.65, 0, 0.35, 1] as const;

export function Wordmark({
  draw = false,
  ghost = true,
  className,
  label = "Hideout",
  delay = 0,
}: {
  draw?: boolean;
  ghost?: boolean;
  className?: string;
  label?: string;
  delay?: number;
}) {
  const reduce = useReducedMotion() ?? false;
  const animate = draw && !reduce;
  const [x, y, w, h] = logo.viewBox.split(" ").map(Number) as [number, number, number, number];
  // Without the ghost, crop to the letters (they start at x = 4).
  const view = ghost ? logo.viewBox : `-6 ${String(y)} ${String(x + w + 6)} ${String(h)}`;
  const line = (d: string, i: number, duration: number) => (
    <motion.path
      key={i}
      d={d}
      initial={animate ? { pathLength: 0 } : false}
      animate={{ pathLength: 1 }}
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
            animate={{ scale: 1 }}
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
