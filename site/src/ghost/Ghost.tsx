// The Hideout ghost in its poses. Every pose is built from the logo's own
// paths (parts.tsx) plus limbs and props drawn with the same line.
import { motion, useInView, useReducedMotion } from "motion/react";
import { useId, useRef, type CSSProperties } from "react";

import { useLook } from "./look.ts";
import { Bar, Eyes, FACE, flap, Hat, LogoGhost, Shape, Union } from "./parts.tsx";

export const POSES = [
  "lean",
  "peek",
  "detective",
  "curtain",
  "alarm",
  "sleep",
  "shh",
  "notch",
  "wave",
] as const;
export type Pose = (typeof POSES)[number];

/** Each pose's frame, in logo units. */
const VIEW: Record<Pose, string> = {
  lean: "-262 -162 256 206",
  peek: "-270 -166 300 132",
  detective: "-262 -162 322 206",
  curtain: "-262 -168 456 212",
  alarm: "-262 -205 262 249",
  sleep: "-262 -200 300 244",
  shh: "-262 -162 256 206",
  notch: "-330 -122 460 172",
  wave: "-272 -162 266 206",
};

/** A stable pseudo-random number in [0, 1) from a string, so renders stay pure. */
function seeded(text: string, salt: number): number {
  let h = 2166136261 ^ salt;
  for (let i = 0; i < text.length; i++) h = Math.imul(h ^ text.charCodeAt(i), 16777619);
  return ((h >>> 0) % 10000) / 10000;
}

export interface GhostProps {
  pose?: Pose;
  className?: string;
  /** Eyes follow the pointer. */
  look?: boolean;
  /** Pose-specific motion runs (off under reduced motion anyway). */
  animate?: boolean;
  /** Accessible name; without one the drawing is decorative. */
  label?: string;
  style?: CSSProperties;
  /** Peek only: draw the ledge line (off when something else is the ledge). */
  ledge?: boolean;
}

export function Ghost({
  pose = "lean",
  className,
  look = true,
  animate = true,
  label,
  style,
  ledge = true,
}: GhostProps) {
  const id = useId();
  const ref = useRef<SVGSVGElement>(null);
  const reduce = useReducedMotion() ?? false;
  const seen = useInView(ref, { once: true, amount: 0.4 });
  // Poses only move while on screen: off-screen loops cost frames for nothing, most of all on phones.
  const onScreen = useInView(ref, { amount: 0 });
  const moving = animate && !reduce && onScreen;
  const face = pose === "notch" ? NOTCH_FACE : FACE;
  const eyes = useLook(ref, face, look && !reduce ? 3.2 : 0);
  const blink: CSSProperties = {
    ["--blink" as string]: `${(3.6 + seeded(id, 1) * 3.2).toFixed(2)}s`,
    ["--blink-delay" as string]: `${(-seeded(id, 2) * 5).toFixed(2)}s`,
  };
  return (
    <svg
      ref={ref}
      viewBox={VIEW[pose]}
      className={`ghost ghost-${pose} ${className ?? ""}`}
      style={{ ...blink, ...style }}
      role={label ? "img" : undefined}
      aria-label={label}
      aria-hidden={label ? undefined : true}
      overflow="visible"
    >
      <g className="boil">
        <PoseBody
          pose={pose}
          moving={moving}
          ledge={ledge}
          seen={seen || reduce || !animate}
          eyes={<Eyes lookX={eyes.x} lookY={eyes.y} />}
        />
      </g>
    </svg>
  );
}

type PoseBodyProps = {
  pose: Pose;
  moving: boolean;
  ledge: boolean;
  /** The drawing has scrolled into view (always true without motion). */
  seen: boolean;
  eyes: React.ReactNode;
};

function PoseBody({ pose, moving, ledge, seen, eyes }: PoseBodyProps) {
  switch (pose) {
    case "lean":
      return <Lean moving={moving} eyes={eyes} />;
    case "peek":
      return <Peek seen={seen} ledge={ledge} eyes={eyes} />;
    case "detective":
      return <Detective moving={moving} eyes={eyes} />;
    case "curtain":
      return <Curtain moving={moving} eyes={eyes} />;
    case "alarm":
      return <Alarm moving={moving} />;
    case "sleep":
      return <Sleep moving={moving} />;
    case "shh":
      return <Shh eyes={eyes} />;
    case "notch":
      return <Notch moving={moving} eyes={eyes} />;
    case "wave":
      return <Wave moving={moving} eyes={eyes} />;
  }
}

const float = (moving: boolean, amount = 4, duration = 3.2) =>
  moving
    ? {
        animate: { y: [0, -amount, 0] },
        transition: { duration, repeat: Infinity, ease: "easeInOut" as const },
      }
    : {};

/** Logo pose: floats, and the hat tips when hovered. */
function Lean({ moving, eyes }: { moving: boolean; eyes: React.ReactNode }) {
  return (
    <motion.g {...float(moving)}>
      <LogoGhost eyes={eyes} hat={<Hat className="g-hat-tip" />} />
    </motion.g>
  );
}

/** Peeks over a ledge, fingers on the edge. */
function Peek({ seen, ledge, eyes }: { seen: boolean; ledge: boolean; eyes: React.ReactNode }) {
  const clip = useId();
  const edge = -34;
  return (
    <g>
      <defs>
        <clipPath id={clip}>
          <rect x="-300" y="-240" width="400" height={240 + edge} />
        </clipPath>
      </defs>
      <g clipPath={`url(#${clip})`}>
        <motion.g
          initial={false}
          animate={{ y: seen ? 0 : 80 }}
          transition={{ type: "spring", stiffness: 140, damping: 12, delay: 0.35 }}
        >
          <g transform="rotate(-9 -110 -80)">
            <LogoGhost eyes={eyes} />
          </g>
        </motion.g>
      </g>
      {ledge && <line x1="-268" y1={edge} x2="28" y2={edge} className="g-line" />}
      {[-158, -64].map((x) => (
        <g key={x}>
          <path
            d={`M${x - 13},${edge} C${x - 13},${edge - 13} ${x + 13},${edge - 13} ${x + 13},${edge}`}
            className="g-shape"
          />
          <line x1={x - 4} y1={edge - 9} x2={x - 4} y2={edge - 1} className="g-line g-thin" />
          <line x1={x + 4} y1={edge - 9} x2={x + 4} y2={edge - 1} className="g-line g-thin" />
        </g>
      ))}
    </g>
  );
}

/** Holds a magnifying glass out in front and sweeps it. */
function Detective({ moving, eyes }: { moving: boolean; eyes: React.ReactNode }) {
  const lens = { x: 40, y: -60, r: 22 };
  const sweep = {
    style: { originX: "-66px", originY: "-40px", transformBox: "view-box" as const },
    animate: moving ? { rotate: [-5, 6, -5] } : undefined,
    transition: { duration: 2.6, repeat: Infinity, ease: "easeInOut" as const },
  };
  return (
    <motion.g {...float(moving, 3, 3.6)}>
      <LogoGhost
        eyes={eyes}
        behind={
          <motion.g {...sweep}>
            <Bar d="M-10,-44 L20,-54" width={8} />
            <circle cx={lens.x} cy={lens.y} r={lens.r} className="g-shape g-thick" />
            <circle cx={lens.x} cy={lens.y} r={lens.r - 7} className="g-line" />
            <path
              d={`M${lens.x - 9},${lens.y - 4} A10,10 0 0 1 ${lens.x - 2},${lens.y - 11}`}
              className="g-line g-thin"
            />
          </motion.g>
        }
        limbs={
          <motion.g {...sweep}>
            <Shape d={flap([-94, -24], [-8, -44], 30, 17, -4)} />
          </motion.g>
        }
      />
    </motion.g>
  );
}

/** Pulls a blind down over an app window. */
function Curtain({ moving, eyes }: { moving: boolean; eyes: React.ReactNode }) {
  const win = { x: 14, y: -152, w: 168, h: 172 };
  const top = win.y + 24;
  const bottom = win.y + win.h - 8;
  const slats = [];
  for (let y = top + 16; y < bottom - 8; y += 16) slats.push(y);
  const loop = moving
    ? { duration: 4.2, repeat: Infinity, repeatDelay: 0.6, times: [0, 0.18, 0.62, 0.84, 1] }
    : undefined;
  const drop = moving ? [0.06, 0.06, 1, 1, 0.06] : 1;
  const pullY = moving ? [-66, -66, -18, -18, -66] : -18;
  const hem = `M${win.x + 6},${bottom} c12,7 22,7 32,0 c10,-6 20,-6 30,0 c10,6 22,6 32,0 c10,-7 20,-7 30,0 c10,6 22,6 32,0`;
  const arm = (y: number) => flap([-94, -24], [CORD_X, y], 30, 16, y < -40 ? -6 : 6);
  return (
    <g>
      <rect x={win.x} y={win.y} width={win.w} height={win.h} rx="14" className="g-shape" />
      <line x1={win.x} y1={top} x2={win.x + win.w} y2={top} className="g-line" />
      {[0, 1, 2].map((i) => (
        <circle
          key={i}
          cx={win.x + 18 + i * 15}
          cy={win.y + 12}
          r="4.5"
          className="g-line g-thin"
        />
      ))}
      {[0, 1, 2, 3].map((i) => (
        <line
          key={i}
          x1={win.x + 20}
          y1={top + 28 + i * 26}
          x2={win.x + (i % 2 ? 120 : 148)}
          y2={top + 28 + i * 26}
          className="g-line"
        />
      ))}
      <motion.g
        style={{ originY: `${top}px`, transformBox: "view-box" }}
        initial={false}
        animate={{ scaleY: drop }}
        transition={loop}
      >
        <rect
          x={win.x + 6}
          y={top}
          width={win.w - 12}
          height={bottom - top}
          className="g-fill-only"
        />
        {slats.map((y) => (
          <line
            key={y}
            x1={win.x + 6}
            y1={y}
            x2={win.x + win.w - 6}
            y2={y}
            className="g-line g-thin"
          />
        ))}
        <line x1={win.x + 6} y1={top} x2={win.x + 6} y2={bottom} className="g-line" />
        <line
          x1={win.x + win.w - 6}
          y1={top}
          x2={win.x + win.w - 6}
          y2={bottom}
          className="g-line"
        />
        <path d={hem} className="g-line" />
      </motion.g>
      <LogoGhost
        eyes={eyes}
        behind={
          <>
            <path
              d={`M${String(CORD_X)},${String(top)} H${String(win.x)}`}
              className="g-line g-thin"
            />
            <motion.line
              x1={CORD_X}
              y1={top}
              x2={CORD_X}
              initial={false}
              animate={{ y2: pullY }}
              transition={loop}
              className="g-line g-thin"
            />
          </>
        }
        limbs={<Shape d={Array.isArray(pullY) ? pullY.map(arm) : arm(pullY)} transition={loop} />}
      />
    </g>
  );
}

const CORD_X = -2;

/** Hat jumps off, eyes go wide, both arms up. */
function Alarm({ moving }: { moving: boolean }) {
  return (
    <motion.g
      animate={moving ? { x: [0, -2.5, 2.5, -2, 2, 0, 0] } : undefined}
      transition={{ duration: 1.6, repeat: Infinity, times: [0, 0.05, 0.1, 0.15, 0.2, 0.25, 1] }}
    >
      <LogoGhost
        limbs={
          <>
            <Shape d={flap([-192, -62], [-228, -118], 32, 19, -6)} />
            <Shape d={flap([-68, -44], [2, -96], 32, 16, 6)} />
          </>
        }
        eyes={<Eyes mode="wide" blink={false} />}
        hat={
          <motion.g
            animate={moving ? { y: [-34, -46, -34, -34] } : { y: -34 }}
            transition={{ duration: 1.6, repeat: Infinity, times: [0, 0.12, 0.3, 1] }}
          >
            <Hat style={{ transform: "rotate(-9deg)", transformOrigin: "-100px -110px" }} />
          </motion.g>
        }
      />
      {[
        "M-16,-160 l14,-14",
        "M-4,-128 l20,-5",
        "M-28,-186 l4,-18",
        "M-206,-176 l-12,-12",
        "M-226,-150 l-18,-4",
      ].map((d) => (
        <path key={d} d={d} className="g-line" />
      ))}
    </motion.g>
  );
}

/** Hat slid over one eye, eyes shut, Z's drifting up past a moon. */
function Sleep({ moving }: { moving: boolean }) {
  const z = (x: number, y: number, s: number) => `M${x},${y} h${s} l${-s},${s * 1.1} h${s}`;
  return (
    <g>
      <path d="M-228,-186 a26,26 0 1,0 30,36 a20,20 0 1,1 -30,-36 z" className="g-shape" />
      <motion.g
        style={{ originX: "-150px", originY: "20px", transformBox: "view-box" }}
        animate={moving ? { scaleY: [1, 1.03, 1] } : undefined}
        transition={{ duration: 3.4, repeat: Infinity, ease: "easeInOut" }}
      >
        <LogoGhost
          eyes={<Eyes mode="closed" />}
          hat={
            <Hat
              style={{
                transform: "translate(-1px, 4px) rotate(3deg)",
                transformOrigin: "-100px -100px",
              }}
            />
          }
        />
      </motion.g>
      {[
        { x: -24, y: -104, s: 12, d: 0 },
        { x: -4, y: -136, s: 16, d: 1 },
        { x: 18, y: -176, s: 20, d: 2 },
      ].map((p) => (
        <motion.path
          key={p.d}
          d={z(p.x, p.y, p.s)}
          className="g-line"
          animate={moving ? { opacity: [0, 1, 1, 0], y: [8, 0, -6, -12] } : undefined}
          transition={{ duration: 3.6, repeat: Infinity, delay: p.d * 0.9, ease: "easeOut" }}
        />
      ))}
    </g>
  );
}

/** A hand comes up from the side, one finger up in front of the face. */
function Shh({ eyes }: { eyes: React.ReactNode }) {
  const x = FACE.x - 1;
  return (
    <LogoGhost
      eyes={eyes}
      front={
        <Union>
          <Shape d={flap([-66, -26], [x - 2, -42], 24, 17, -5)} />
          <Shape d={flap([x, -40], [x, -59], 9, 8)} />
        </Union>
      }
    />
  );
}

const NOTCH_TOP = -110;
/** The notch, closed (a sliver with the status dot) and open (Hideout's controls). */
const NOTCH_SHUT = { left: -150, right: -20, depth: 34 };
const NOTCH_OPEN = { left: -222, right: 52, depth: 124 };
/** The ghost inside the open notch, at half size. */
const NOTCH_GHOST = { x: -16, y: -34, s: 0.5 };
const NOTCH_FACE = {
  x: NOTCH_GHOST.x + FACE.x * NOTCH_GHOST.s,
  y: NOTCH_GHOST.y + FACE.y * NOTCH_GHOST.s,
};

function notchPath(n: { left: number; right: number; depth: number }, closed: boolean): string {
  const t = NOTCH_TOP;
  const r = 16;
  const b = t + n.depth;
  return (
    `M${n.left - r},${t} Q${n.left},${t} ${n.left},${t + r} V${b - r} Q${n.left},${b} ${n.left + r},${b}` +
    ` H${n.right - r} Q${n.right},${b} ${n.right},${b - r} V${t + r} Q${n.right},${t} ${n.right + r},${t}` +
    (closed ? " Z" : "")
  );
}

/** Lives in the MacBook notch: hover, and the notch opens on Hideout. */
function Notch({ moving, eyes }: { moving: boolean; eyes: React.ReactNode }) {
  const shut = notchPath(NOTCH_SHUT, false);
  const open = notchPath(NOTCH_OPEN, false);
  const loop = moving
    ? {
        duration: 5.2,
        repeat: Infinity,
        times: [0, 0.3, 0.42, 0.82, 0.94, 1],
        ease: "easeInOut" as const,
      }
    : undefined;
  const d = moving ? [shut, shut, open, open, shut, shut] : open;
  const show = moving ? [0, 0, 1, 1, 0, 0] : 1;
  const dotX = moving ? [-38, -38, 30, 30, -38, -38] : 30;
  const dotY = moving
    ? [
        NOTCH_TOP + 17,
        NOTCH_TOP + 17,
        NOTCH_TOP + 24,
        NOTCH_TOP + 24,
        NOTCH_TOP + 17,
        NOTCH_TOP + 17,
      ]
    : NOTCH_TOP + 24;
  return (
    <g>
      <path
        d={`M-320,40 V${String(NOTCH_TOP + 24)} Q-320,${String(NOTCH_TOP)} -296,${String(NOTCH_TOP)} H96 Q120,${String(NOTCH_TOP)} 120,${String(NOTCH_TOP + 24)} V40`}
        className="g-line"
      />
      <motion.path initial={false} animate={{ d }} transition={loop} className="g-shape" />
      <motion.g
        initial={false}
        animate={{ opacity: show, scale: show }}
        transition={loop}
        style={{ originX: "-85px", originY: `${String(NOTCH_TOP)}px`, transformBox: "view-box" }}
      >
        <g
          className="g-small"
          transform={`translate(${String(NOTCH_GHOST.x)} ${String(NOTCH_GHOST.y)}) scale(${String(NOTCH_GHOST.s)})`}
        >
          <LogoGhost eyes={eyes} />
        </g>
      </motion.g>
      <motion.circle
        r="6"
        className="g-dot"
        initial={false}
        animate={{ cx: dotX, cy: dotY }}
        transition={loop}
      />
    </g>
  );
}

/** Waves one arm. */
function Wave({ moving, eyes }: { moving: boolean; eyes: React.ReactNode }) {
  const swing = {
    style: { originX: "-194px", originY: "-62px", transformBox: "view-box" as const },
    animate: moving ? { rotate: [0, 16, -8, 16, -8, 0, 0] } : undefined,
    transition: {
      duration: 2.4,
      repeat: Infinity,
      times: [0, 0.12, 0.24, 0.36, 0.48, 0.6, 1],
    },
  };
  return (
    <motion.g {...float(moving, 3, 3)}>
      <LogoGhost
        eyes={eyes}
        limbs={
          <motion.g {...swing}>
            <Shape d={flap([-190, -60], [-236, -120], 32, 20, -8)} />
          </motion.g>
        }
        front={
          <motion.g {...swing}>
            <path d="M-252,-118 a18,18 0 0 1 2,-22" className="g-line g-thin" />
            <path d="M-262,-110 a28,28 0 0 1 4,-38" className="g-line g-thin" />
          </motion.g>
        }
      />
    </motion.g>
  );
}
