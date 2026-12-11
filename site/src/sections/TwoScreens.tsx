import { motion, useReducedMotion, useScroll, useTransform } from "motion/react";
import { useRef } from "react";

import { Ghost } from "../ghost/Ghost.tsx";
import { useMedia } from "../lib/useMedia.ts";
import { media } from "../media.ts";
import { tvGeometry } from "../tv/geometry.ts";
import { Tv } from "../tv/Tv.tsx";
import { PopHeading, Reveal } from "../ui/Reveal.tsx";

const ASPECT = 16 / 9;

export function TwoScreens() {
  const ref = useRef<HTMLDivElement>(null);
  const reduce = useReducedMotion() ?? false;
  const wide = useMedia("(min-width: 768px)");
  const { scrollYProgress } = useScroll({ target: ref, offset: ["start end", "center center"] });
  const scale = useTransform(scrollYProgress, [0, 1], [0.84, 1]);
  const tilt = useTransform(scrollYProgress, [0, 1], [-2.5, 0]);
  // The peeking ghost's ledge is the TV's top edge.
  const g = tvGeometry(ASPECT, wide);
  const topEdge = ((60 - g.view.y) / g.view.h) * 100;
  return (
    <section aria-labelledby="film-title" className="px-4 py-24 sm:px-8 md:py-36">
      <div className="mx-auto max-w-[1400px]">
        <PopHeading
          id="film-title"
          plain="Same call,"
          outline="two screens"
          className="font-display text-[clamp(2rem,5vw,4.2rem)] leading-[1.04]"
        />
        <Reveal delay={0.1}>
          <p className="mt-5 max-w-[46ch] text-lg leading-relaxed text-mute sm:text-xl">
            Left is your Mac. Right is what Alex sees in the call, at the same moment.
          </p>
        </Reveal>
        <motion.div
          ref={ref}
          className="relative mx-auto mt-16 max-w-[1180px] md:mt-24"
          style={reduce || !wide ? undefined : { scale, rotate: tilt }}
        >
          <div
            className="pointer-events-none absolute z-10 w-[22%]"
            style={{ left: "66%", bottom: `${String(100 - topEdge)}%` }}
          >
            <Ghost pose="peek" ledge={false} className="w-full" />
          </div>
          <Tv
            {...media.pov}
            name="the two-screen film"
            fit="contain"
            aspect={ASPECT}
            panel={wide}
          />
        </motion.div>
      </div>
    </section>
  );
}
