// Smooth scrolling with Lenis. Off under reduced motion, where the page
// scrolls natively and jumps straight to anchors. Sections keep clear of the
// fixed nav with scroll-margin-top, which Lenis honors too.
import Lenis from "lenis";
import { useReducedMotion } from "motion/react";
import { useEffect } from "react";

let lenis: Lenis | null = null;

export function useSmoothScroll(): void {
  const reduce = useReducedMotion() ?? false;
  useEffect(() => {
    // Phones keep their own scrolling: native momentum is smoother there than any smoothing.
    if (reduce || matchMedia("(pointer: coarse)").matches) return;
    lenis = new Lenis({ autoRaf: true, anchors: true, lerp: 0.11 });
    return () => {
      lenis?.destroy();
      lenis = null;
    };
  }, [reduce]);
}

/** Scrolls to a page offset, smoothly when Lenis runs. */
export function scrollToY(y: number): void {
  if (lenis) lenis.scrollTo(y, { duration: 1.1 });
  else window.scrollTo({ top: y });
}
