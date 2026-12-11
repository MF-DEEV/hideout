import { AppleLogo, GithubLogo } from "@phosphor-icons/react";
import { motion, useReducedMotion } from "motion/react";

import { ghostBoxInLogo, Wordmark } from "../brand/Wordmark.tsx";
import { Ghost } from "../ghost/Ghost.tsx";
import { DOWNLOAD, REPO } from "../lib/links.ts";

/** The lean pose's frame (Ghost.tsx), to lay the live ghost over the logo. */
const LEAN_VIEW = "-262 -162 256 206";

export function Hero() {
  const reduce = useReducedMotion() ?? false;
  const enter = (delay: number) =>
    reduce
      ? {}
      : {
          initial: { opacity: 0, y: 26 },
          animate: { opacity: 1, y: 0 },
          transition: { type: "spring" as const, stiffness: 120, damping: 16, delay },
        };
  return (
    <section
      id="top"
      className="relative flex min-h-[100svh] flex-col justify-center overflow-hidden px-4 pt-24 pb-14 sm:px-8"
    >
      <div className="spotlight" aria-hidden="true" />
      <div className="relative mx-auto w-full max-w-[1400px]">
        <div className="relative w-full max-w-[1040px] text-paper">
          <Wordmark draw="mount" ghost={false} keepFrame delay={0.5} className="block w-full" />
          <motion.div
            className="absolute"
            style={ghostBoxInLogo(LEAN_VIEW)}
            initial={reduce ? false : { x: "-60%", opacity: 0, rotate: -12 }}
            animate={{ x: "0%", opacity: 1, rotate: 0 }}
            transition={{ type: "spring", stiffness: 90, damping: 13, delay: 0.15 }}
          >
            <Ghost pose="lean" className="h-full w-full" />
          </motion.div>
        </div>

        <motion.h1
          className="mt-12 font-display text-[clamp(2.1rem,5.1vw,4.7rem)] leading-[1.04] tracking-tight sm:mt-14"
          {...enter(0.35)}
        >
          Share your screen.
          <br />
          <span className="outline-text">Keep your secrets.</span>
        </motion.h1>
        <motion.div
          className="mt-8 flex flex-col gap-8 lg:flex-row lg:items-end lg:justify-between"
          {...enter(0.5)}
        >
          <p className="max-w-[44ch] text-lg leading-relaxed text-mute sm:text-xl">
            Hideout turns on Do Not Disturb when you present and hides your private apps. Stop, and
            everything comes back.
          </p>
          <div className="flex flex-wrap gap-4">
            <a href={DOWNLOAD} className="btn btn-solid">
              <AppleLogo weight="fill" aria-hidden="true" />
              Download for Mac
            </a>
            <a href={REPO} className="btn btn-ghost">
              <GithubLogo weight="bold" aria-hidden="true" />
              View on GitHub
            </a>
          </div>
        </motion.div>
      </div>
    </section>
  );
}
