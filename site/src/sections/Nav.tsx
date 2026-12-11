import { AppleLogo, GithubLogo } from "@phosphor-icons/react";
import { useMotionValueEvent, useScroll } from "motion/react";
import { useState } from "react";

import { Wordmark } from "../brand/Wordmark.tsx";
import { DOWNLOAD, REPO } from "../lib/links.ts";

const LINKS = [
  { href: "#features", label: "Features" },
  { href: "#privacy", label: "Privacy" },
  { href: "#install", label: "Install" },
];

export function Nav() {
  const { scrollY } = useScroll();
  const [scrolled, setScrolled] = useState(false);
  useMotionValueEvent(scrollY, "change", (y) => setScrolled(y > 24));
  return (
    <header
      className={`fixed inset-x-0 top-0 z-50 transition-colors duration-300 ${
        scrolled ? "bg-ink/92 shadow-[0_var(--line)_0_0_rgb(242_241_236/0.12)]" : ""
      }`}
    >
      <nav
        aria-label="Main"
        className="mx-auto flex h-16 max-w-[1400px] items-center justify-between gap-4 px-4 sm:px-8"
      >
        <a
          href="#top"
          className="shrink-0 rounded-lg py-2 text-paper"
          aria-label="Hideout, back to the top"
        >
          <Wordmark className="h-7 w-auto sm:h-8" label="" />
        </a>
        <ul className="hidden items-center gap-9 font-display text-sm tracking-wide md:flex">
          {LINKS.map((l) => (
            <li key={l.href}>
              <a href={l.href} className="nav-link inline-block rounded-md py-3">
                {l.label}
              </a>
            </li>
          ))}
        </ul>
        <div className="flex items-center gap-2 sm:gap-3">
          <a
            href={REPO}
            className="grid size-11 place-items-center rounded-full transition-colors hover:bg-paper/10"
            aria-label="Hideout on GitHub"
          >
            <GithubLogo size={24} weight="bold" aria-hidden="true" />
          </a>
          <a href={DOWNLOAD} className="btn btn-solid btn-sm">
            <AppleLogo weight="fill" aria-hidden="true" />
            Download
          </a>
        </div>
      </nav>
    </header>
  );
}
