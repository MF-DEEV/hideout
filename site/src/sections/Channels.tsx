// The four things Hideout does, as TV channels. On wide screens the TV pins
// and scrolling flips through the channels (with a burst of snow); the
// buttons jump straight to one. On phones, and under reduced motion, the
// channels simply stack.
import {
  AnimatePresence,
  motion,
  useMotionValueEvent,
  useReducedMotion,
  useScroll,
} from "motion/react";
import { useRef, useState, type KeyboardEvent } from "react";

import { Ghost, type Pose } from "../ghost/Ghost.tsx";
import { channelAt, progressFor } from "../lib/channels.ts";
import { scrollToY } from "../lib/smooth.ts";
import { useMedia } from "../lib/useMedia.ts";
import { media, type Recording } from "../media.ts";
import { Tv } from "../tv/Tv.tsx";
import { HIDE_KEYS, HIDE_LABEL, Keys, START_KEYS, START_LABEL } from "../ui/Keys.tsx";
import { PopHeading, Reveal } from "../ui/Reveal.tsx";

interface Channel {
  label: string;
  title: string;
  body: string;
  pose: Pose;
  clip: Recording;
  name: string;
  focus: string;
  keys?: { keys: string[]; label: string; note: string };
}

const CHANNELS: Channel[] = [
  {
    label: "Detect",
    title: "It notices the share",
    body: "Start presenting in Meet, Zoom or a browser tab, or start a screen recording. About a second later, Do Not Disturb is on.",
    pose: "detective",
    clip: media.detect,
    name: "the detection recording",
    focus: "50% 0%",
  },
  {
    label: "Hide",
    title: "Hide private apps",
    body: "When the share starts, Messages, Mail, your password manager and the rest of your list disappear, and the desktop icons go under your wallpaper.",
    pose: "curtain",
    clip: media.hide,
    name: "the Hide Private Apps recording",
    focus: "50% 0%",
    keys: { keys: HIDE_KEYS, label: HIDE_LABEL, note: "or hide them by hand" },
  },
  {
    label: "Warn",
    title: "Warnings while you share",
    body: "If something private comes to the front, Hideout plays a sound and its menu bar icon turns red.",
    pose: "alarm",
    clip: media.watch,
    name: "the warning recording",
    focus: "75% 50%",
  },
  {
    label: "Notch",
    title: "Menu bar, notch or nowhere",
    body: "Keep Hideout in the menu bar, tucked around the notch, or out of sight with only its shortcuts.",
    pose: "notch",
    clip: media.notch,
    name: "the notch recording",
    focus: "50% 0%",
    keys: { keys: START_KEYS, label: START_LABEL, note: "Start Hideout" },
  },
];

const number = (i: number) => String(i + 1).padStart(2, "0");

export function Channels() {
  const reduce = useReducedMotion() ?? false;
  const wide = useMedia("(min-width: 1024px)");
  return (
    <section id="features" aria-labelledby="features-title" className="scroll-mt-[72px]">
      <div className="mx-auto max-w-[1400px] px-4 pt-10 sm:px-8">
        <PopHeading
          id="features-title"
          plain="Four channels,"
          outline="one ghost"
          className="font-display text-[clamp(2rem,5vw,4.2rem)] leading-[1.04]"
        />
      </div>
      {wide && !reduce ? <Pinned /> : <Stacked />}
    </section>
  );
}

function ChannelText({ c, i }: { c: Channel; i: number }) {
  return (
    <div>
      <div className="flex items-end gap-6">
        <span
          className="font-outline text-[clamp(5rem,9vw,8.5rem)] leading-[0.8]"
          aria-hidden="true"
        >
          {number(i)}
        </span>
        <Ghost pose={c.pose} className="h-[clamp(6.5rem,12vw,10.5rem)] w-auto max-w-[60%]" />
      </div>
      <h3 className="mt-8 font-display text-[clamp(1.6rem,2.8vw,2.6rem)] leading-tight">
        <span className="sr-only">Channel {i + 1}: </span>
        {c.title}
      </h3>
      <p className="mt-4 max-w-[42ch] text-lg leading-relaxed text-mute">{c.body}</p>
      {c.keys && (
        <div className="mt-6 flex flex-wrap items-center gap-4 text-lg">
          <Keys keys={c.keys.keys} label={c.keys.label} />
          <span className="text-base text-mute">{c.keys.note}</span>
        </div>
      )}
    </div>
  );
}

function Pinned() {
  const ref = useRef<HTMLDivElement>(null);
  const { scrollYProgress } = useScroll({ target: ref, offset: ["start start", "end end"] });
  const [index, setIndex] = useState(0);
  const [burst, setBurst] = useState(0);
  const tabs = useRef<(HTMLButtonElement | null)[]>([]);
  useMotionValueEvent(scrollYProgress, "change", (p) => {
    const next = channelAt(p, CHANNELS.length);
    if (next === index) return;
    setIndex(next);
    setBurst((b) => b + 1);
  });

  const jump = (i: number) => {
    const el = ref.current;
    if (!el) return;
    const top = el.getBoundingClientRect().top + window.scrollY;
    const travel = el.offsetHeight - window.innerHeight;
    scrollToY(top + travel * progressFor(i, CHANNELS.length));
  };
  const onKey = (event: KeyboardEvent<HTMLButtonElement>, i: number) => {
    const step =
      event.key === "ArrowRight" || event.key === "ArrowDown"
        ? 1
        : event.key === "ArrowLeft" || event.key === "ArrowUp"
          ? -1
          : 0;
    if (step === 0) return;
    event.preventDefault();
    const next = (i + step + CHANNELS.length) % CHANNELS.length;
    tabs.current[next]?.focus();
    jump(next);
  };

  const c = CHANNELS[index] ?? CHANNELS[0]!;
  return (
    <div
      ref={ref}
      className="relative"
      style={{ height: `calc(100svh + ${String(CHANNELS.length * 75)}svh)` }}
    >
      <div className="sticky top-0 flex h-[100svh] items-center overflow-hidden">
        <div className="mx-auto grid w-full max-w-[1400px] grid-cols-[0.85fr_1.15fr] items-center gap-14 px-8 pt-16">
          <div aria-live="polite" className="min-h-[30rem]">
            <AnimatePresence mode="wait">
              <motion.div
                key={index}
                initial={{ opacity: 0, y: 30 }}
                animate={{ opacity: 1, y: 0 }}
                exit={{ opacity: 0, y: -18 }}
                transition={{ type: "spring", stiffness: 170, damping: 20 }}
              >
                <ChannelText c={c} i={index} />
              </motion.div>
            </AnimatePresence>
          </div>
          <div>
            <Tv
              src={c.clip.src}
              poster={c.clip.poster}
              label={c.clip.label}
              name={c.name}
              focus={c.focus}
              channel={index + 1}
              burst={burst}
            />
            <div
              className="mt-6 flex flex-wrap justify-center gap-3"
              role="group"
              aria-label="Channels"
            >
              {CHANNELS.map((ch, i) => (
                <button
                  key={ch.label}
                  ref={(el) => {
                    tabs.current[i] = el;
                  }}
                  type="button"
                  aria-pressed={i === index}
                  onClick={() => jump(i)}
                  onKeyDown={(e) => onKey(e, i)}
                  className={`btn btn-sm ${i === index ? "btn-solid" : "btn-ghost"}`}
                >
                  <span aria-hidden="true">CH {i + 1}</span>
                  <span className="sr-only">Channel {i + 1}:</span> {ch.label}
                </button>
              ))}
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}

function Stacked() {
  return (
    <div className="mx-auto grid max-w-[1400px] grid-cols-1 gap-24 px-4 pt-14 pb-10 sm:px-8 md:gap-32">
      {CHANNELS.map((c, i) => (
        <Reveal key={c.label} className="grid grid-cols-1 items-center gap-10 md:grid-cols-2">
          <ChannelText c={c} i={i} />
          <Tv
            src={c.clip.src}
            poster={c.clip.poster}
            label={c.clip.label}
            name={c.name}
            focus={c.focus}
            panel={false}
          />
        </Reveal>
      ))}
    </div>
  );
}
