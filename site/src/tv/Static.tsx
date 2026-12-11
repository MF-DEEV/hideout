// TV snow for a channel change: a few hundred ms of noise drawn on a small
// canvas and scaled up, with a rolling bright bar. Nothing under reduced motion.
import { useReducedMotion } from "motion/react";
import { useEffect, useRef } from "react";

const W = 160;
const H = 100;

export function Static({ burst, duration = 320 }: { burst: number; duration?: number }) {
  const ref = useRef<HTMLCanvasElement>(null);
  const reduce = useReducedMotion();

  useEffect(() => {
    const canvas = ref.current;
    const ctx = canvas?.getContext("2d");
    if (!canvas || !ctx || burst === 0 || reduce) return;
    const image = ctx.createImageData(W, H);
    const start = performance.now();
    let raf = 0;
    const draw = (now: number) => {
      const t = (now - start) / duration;
      if (t >= 1) {
        canvas.style.opacity = "0";
        return;
      }
      const bar = ((t * 1.6) % 1) * H;
      const data = image.data;
      for (let y = 0; y < H; y++) {
        const lift = Math.abs(y - bar) < 9 ? 70 : 0;
        for (let x = 0; x < W; x++) {
          const v = Math.min(255, Math.random() * 235 + lift);
          const i = (y * W + x) * 4;
          data[i] = v;
          data[i + 1] = v;
          data[i + 2] = v;
          data[i + 3] = 255;
        }
      }
      ctx.putImageData(image, 0, 0);
      canvas.style.opacity = String(t < 0.75 ? 1 : 1 - (t - 0.75) / 0.25);
      raf = requestAnimationFrame(draw);
    };
    raf = requestAnimationFrame(draw);
    return () => {
      cancelAnimationFrame(raf);
      canvas.style.opacity = "0";
    };
  }, [burst, duration, reduce]);

  return (
    <canvas
      ref={ref}
      width={W}
      height={H}
      aria-hidden="true"
      className="pointer-events-none absolute inset-0 h-full w-full opacity-0 [image-rendering:pixelated]"
    />
  );
}
