import { useReducedMotion } from "motion/react";
import { siArc, siBrave, siGooglechrome, siGooglemeet, siQuicktime, siZoom } from "simple-icons";

import { Keys, START_KEYS, START_LABEL } from "../ui/Keys.tsx";
import { Reveal } from "../ui/Reveal.tsx";

/** What Hideout notices by itself (README: "It notices the share"). Edge is in too, but has no Simple Icons logo. */
const APPS = [siGooglemeet, siZoom, siGooglechrome, siBrave, siArc, siQuicktime];

function Logo({ icon }: { icon: { title: string; path: string } }) {
  return (
    <li className="shrink-0">
      <svg
        viewBox="0 0 24 24"
        className="size-12 fill-paper sm:size-14"
        role="img"
        aria-label={icon.title}
      >
        <title>{icon.title}</title>
        <path d={icon.path} />
      </svg>
    </li>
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
      <div className="marquee mt-10" data-still={reduce ? "" : undefined}>
        <ul className="marquee-track" aria-label="Apps Hideout notices">
          {APPS.map((icon) => (
            <Logo key={icon.title} icon={icon} />
          ))}
        </ul>
        {!reduce && (
          <ul className="marquee-track" aria-hidden="true">
            {APPS.map((icon) => (
              <Logo key={icon.title} icon={icon} />
            ))}
          </ul>
        )}
      </div>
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
