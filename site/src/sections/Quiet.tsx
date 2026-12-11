import { Sparkle } from "@phosphor-icons/react";
import { motion, useReducedMotion } from "motion/react";

import { Ghost } from "../ghost/Ghost.tsx";
import { PopHeading, Reveal } from "../ui/Reveal.tsx";

/**
 * A few stars around the sleeping ghost: [left %, top %, size px, delay s,
 * also on phones]. On narrow screens only the ones clear of the text stay.
 */
const STARS: [number, number, number, number, boolean][] = [
  [8, 18, 22, 0, true],
  [18, 70, 14, 1.2, false],
  [30, 10, 12, 2.1, false],
  [70, 14, 18, 0.6, false],
  [84, 58, 24, 1.7, false],
  [92, 22, 12, 2.6, true],
  [62, 82, 14, 0.9, false],
  [6, 52, 12, 1.5, true],
];

export function Quiet() {
  const reduce = useReducedMotion() ?? false;
  return (
    <section
      aria-labelledby="quiet-title"
      className="relative overflow-hidden px-4 py-28 sm:px-8 md:py-40"
    >
      {STARS.map(([x, y, size, delay, phone]) => (
        <motion.span
          key={`${String(x)}-${String(y)}`}
          className={`absolute text-paper ${phone ? "" : "hidden md:block"}`}
          style={{ left: `${String(x)}%`, top: `${String(y)}%` }}
          aria-hidden="true"
          animate={reduce ? undefined : { opacity: [0.15, 1, 0.15], scale: [0.8, 1, 0.8] }}
          transition={{ duration: 3.2, repeat: Infinity, delay }}
        >
          <Sparkle size={size} weight="fill" />
        </motion.span>
      ))}
      <div className="relative mx-auto flex max-w-[1000px] flex-col items-center text-center">
        <Reveal>
          <Ghost pose="sleep" className="w-[min(72vw,360px)]" />
        </Reveal>
        <PopHeading
          id="quiet-title"
          plain="Notifications go"
          outline="quiet"
          className="mt-10 font-display text-[clamp(2rem,5.2vw,4.4rem)] leading-[1.04]"
        />
        <Reveal delay={0.1}>
          <p className="mx-auto mt-6 max-w-[48ch] text-lg leading-relaxed text-mute sm:text-xl">
            Do Not Disturb turns on when the share starts and off when it ends. If a Focus was
            already on, Hideout leaves it alone.
          </p>
        </Reveal>
      </div>
    </section>
  );
}
