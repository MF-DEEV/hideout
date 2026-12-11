// "Line boil": hand-drawn cartoons redraw every line a little differently on
// each frame. Three noise filters take turns every ~110 ms (animation on
// twos), so drawings marked .boil wobble the way a cartoon does. Under
// reduced motion, or with the tab hidden, the lines hold still.
import { useEffect } from "react";

const FRAMES = 3;
const STEP_MS = 110;

export function BoilFilters() {
  return (
    <svg width="0" height="0" aria-hidden="true" style={{ position: "absolute" }}>
      <defs>
        {Array.from({ length: FRAMES }, (_, i) => (
          <filter key={i} id={`boil-${String(i)}`} x="-5%" y="-5%" width="110%" height="110%">
            <feTurbulence
              type="fractalNoise"
              baseFrequency="0.035"
              numOctaves="2"
              seed={i * 7 + 3}
            />
            <feDisplacementMap
              in="SourceGraphic"
              scale="2.6"
              xChannelSelector="R"
              yChannelSelector="G"
            />
          </filter>
        ))}
      </defs>
    </svg>
  );
}

/** Steps the boil frame on <html data-boil>. */
export function useBoil(): void {
  useEffect(() => {
    const reduce = matchMedia("(prefers-reduced-motion: reduce)");
    // Touch screens skip the boil (see global.css), so nothing to step there.
    const touch = matchMedia("(pointer: coarse)");
    const root = document.documentElement;
    let timer = 0;
    let frame = 0;
    const stop = () => {
      clearInterval(timer);
      timer = 0;
    };
    const sync = () => {
      stop();
      if (reduce.matches || touch.matches || document.hidden) {
        root.dataset["boil"] = "0";
        return;
      }
      timer = window.setInterval(() => {
        frame = (frame + 1) % FRAMES;
        root.dataset["boil"] = String(frame);
      }, STEP_MS);
    };
    sync();
    reduce.addEventListener("change", sync);
    document.addEventListener("visibilitychange", sync);
    return () => {
      stop();
      reduce.removeEventListener("change", sync);
      document.removeEventListener("visibilitychange", sync);
    };
  }, []);
}
