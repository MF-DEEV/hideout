// A cartoon TV that plays one of the README's recordings. The set is drawn in
// SVG; the screen is a real <video> placed over it. A Play/Pause button sits
// on the big knob (or the screen's corner when there is no side panel).
import { Pause, Play } from "@phosphor-icons/react";
import { motion, useReducedMotion } from "motion/react";
import { useMemo, useRef } from "react";

import { percentBox, tvGeometry } from "./geometry.ts";
import { Static } from "./Static.tsx";
import { useClip } from "./useClip.ts";

export interface TvProps {
  src: string;
  poster: string;
  /** What the recording shows, for screen readers. */
  label: string;
  /** Short name for the Play/Pause button ("the two-screen film"). */
  name: string;
  aspect?: number;
  panel?: boolean;
  fit?: "cover" | "contain";
  /** object-position for the recording. */
  focus?: string;
  /** Channel shown on the panel and set on the knob. */
  channel?: number;
  /** Bump to show a burst of snow (a channel change). */
  burst?: number;
  autoplay?: boolean;
  className?: string;
}

export function Tv({
  src,
  poster,
  label,
  name,
  aspect = 16 / 10,
  panel = true,
  fit = "cover",
  focus = "center",
  channel,
  burst = 0,
  autoplay = true,
  className,
}: TvProps) {
  const g = useMemo(() => tvGeometry(aspect, panel), [aspect, panel]);
  const video = useRef<HTMLVideoElement>(null);
  const clip = useClip(video, { autoplay, src });
  const reduce = useReducedMotion() ?? false;
  const { view, screen } = g;
  const box = percentBox(screen, view);
  const radius = 30;
  const knob = g.knobs[0];
  // The Play/Pause button: on the big knob, or in the screen's corner. At
  // least 44 px whatever the TV's size, centered on its spot.
  const spot = knob
    ? { x: knob.x, y: knob.y, d: knob.r * 2 }
    : { x: screen.x + screen.w - 52, y: screen.y + screen.h - 52, d: 64 };
  const buttonBox = {
    left: `${String(((spot.x - view.x) / view.w) * 100)}%`,
    top: `${String(((spot.y - view.y) / view.h) * 100)}%`,
    width: `max(44px, ${String((spot.d / view.w) * 100)}%)`,
    aspectRatio: "1",
    translate: "-50% -50%",
  };
  const vb = `${String(view.x)} ${String(view.y)} ${String(view.w)} ${String(view.h)}`;
  const action = clip.playing ? "Pause" : "Play";

  return (
    <figure
      className={`tv relative m-0 select-none ${className ?? ""}`}
      style={{ aspectRatio: `${String(view.w)} / ${String(view.h)}` }}
    >
      <svg
        viewBox={vb}
        className="absolute inset-0 h-full w-full overflow-visible"
        aria-hidden="true"
      >
        <g className="boil tv-lines">
          <motion.g
            style={{
              originX: `${String(g.antennas.base.x)}px`,
              originY: `${String(g.antennas.base.y)}px`,
              transformBox: "view-box",
            }}
            animate={reduce ? undefined : { rotate: [-2.5, 2.5, -2.5] }}
            transition={{ duration: 3.2, repeat: Infinity, ease: "easeInOut" }}
          >
            {g.antennas.tips.map((t) => (
              <g key={t.x}>
                <line x1={g.antennas.base.x} y1={g.antennas.base.y - 18} x2={t.x} y2={t.y} />
                <circle cx={t.x} cy={t.y} r="11" className="tv-fill" />
              </g>
            ))}
          </motion.g>
          <path
            d={`M${String(g.antennas.base.x - 54)},${String(g.antennas.base.y)} A54,34 0 0 1 ${String(g.antennas.base.x + 54)},${String(g.antennas.base.y)}`}
            className="tv-fill"
          />
          {g.legs.map((d) => (
            <path key={d} d={d} />
          ))}
          <path d={g.body} className="tv-fill" />
          <rect x={g.bezel.x} y={g.bezel.y} width={g.bezel.w} height={g.bezel.h} rx={radius + 12} />
          {g.knobs.map((k, i) => (
            <g key={k.y}>
              <circle cx={k.x} cy={k.y} r={k.r} className="tv-fill" />
              <circle cx={k.x} cy={k.y} r={k.r * 0.62} />
              {i === 1 && (
                <motion.line
                  x1={k.x}
                  y1={k.y}
                  x2={k.x}
                  y2={k.y - k.r * 0.62}
                  style={{
                    originX: `${String(k.x)}px`,
                    originY: `${String(k.y)}px`,
                    transformBox: "view-box",
                  }}
                  animate={{ rotate: ((channel ?? 1) - 1) * 72 }}
                  transition={{ type: "spring", stiffness: 160, damping: 12 }}
                />
              )}
            </g>
          ))}
          {g.grille.map((l) => (
            <line key={l.y} x1={l.x1} y1={l.y} x2={l.x2} y2={l.y} />
          ))}
        </g>
        {g.label && channel !== undefined && (
          <text x={g.label.x} y={g.label.y} textAnchor="middle" className="tv-label">
            CH {channel}
          </text>
        )}
      </svg>

      <div
        className="tv-screen absolute overflow-hidden bg-black"
        style={{
          ...box,
          borderRadius: `${String((radius / screen.w) * 100)}% / ${String((radius / screen.h) * 100)}%`,
        }}
      >
        <video
          ref={video}
          src={clip.loaded ? src : undefined}
          poster={poster}
          muted
          loop
          playsInline
          preload="none"
          aria-label={label}
          className="h-full w-full"
          style={{ objectFit: fit, objectPosition: focus }}
        />
        <div className="tv-scan pointer-events-none absolute inset-0" aria-hidden="true" />
        <Static burst={burst} />
      </div>
      <svg
        viewBox={vb}
        className="pointer-events-none absolute inset-0 h-full w-full"
        aria-hidden="true"
      >
        <rect
          x={screen.x}
          y={screen.y}
          width={screen.w}
          height={screen.h}
          rx={radius}
          className="tv-edge"
        />
      </svg>

      {!clip.failed && (
        <button
          type="button"
          onClick={clip.toggle}
          aria-label={`${action} ${name}`}
          className="tv-button absolute grid place-items-center rounded-full"
          style={buttonBox}
        >
          {clip.playing ? (
            <Pause weight="fill" aria-hidden="true" />
          ) : (
            <Play weight="fill" aria-hidden="true" />
          )}
        </button>
      )}
    </figure>
  );
}
