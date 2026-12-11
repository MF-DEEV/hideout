import { useReducedMotion } from "motion/react";
import { useLayoutEffect, useRef, useState, type CSSProperties } from "react";
import { siArc, siBrave, siGooglechrome, siGooglemeet, siQuicktime, siZoom } from "simple-icons";

import { marqueeCopies } from "../lib/marquee.ts";
import { Keys, START_KEYS, START_LABEL } from "../ui/Keys.tsx";
import { Reveal } from "../ui/Reveal.tsx";

/** What Hideout notices by itself (README: "It notices the share"). Edge is in too, but has no Simple Icons logo. */
const APPS = [siGooglemeet, siZoom, siGooglechrome, siBrave, siArc, siQuicktime];

/** Marquee speed, in px per second. */
const SPEED = 40;

function LogoSet({ setRef }: { setRef?: React.Ref<HTMLUListElement> }) {
  return (
    <ul ref={setRef} className="marquee-set" aria-hidden="true">
      {APPS.map((icon) => (
        <li key={icon.title} className="shrink-0">
          <svg viewBox="0 0 24 24" className="size-12 fill-paper sm:size-14">
            <path d={icon.path} />
          </svg>
        </li>
      ))}
    </ul>
  );
}

/**
 * The logos slide left forever. The strip holds as many copies of the set as
 * its box needs (measured, so wide screens never see a gap) and moves by one
 * set width per loop, so the loop seam can't be seen.
 */
function Marquee() {
  const box = useRef<HTMLDivElement>(null);
  const first = useRef<HTMLUListElement>(null);
  const [size, setSize] = useState({ set: 0, copies: 2 });
  useLayoutEffect(() => {
    const measure = () => {
      const set = first.current?.offsetWidth ?? 0;
      const width = box.current?.clientWidth ?? 0;
      const copies = marqueeCopies(width, set);
      setSize((s) => (s.set === set && s.copies === copies ? s : { set, copies }));
    };
    measure();
    const ro = new ResizeObserver(measure);
    if (box.current) ro.observe(box.current);
    if (first.current) ro.observe(first.current);
    return () => ro.disconnect();
  }, []);
  const style = {
    "--set": `${String(size.set)}px`,
    "--marquee-time": `${String(Math.max(8, size.set / SPEED))}s`,
  } as CSSProperties;
  return (
    <div ref={box} className="marquee mt-10">
      <div className="marquee-run" style={style} data-ready={size.set > 0 ? "" : undefined}>
        {Array.from({ length: size.copies }, (_, i) => (
          <LogoSet key={i} setRef={i === 0 ? first : undefined} />
        ))}
      </div>
    </div>
  );
}

export function WorksWith() {
  const reduce = useReducedMotion() ?? false;
  return (
    <section aria-labelledby="works-title" className="py-20 md:py-28">
      <div className="mx-auto max-w-[1400px] px-4 sm:px-8">
        <Reveal>
          <h2 id="works-title" className="font-display text-2xl sm:text-3xl">
            Notices these on its own
          </h2>
        </Reveal>
      </div>
      <ul className="sr-only">
        {APPS.map((icon) => (
          <li key={icon.title}>{icon.title}</li>
        ))}
      </ul>
      {reduce ? (
        <div className="marquee-still mt-10">
          <LogoSet />
        </div>
      ) : (
        <Marquee />
      )}
      <div className="mx-auto max-w-[1400px] px-4 sm:px-8">
        <Reveal className="mt-10 flex flex-wrap items-center gap-4 text-lg text-mute">
          <span>Using something else? Press</span>
          <Keys keys={START_KEYS} label={START_LABEL} className="text-paper" />
          <span>before you share.</span>
        </Reveal>
      </div>
    </section>
  );
}
