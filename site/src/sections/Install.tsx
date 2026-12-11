import { AppleLogo, GithubLogo } from "@phosphor-icons/react";

import { Ghost } from "../ghost/Ghost.tsx";
import { DOWNLOAD, QUARANTINE_COMMAND, REPO } from "../lib/links.ts";
import { CopyCommand } from "../ui/CopyCommand.tsx";
import { PopHeading, Reveal } from "../ui/Reveal.tsx";

export function Install() {
  return (
    <section
      id="install"
      aria-labelledby="install-title"
      className="scroll-mt-[72px] px-4 py-24 sm:px-8 md:py-36"
    >
      <div className="mx-auto flex max-w-[900px] flex-col items-center text-center">
        <Reveal>
          <Ghost pose="wave" className="w-[min(70vw,340px)]" />
        </Reveal>
        <PopHeading
          id="install-title"
          plain="Get"
          outline="Hideout"
          className="mt-8 font-display text-[clamp(2.6rem,7vw,6rem)] leading-none"
        />
        <Reveal delay={0.1}>
          <p className="mt-6 text-lg text-mute sm:text-xl">
            Free and open source. Needs macOS 26 or newer.
          </p>
          <div className="mt-9 flex flex-wrap justify-center gap-4">
            <a href={DOWNLOAD} className="btn btn-solid">
              <AppleLogo weight="fill" aria-hidden="true" />
              Download for Mac
            </a>
            <a href={REPO} className="btn btn-ghost">
              <GithubLogo weight="bold" aria-hidden="true" />
              View on GitHub
            </a>
          </div>
        </Reveal>
        <Reveal delay={0.2} className="mt-16 flex w-full flex-col items-center">
          <p className="max-w-[54ch] leading-relaxed text-mute">
            Hideout isn&apos;t notarized, so macOS blocks the first launch. Click Open Anyway in
            System Settings, Privacy &amp; Security, or run this:
          </p>
          <div className="mt-5 flex w-full justify-center">
            <CopyCommand command={QUARANTINE_COMMAND} />
          </div>
        </Reveal>
      </div>
    </section>
  );
}
