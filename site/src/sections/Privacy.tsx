import { ArrowCounterClockwise, Code, EyeSlash } from "@phosphor-icons/react";
import type { ReactNode } from "react";

import { Ghost } from "../ghost/Ghost.tsx";
import { REPO } from "../lib/links.ts";
import { PopHeading, Reveal } from "../ui/Reveal.tsx";

function Cell({
  children,
  className,
  delay,
}: {
  children: ReactNode;
  className?: string;
  delay: number;
}) {
  return (
    <Reveal delay={delay} className={`cell ${className ?? ""}`}>
      {children}
    </Reveal>
  );
}

export function Privacy() {
  return (
    <section
      id="privacy"
      aria-labelledby="privacy-title"
      className="scroll-mt-[72px] px-4 py-24 sm:px-8 md:py-36"
    >
      <div className="mx-auto max-w-[1400px]">
        <PopHeading
          id="privacy-title"
          plain="Nothing leaves"
          outline="your Mac"
          className="font-display text-[clamp(2rem,5vw,4.2rem)] leading-[1.04]"
        />
        <div className="mt-14 grid grid-cols-1 gap-5 md:grid-cols-4 md:grid-rows-[auto_auto]">
          <Cell
            delay={0}
            className="flex flex-col justify-between gap-8 md:col-span-2 md:row-span-2"
          >
            <Ghost pose="shh" className="w-[min(100%,420px)] self-center" />
            <div>
              <h3 className="font-display text-2xl sm:text-3xl">No account, no network</h3>
              <p className="mt-3 max-w-[44ch] text-lg leading-relaxed text-mute">
                Hideout sends nothing anywhere. Window titles stay in memory and never reach a log
                or a file.
              </p>
            </div>
          </Cell>
          <Cell delay={0.08}>
            <EyeSlash size={56} aria-hidden="true" />
            <h3 className="mt-6 font-display text-xl">Invisible to the call</h3>
            <p className="mt-2 leading-relaxed text-mute">
              Hideout&apos;s own windows are hidden from screen capture. In tests with Chrome and
              Zoom, the call never saw them.
            </p>
          </Cell>
          <Cell delay={0.16}>
            <ArrowCounterClockwise size={56} aria-hidden="true" />
            <h3 className="mt-6 font-display text-xl">Undo after a crash</h3>
            <p className="mt-2 leading-relaxed text-mute">
              It writes down what it changed, as app and window IDs only, so it can put things back
              even after a force quit.
            </p>
          </Cell>
          <Cell delay={0.24} className="md:col-span-2">
            <div className="flex flex-col gap-6 lg:flex-row lg:items-center lg:justify-between">
              <div className="flex items-start gap-6">
                <Code size={56} aria-hidden="true" className="shrink-0" />
                <div>
                  <h3 className="font-display text-xl">Open source</h3>
                  <p className="mt-2 leading-relaxed text-mute">
                    MIT license. Read every line of it.
                  </p>
                </div>
              </div>
              <a href={REPO} className="btn btn-ghost btn-sm self-start lg:self-center">
                View on GitHub
              </a>
            </div>
          </Cell>
        </div>
      </div>
    </section>
  );
}
