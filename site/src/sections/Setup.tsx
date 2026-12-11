import { Hand, MoonStars, Record } from "@phosphor-icons/react";
import { useState } from "react";

import { media } from "../media.ts";
import { Tv } from "../tv/Tv.tsx";
import { PopHeading, Reveal } from "../ui/Reveal.tsx";

const ASKS = [
  {
    icon: Record,
    title: "Screen Recording",
    body: "To read window names and notice a share.",
  },
  {
    icon: Hand,
    title: "Accessibility",
    body: "To minimize single windows and spot a shared browser tab.",
  },
  {
    icon: MoonStars,
    title: "Focus shortcuts",
    body: "Two shortcuts that switch Do Not Disturb. macOS gives apps no other way.",
  },
];

const SCREENS = [
  { label: "Setup", clip: media.setup, name: "the setup recording" },
  { label: "Settings", clip: media.settings, name: "the Settings recording" },
];

export function Setup() {
  const [screen, setScreen] = useState(0);
  const [burst, setBurst] = useState(0);
  const s = SCREENS[screen] ?? SCREENS[0]!;
  return (
    <section aria-labelledby="setup-title" className="px-4 py-24 sm:px-8 md:py-36">
      <div className="mx-auto grid max-w-[1400px] grid-cols-1 items-center gap-14 lg:grid-cols-[1fr_1fr] lg:gap-20">
        <Reveal className="order-2 lg:order-1">
          <Tv
            src={s.clip.src}
            poster={s.clip.poster}
            label={s.clip.label}
            name={s.name}
            aspect={4 / 3}
            panel={false}
            fit="contain"
            burst={burst}
          />
          <div className="mt-6 flex justify-center gap-3" role="group" aria-label="Recording">
            {SCREENS.map((x, i) => (
              <button
                key={x.label}
                type="button"
                aria-pressed={i === screen}
                className={`btn btn-sm ${i === screen ? "btn-solid" : "btn-ghost"}`}
                onClick={() => {
                  if (i === screen) return;
                  setScreen(i);
                  setBurst((b) => b + 1);
                }}
              >
                {x.label}
              </button>
            ))}
          </div>
        </Reveal>
        <div className="order-1 lg:order-2">
          <PopHeading
            id="setup-title"
            plain="Three yeses,"
            outline="asked once"
            className="font-display text-[clamp(2rem,4.6vw,3.8rem)] leading-[1.04]"
          />
          <ul className="mt-12 grid gap-10">
            {ASKS.map((a, i) => (
              <li key={a.title}>
                <Reveal delay={i * 0.08} className="flex items-start gap-6">
                  <span className="grid size-20 shrink-0 place-items-center rounded-[22px] border-[length:var(--line)] border-paper">
                    <a.icon size={40} aria-hidden="true" />
                  </span>
                  <span>
                    <span className="block font-display text-xl sm:text-2xl">{a.title}</span>
                    <span className="mt-1 block text-lg leading-relaxed text-mute">{a.body}</span>
                  </span>
                </Reveal>
              </li>
            ))}
          </ul>
          <Reveal delay={0.3}>
            <p className="mt-10 max-w-[48ch] text-mute">
              Each one has a button that opens the right page in System Settings.
            </p>
          </Reveal>
        </div>
      </div>
    </section>
  );
}
