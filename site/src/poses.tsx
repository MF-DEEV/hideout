// A working page (dev only, not built): every ghost pose and the style tile
// the landing page is made from, to review before the sections are built.
import "./fonts.ts";
import "./styles/global.css";

import {
  AppleLogo,
  Copy,
  EyeSlash,
  GithubLogo,
  Keyboard,
  LockKey,
  Monitor,
  MoonStars,
  ShieldCheck,
  Siren,
} from "@phosphor-icons/react";
import { StrictMode, useState } from "react";
import { createRoot } from "react-dom/client";

import { Wordmark } from "./brand/Wordmark.tsx";
import { BoilFilters, useBoil } from "./ghost/boil.tsx";
import { Ghost, POSES, type Pose } from "./ghost/Ghost.tsx";
import { media } from "./media.ts";
import { Tv } from "./tv/Tv.tsx";

const WHERE: Record<Pose, string> = {
  lean: "Hero. Blinks, eyes follow the pointer, tips the hat on hover.",
  peek: "Footer and section edges. Pops up over a ledge.",
  detective: "It notices the share. Sweeps a magnifying glass.",
  curtain: "Hide private apps. Pulls a blind down over a window.",
  alarm: "Warnings while you share. Hat jumps, eyes go wide.",
  sleep: "Do Not Disturb. Z's drift past the moon.",
  shh: "Privacy. Nothing leaves your Mac.",
  notch: "Menu bar, notch or nowhere. Hangs out in the notch.",
  wave: "Install. Waves you in.",
};

const CHANNELS = ["detect", "hide", "watch", "notch"] as const;

function Page() {
  useBoil();
  const [channel, setChannel] = useState(0);
  const [burst, setBurst] = useState(0);
  const clip = media[CHANNELS[channel] ?? "detect"];
  return (
    <main className="mx-auto max-w-[1400px] px-4 pb-32 sm:px-8">
      <BoilFilters />
      <div className="grain" aria-hidden="true" />
      <div className="vignette" aria-hidden="true" />

      <header className="pt-16 pb-20">
        <Wordmark draw="mount" className="w-full max-w-[1100px] text-paper" />
      </header>

      <section aria-labelledby="poses">
        <h2 id="poses" className="font-display text-3xl sm:text-5xl">
          The ghost, <span className="outline-text">9 ways</span>
        </h2>
        <div className="mt-10 grid grid-cols-1 gap-x-8 gap-y-14 sm:grid-cols-2 lg:grid-cols-3">
          {POSES.map((pose) => (
            <figure key={pose} className="m-0">
              <div className="relative aspect-[4/3] rounded-[28px] border-[length:var(--line)] border-paper/15">
                <Ghost
                  pose={pose}
                  className="absolute inset-6 h-[calc(100%-3rem)] w-[calc(100%-3rem)]"
                />
              </div>
              <figcaption className="mt-4">
                <span className="font-display text-xl">{pose}</span>
                <p className="mt-1 text-mute">{WHERE[pose]}</p>
              </figcaption>
            </figure>
          ))}
          <figure className="m-0">
            <div className="relative aspect-[4/3] rounded-[28px] border-[length:var(--line)] border-paper/15">
              <Ghost
                pose="lean"
                className="hat-up absolute inset-6 h-[calc(100%-3rem)] w-[calc(100%-3rem)]"
              />
            </div>
            <figcaption className="mt-4">
              <span className="font-display text-xl">lean, hat tipped</span>
              <p className="mt-1 text-mute">What hovering the hero ghost does.</p>
            </figcaption>
          </figure>
        </div>
      </section>

      <section
        aria-labelledby="type"
        className="mt-32 grid grid-cols-1 gap-16 lg:grid-cols-[1.1fr_1fr]"
      >
        <div>
          <h2 id="type" className="font-display text-4xl leading-[1.05] sm:text-6xl">
            Share your screen. <span className="outline-text">Not your secrets.</span>
          </h2>
          <p className="mt-6 max-w-[52ch] text-lg leading-relaxed text-mute">
            Hideout turns on Do Not Disturb when you start presenting and hides the apps you'd
            rather nobody saw. When you stop, it all comes back.
          </p>
          <div className="mt-10 flex flex-wrap gap-5">
            <a className="btn btn-solid" href="#">
              <AppleLogo weight="fill" aria-hidden="true" /> Download for Mac
            </a>
            <a className="btn btn-ghost" href="#">
              <GithubLogo weight="bold" aria-hidden="true" /> GitHub
            </a>
          </div>
          <div className="mt-12 flex flex-wrap items-center gap-3 text-xl">
            <span className="key">⌃</span>
            <span className="key">⌥</span>
            <span className="key">⌘</span>
            <span className="key">G</span>
            <span className="ml-3 text-base text-mute">Start Hideout before any share</span>
          </div>
          <div className="mt-10 flex max-w-2xl items-center justify-between gap-4 rounded-2xl border-[length:var(--line)] border-paper px-5 py-4 font-mono text-sm sm:text-base">
            <code className="min-w-0 overflow-x-auto whitespace-nowrap">
              xattr -dr com.apple.quarantine /Applications/Hideout.app
            </code>
            <button
              type="button"
              className="grid size-11 shrink-0 place-items-center rounded-xl hover:bg-paper/10"
              aria-label="Copy the command"
            >
              <Copy size={22} weight="bold" aria-hidden="true" />
            </button>
          </div>
          <div className="mt-14 flex flex-wrap gap-8 text-paper">
            {[Monitor, EyeSlash, MoonStars, Siren, ShieldCheck, LockKey, Keyboard].map(
              (Icon, i) => (
                <Icon key={i} size={44} weight="regular" aria-hidden="true" />
              ),
            )}
          </div>
        </div>
        <div className="grid content-start gap-12">
          <Tv {...media.pov} name="the two-screen film" fit="contain" aspect={16 / 9} channel={1} />
          <div>
            <Tv
              src={clip.src}
              poster={clip.poster}
              label={clip.label}
              name="the recording"
              panel={false}
              aspect={16 / 10}
              focus="top"
              burst={burst}
            />
            <div className="mt-6 flex flex-wrap gap-3">
              {CHANNELS.map((c, i) => (
                <button
                  key={c}
                  type="button"
                  aria-pressed={i === channel}
                  className={`btn ${i === channel ? "btn-solid" : "btn-ghost"} !min-h-11 !px-4 !text-sm`}
                  onClick={() => {
                    setChannel(i);
                    setBurst((b) => b + 1);
                  }}
                >
                  CH {i + 1} {c}
                </button>
              ))}
            </div>
          </div>
        </div>
      </section>
    </main>
  );
}

const root = document.getElementById("root");
if (root) {
  createRoot(root).render(
    <StrictMode>
      <Page />
    </StrictMode>,
  );
}
