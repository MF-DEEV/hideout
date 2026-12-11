// Eyes that follow the pointer. One window listener feeds every ghost; each
// ghost turns the pointer's position into a small offset for its eyes.
import { useMotionValue, useReducedMotion, useSpring, type MotionValue } from "motion/react";
import { useEffect, type RefObject } from "react";

type Listener = (x: number, y: number) => void;

const listeners = new Set<Listener>();
let last: { x: number; y: number } | null = null;
let frame = 0;

function onPointer(event: PointerEvent): void {
  last = { x: event.clientX, y: event.clientY };
  if (frame !== 0) return;
  frame = requestAnimationFrame(() => {
    frame = 0;
    if (!last) return;
    for (const listener of listeners) listener(last.x, last.y);
  });
}

function subscribe(listener: Listener): () => void {
  if (listeners.size === 0) addEventListener("pointermove", onPointer, { passive: true });
  listeners.add(listener);
  return () => {
    listeners.delete(listener);
    if (listeners.size === 0) removeEventListener("pointermove", onPointer);
  };
}

/** How far the eyes move toward a pointer `distance` px away, as a share of the maximum. */
export function reach(distance: number): number {
  return Math.min(1, distance / 260);
}

/**
 * Offsets (in the SVG's own units) that point the eyes of the ghost in `ref`
 * at the pointer. `face` is the point between the eyes, in the same units.
 */
export function useLook(
  ref: RefObject<SVGSVGElement | null>,
  face: { x: number; y: number },
  max = 3.2,
): { x: MotionValue<number>; y: MotionValue<number> } {
  const reduce = useReducedMotion();
  const x = useMotionValue(0);
  const y = useMotionValue(0);
  const sx = useSpring(x, { stiffness: 220, damping: 22 });
  const sy = useSpring(y, { stiffness: 220, damping: 22 });

  useEffect(() => {
    // Nothing to follow on a touch screen; skipping it keeps scrolling free of this work.
    if (reduce || matchMedia("(hover: none)").matches) return;
    return subscribe((px, py) => {
      const svg = ref.current;
      const ctm = svg?.getScreenCTM();
      if (!svg || !ctm) return;
      const box = svg.getBoundingClientRect();
      if (box.bottom < 0 || box.top > innerHeight) return;
      const cx = ctm.a * face.x + ctm.c * face.y + ctm.e;
      const cy = ctm.b * face.x + ctm.d * face.y + ctm.f;
      const dx = px - cx;
      const dy = py - cy;
      const distance = Math.hypot(dx, dy);
      if (distance < 1) return;
      const k = (max * reach(distance)) / distance;
      x.set(dx * k);
      y.set(dy * k * 0.8);
    });
  }, [ref, face.x, face.y, max, reduce, x, y]);

  return { x: sx, y: sy };
}
