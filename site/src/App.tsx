import { BoilFilters, useBoil } from "./ghost/boil.tsx";
import { useSmoothScroll } from "./lib/smooth.ts";
import { Channels } from "./sections/Channels.tsx";
import { Footer } from "./sections/Footer.tsx";
import { Hero } from "./sections/Hero.tsx";
import { Install } from "./sections/Install.tsx";
import { Nav } from "./sections/Nav.tsx";
import { Privacy } from "./sections/Privacy.tsx";
import { Quiet } from "./sections/Quiet.tsx";
import { Setup } from "./sections/Setup.tsx";
import { TwoScreens } from "./sections/TwoScreens.tsx";
import { WorksWith } from "./sections/WorksWith.tsx";

export function App() {
  useBoil();
  useSmoothScroll();
  return (
    <>
      <BoilFilters />
      <a href="#main" className="skip-link">
        Skip to content
      </a>
      <Nav />
      <main id="main">
        <Hero />
        <TwoScreens />
        <Channels />
        <Quiet />
        <WorksWith />
        <Privacy />
        <Setup />
        <Install />
      </main>
      <Footer />
      <div className="grain" aria-hidden="true" />
      <div className="vignette" aria-hidden="true" />
    </>
  );
}
