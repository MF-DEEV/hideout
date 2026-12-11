import { Wordmark } from "../brand/Wordmark.tsx";
import { LICENSE, RELEASES, REPO } from "../lib/links.ts";

const LINKS = [
  { href: REPO, label: "GitHub" },
  { href: RELEASES, label: "Releases" },
  { href: LICENSE, label: "MIT license" },
];

export function Footer() {
  return (
    <footer className="relative overflow-hidden px-4 pt-20 sm:px-8">
      <div className="mx-auto flex max-w-[1400px] flex-col gap-6 sm:flex-row sm:items-center sm:justify-between">
        <p className="text-mute">Made by Dawid Buszta.</p>
        <ul className="flex flex-wrap gap-x-8 gap-y-2 font-display text-sm">
          {LINKS.map((l) => (
            <li key={l.label}>
              <a href={l.href} className="nav-link inline-block rounded-md py-3">
                {l.label}
              </a>
            </li>
          ))}
        </ul>
      </div>
      <div className="mx-auto mt-14 max-w-[1400px] translate-y-[18%] text-paper">
        <Wordmark draw="view" className="block w-full" label="Hideout" />
      </div>
    </footer>
  );
}
