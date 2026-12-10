import { Video } from "@remotion/media";
import React from "react";
import {
  AbsoluteFill,
  Easing,
  interpolate,
  Sequence,
  spring,
  staticFile,
  useCurrentFrame,
  useVideoConfig,
} from "remotion";
import { logo } from "./logo";

// Two takes of the same script (scripts/demos/record.sh, scene pov):
// you.mp4  - the presenter's screen, Hideout's own windows included.
// them.mp4 - what Chrome shared, the frames the meeting sends to everyone else.
// them.mp4 starts at second 11.0 of you.mp4 (matched on the pointer reaching the notch).
export const FPS = 30;
const SCREEN = { w: 1512, h: 982 }; // the recorded screen, in points
const ASPECT = SCREEN.w / SCREEN.h;

const font =
  '-apple-system, "SF Pro Display", "SF Pro Text", system-ui, "Helvetica Neue", sans-serif';
const ink = "#f4f4f5";
const dim = "#a1a1aa";
const bg = "#0a0a0b";

type Cam = { x: number; y: number; s: number };
const FULL: Cam = { x: SCREEN.w / 2, y: SCREEN.h / 2, s: 1 };
type Keys = [number, Cam][]; // [second within the clip, camera]

const ease = Easing.bezier(0.45, 0, 0.2, 1);

function camAt(keys: Keys, t: number): Cam {
  if (t <= keys[0][0]) return keys[0][1];
  for (let i = 1; i < keys.length; i++) {
    const [t1, c1] = keys[i];
    const [t0, c0] = keys[i - 1];
    if (t <= t1) {
      const p = ease((t - t0) / (t1 - t0));
      return {
        x: c0.x + (c1.x - c0.x) * p,
        y: c0.y + (c1.y - c0.y) * p,
        s: c0.s + (c1.s - c0.s) * p,
      };
    }
  }
  return keys[keys.length - 1][1];
}

const sec = (s: number) => Math.round(s * FPS);

// One continuous piece of a take, seen through a camera that pans and zooms in screen points.
const Footage: React.FC<{
  src: string;
  from: number; // second in the take
  width: number;
  cam: Keys;
  radius?: number;
}> = ({ src, from, width, cam, radius = 0 }) => {
  const frame = useCurrentFrame();
  const height = width / ASPECT;
  const c = camAt(cam, frame / FPS);
  const k = (width / SCREEN.w) * c.s;
  const tx = Math.min(0, Math.max(width - width * c.s, width / 2 - c.x * k));
  const ty = Math.min(0, Math.max(height - height * c.s, height / 2 - c.y * k));
  return (
    <div
      style={{
        width,
        height,
        overflow: "hidden",
        position: "relative",
        borderRadius: radius,
        background: "#000",
      }}
    >
      <div
        style={{
          position: "absolute",
          width,
          height,
          transformOrigin: "0 0",
          transform: `translate(${tx}px, ${ty}px) scale(${c.s})`,
        }}
      >
        <Video
          src={staticFile(src)}
          trimBefore={sec(from)}
          muted
          style={{ width, height }}
          objectFit="fill"
        />
      </div>
    </div>
  );
};

// Fades in, then cuts. A fade out leaves faint ghosts of the old text in the GIF, where
// colours close to the background count as unchanged.
const fadeInOut = (frame: number, _dur: number, edge = 8) =>
  interpolate(frame, [0, Math.min(edge, 6)], [0, 1], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
  });

const Caption: React.FC<{ text: string; dur: number }> = ({ text, dur }) => {
  const frame = useCurrentFrame();
  const o = fadeInOut(frame, dur, 7);
  const y = interpolate(frame, [0, 9], [14, 0], {
    extrapolateRight: "clamp",
    easing: Easing.out(Easing.cubic),
  });
  return (
    <AbsoluteFill style={{ justifyContent: "flex-end", alignItems: "center" }}>
      <div
        style={{
          marginBottom: 46,
          opacity: o,
          transform: `translateY(${y}px)`,
          fontFamily: font,
          fontSize: 42,
          fontWeight: 600,
          letterSpacing: -0.4,
          color: ink,
          textAlign: "center",
          maxWidth: 1600,
        }}
      >
        {text}
      </div>
    </AbsoluteFill>
  );
};

// A caption per stretch of the scene: [start second, end second, text].
const Captions: React.FC<{ lines: [number, number, string][] }> = ({
  lines,
}) => (
  <>
    {lines.map(([a, b, text]) => (
      <Sequence
        key={text}
        from={sec(a)}
        durationInFrames={sec(b - a)}
        layout="none"
      >
        <Caption text={text} dur={sec(b - a)} />
      </Sequence>
    ))}
  </>
);

const Keycaps: React.FC<{ keys: string[]; dur: number }> = ({ keys, dur }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const pop = spring({ frame, fps, config: { damping: 14, stiffness: 180 } });
  const o = fadeInOut(frame, dur, 6);
  return (
    <AbsoluteFill
      style={{
        justifyContent: "flex-end",
        alignItems: "center",
        paddingBottom: 90,
      }}
    >
      <div
        style={{
          display: "flex",
          gap: 14,
          opacity: o,
          transform: `scale(${0.85 + 0.15 * pop})`,
          padding: 18,
          borderRadius: 28,
          background: "rgba(10,10,11,0.72)",
          backdropFilter: "blur(18px)",
          boxShadow: "0 30px 80px rgba(0,0,0,0.55)",
        }}
      >
        {keys.map((k, i) => {
          const press = spring({
            frame: frame - 3 - i * 3,
            fps,
            config: { damping: 12, stiffness: 260 },
          });
          return (
            <div
              key={k}
              style={{
                width: 104,
                height: 104,
                borderRadius: 20,
                display: "grid",
                placeItems: "center",
                fontFamily: font,
                fontSize: 52,
                fontWeight: 500,
                color: ink,
                background: "linear-gradient(#3a3a3f, #2a2a2e)",
                border: "1px solid rgba(255,255,255,0.14)",
                boxShadow: `0 ${6 - 4 * press}px 0 #141416`,
                transform: `translateY(${4 * press}px)`,
              }}
            >
              {k}
            </div>
          );
        })}
      </div>
    </AbsoluteFill>
  );
};

const Label: React.FC<{ title: string; note?: string; x?: number }> = ({
  title,
  note,
  x = 0,
}) => (
  <div
    style={{
      position: "absolute",
      top: 34,
      left: 0,
      right: 0,
      display: "flex",
      justifyContent: "center",
      gap: 16,
      alignItems: "baseline",
      fontFamily: font,
      transform: `translateX(${x}px)`,
    }}
  >
    <span
      style={{
        fontSize: 26,
        fontWeight: 700,
        letterSpacing: 3,
        color: ink,
        textTransform: "uppercase",
      }}
    >
      {title}
    </span>
    {note ? <span style={{ fontSize: 24, color: dim }}>{note}</span> : null}
  </div>
);

const frameStyle: React.CSSProperties = {
  borderRadius: 18,
  overflow: "hidden",
  border: "1px solid rgba(255,255,255,0.10)",
  boxShadow: "0 40px 120px rgba(0,0,0,0.6)",
};

// The presenter's screen, cut from pieces of the "you" take.
type Piece = { from: number; to: number; cam: Keys };

const ScreenScene: React.FC<{
  title: string;
  note?: string;
  pieces: Piece[];
  lines: [number, number, string][];
  keycaps?: [number, string[]][];
  dur: number;
}> = ({ title, note, pieces, lines, keycaps = [], dur }) => {
  const frame = useCurrentFrame();
  const width = 1290;
  const o = fadeInOut(frame, dur, 9);
  let at = 0;
  return (
    <AbsoluteFill style={{ opacity: o }}>
      <Label title={title} note={note} />
      <div
        style={{
          position: "absolute",
          top: 92,
          left: (1920 - width) / 2,
          ...frameStyle,
        }}
      >
        <div style={{ position: "relative", width, height: width / ASPECT }}>
          {pieces.map((p) => {
            const start = at;
            at += p.to - p.from;
            return (
              <Sequence
                key={p.from}
                from={sec(start)}
                durationInFrames={sec(p.to - p.from)}
                layout="none"
              >
                <div style={{ position: "absolute", inset: 0 }}>
                  <Footage
                    src="you.mp4"
                    from={p.from}
                    width={width}
                    cam={p.cam}
                  />
                </div>
              </Sequence>
            );
          })}
          {keycaps.map(([t, keys]) => (
            <Sequence
              key={t}
              from={sec(t)}
              durationInFrames={sec(1.7)}
              layout="none"
            >
              <Keycaps keys={keys} dur={sec(1.7)} />
            </Sequence>
          ))}
        </div>
      </div>
      <Captions lines={lines} />
    </AbsoluteFill>
  );
};

// Alex's side of the call: the meeting's window with your share in it.
const ViewerScene: React.FC<{ dur: number }> = ({ dur }) => {
  const frame = useCurrentFrame();
  const o = fadeInOut(frame, dur, 9);
  const enter = interpolate(frame, [0, 16], [1.04, 1], {
    extrapolateRight: "clamp",
    easing: Easing.out(Easing.cubic),
  });
  const stage = 1210;
  const people = [
    ["AK", "Alex (you)", "#365e4d"],
    ["SM", "Sam", "#5b4a2e"],
    ["JR", "Jordan", "#3c4a6b"],
  ];
  return (
    <AbsoluteFill style={{ opacity: o }}>
      <Label
        title="What Alex sees"
        note="the share itself, as Chrome sent it"
      />
      <div
        style={{
          position: "absolute",
          top: 92,
          left: (1920 - 1520) / 2,
          width: 1520,
          height: stage / ASPECT + 76,
          background: "#17191f",
          transform: `scale(${enter})`,
          ...frameStyle,
        }}
      >
        <div
          style={{
            height: 56,
            display: "flex",
            alignItems: "center",
            gap: 14,
            padding: "0 22px",
            fontFamily: font,
            fontSize: 21,
            color: "#a9acb8",
          }}
        >
          <span style={{ display: "flex", gap: 8 }}>
            {["#ff5f57", "#febc2e", "#28c840"].map((c) => (
              <span
                key={c}
                style={{
                  width: 13,
                  height: 13,
                  borderRadius: 7,
                  background: c,
                }}
              />
            ))}
          </span>
          <b style={{ color: "#e8e9ee", fontWeight: 600, marginLeft: 8 }}>
            Weekly sync
          </b>
          <span>· Robin is presenting</span>
        </div>
        <div style={{ display: "flex", gap: 16, padding: "0 18px" }}>
          <div style={{ borderRadius: 12, overflow: "hidden" }}>
            <Footage
              src="them.mp4"
              from={0.4}
              width={stage}
              cam={[
                [0, FULL],
                [4.4, FULL],
                [5.5, { x: 756, y: 150, s: 2.2 }],
              ]}
            />
          </div>
          <div
            style={{
              display: "flex",
              flexDirection: "column",
              gap: 12,
              flex: 1,
            }}
          >
            {people.map(([initials, name, color]) => (
              <div
                key={name}
                style={{
                  flex: 1,
                  borderRadius: 12,
                  background: "#262932",
                  position: "relative",
                  display: "grid",
                  placeItems: "center",
                  fontFamily: font,
                }}
              >
                <div
                  style={{
                    width: 64,
                    height: 64,
                    borderRadius: 32,
                    background: color,
                    display: "grid",
                    placeItems: "center",
                    color: "#e8e9ee",
                    fontSize: 24,
                    fontWeight: 600,
                  }}
                >
                  {initials}
                </div>
                <span
                  style={{
                    position: "absolute",
                    left: 12,
                    bottom: 9,
                    fontSize: 17,
                    color: "#c8cad3",
                  }}
                >
                  {name}
                </span>
              </div>
            ))}
          </div>
        </div>
      </div>
      <Captions
        lines={[
          [
            0.2,
            3.7,
            "Alex gets the meeting window. No statement, no note, no desktop icons.",
          ],
          [
            3.9,
            6.9,
            "Your pointer is on Hideout's controls. In the call, there's nothing there.",
          ],
        ]}
      />
    </AbsoluteFill>
  );
};

// Both screens at the same moment.
const SplitScene: React.FC<{ dur: number }> = ({ dur }) => {
  const frame = useCurrentFrame();
  const o = fadeInOut(frame, dur, 9);
  const width = 890;
  const cam: Keys = [[0, { x: 756, y: 190, s: 1.9 }]];
  const side = (src: string, from: number, title: string) => (
    <div
      style={{
        display: "flex",
        flexDirection: "column",
        gap: 18,
        alignItems: "center",
      }}
    >
      <span
        style={{
          fontFamily: font,
          fontSize: 26,
          fontWeight: 700,
          letterSpacing: 3,
          color: ink,
          textTransform: "uppercase",
        }}
      >
        {title}
      </span>
      <div style={frameStyle}>
        <Footage src={src} from={from} width={width} cam={cam} />
      </div>
    </div>
  );
  return (
    <AbsoluteFill style={{ opacity: o }}>
      <div
        style={{
          position: "absolute",
          top: 150,
          left: 0,
          right: 0,
          display: "flex",
          justifyContent: "center",
          gap: 44,
        }}
      >
        {side("you.mp4", 16.2, "You")}
        {side("them.mp4", 5.2, "Alex")}
      </div>
      <Captions lines={[[0.2, 3.9, "The same second on both screens."]]} />
    </AbsoluteFill>
  );
};

// Each outline of the word draws itself while the ghost glides in from the left.
const Logo: React.FC = () => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const draw = interpolate(frame, [4, 34], [1, 0], {
    easing: ease,
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
  });
  const glide = spring({ frame, fps, config: { damping: 16, stiffness: 90 } });
  const eyes = interpolate(frame, [26, 32], [0, 1], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
  });
  const [word, ...ghost] = logo.strokes;
  const width = 1100;
  const line = {
    fill: "none",
    stroke: ink,
    strokeWidth: logo.stroke * 1.4,
    strokeLinejoin: "round" as const,
    strokeLinecap: "round" as const,
  };
  return (
    <svg
      viewBox={logo.viewBox}
      width={width}
      height={(width * logo.height) / logo.width}
      style={{ overflow: "visible" }}
    >
      {word.split(/(?=M)/).map((d) => (
        <path
          key={d}
          d={d}
          pathLength={1}
          strokeDasharray={1}
          strokeDashoffset={draw}
          {...line}
        />
      ))}
      <g
        transform={`translate(${(1 - glide) * -140} 0)`}
        opacity={interpolate(frame, [0, 8], [0, 1], {
          extrapolateRight: "clamp",
        })}
      >
        {ghost.map((d) => (
          <path key={d} d={d} {...line} />
        ))}
        {logo.dots.map((d) => (
          <path key={d} d={d} fill={ink} opacity={eyes} />
        ))}
      </g>
    </svg>
  );
};

const EndCard: React.FC = () => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const o = interpolate(frame, [0, 10], [0, 1], { extrapolateRight: "clamp" });
  const rise = spring({ frame, fps, config: { damping: 18, stiffness: 120 } });
  return (
    <AbsoluteFill
      style={{
        justifyContent: "center",
        alignItems: "center",
        opacity: o,
        fontFamily: font,
        gap: 26,
        transform: `translateY(${(1 - rise) * 24}px)`,
      }}
    >
      <Logo />
      <div style={{ fontSize: 40, fontWeight: 600, color: ink }}>
        Share your screen, not the rest of your Mac.
      </div>
      <div style={{ fontSize: 30, color: dim }}>
        Free and open source, for macOS 26
      </div>
    </AbsoluteFill>
  );
};

// ---- the cut ----
const zoomPresent: Keys = [
  [0, FULL],
  [1.2, { x: 470, y: 420, s: 1.45 }],
];
const zoomNotch: Keys = [
  [0, { x: 756, y: 420, s: 1.2 }],
  [0.7, { x: 756, y: 125, s: 2.5 }],
];
const push: Keys = [
  [0, FULL],
  [3.2, { x: 756, y: 491, s: 1.04 }],
];

const intro: Piece[] = [
  { from: 0.4, to: 2.6, cam: [[0, FULL]] },
  { from: 2.6, to: 5.6, cam: push },
  { from: 5.6, to: 8.8, cam: push },
  { from: 9.2, to: 11.9, cam: zoomPresent },
  { from: 16.3, to: 20.5, cam: zoomNotch },
];
const outro: Piece[] = [
  { from: 24.2, to: 26.6, cam: [[0, FULL]] },
  { from: 28.4, to: 31.2, cam: [[0, FULL]] },
];
const length = (pieces: Piece[]) =>
  pieces.reduce((n, p) => n + p.to - p.from, 0);

export const scenes = {
  you: length(intro),
  them: 6.9,
  split: 4.0,
  done: length(outro),
  end: 3.2,
};
export const totalFrames = Object.values(scenes).reduce(
  (n, s) => n + sec(s),
  0,
);

export const Film: React.FC = () => {
  let at = 0;
  const place = (s: number) => {
    const from = at;
    at += sec(s);
    return { from, durationInFrames: sec(s) };
  };
  const you = place(scenes.you);
  const them = place(scenes.them);
  const split = place(scenes.split);
  const done = place(scenes.done);
  const end = place(scenes.end);
  return (
    <AbsoluteFill
      style={{
        background: `radial-gradient(1200px 700px at 50% 40%, #17171a 0%, ${bg} 70%)`,
      }}
    >
      <Sequence name="Your screen" {...you}>
        <ScreenScene
          title="Your screen"
          pieces={intro}
          dur={you.durationInFrames}
          keycaps={[
            [2.3, ["⌃", "⌥", "⌘", "G"]],
            [5.4, ["⌃", "⌥", "⌘", "P"]],
          ]}
          lines={[
            [
              0,
              2.2,
              "You're about to present. A bank statement and a private note are open.",
            ],
            [2.2, 5.2, "Start Hideout. Do Not Disturb goes on."],
            [
              5.2,
              8.4,
              "Hide Private Apps. The statement, the note and the desktop icons go away.",
            ],
            [8.4, 11.1, "Now you present, as in any call."],
            [
              11.1,
              15.3,
              "Hideout's controls sit in the notch, on your screen only.",
            ],
          ]}
        />
      </Sequence>
      <Sequence name="What Alex sees" {...them}>
        <ViewerScene dur={them.durationInFrames} />
      </Sequence>
      <Sequence name="Side by side" {...split}>
        <SplitScene dur={split.durationInFrames} />
      </Sequence>
      <Sequence name="Done" {...done}>
        <ScreenScene
          title="Your screen"
          pieces={outro}
          dur={done.durationInFrames}
          keycaps={[[2.85, ["⌃", "⌥", "⌘", "G"]]]}
          lines={[
            [0, 2.4, "You stop presenting."],
            [2.4, 5.2, "Press ⌃⌥⌘G again. Everything comes back."],
          ]}
        />
      </Sequence>
      <Sequence name="Hideout" {...end}>
        <EndCard />
      </Sequence>
    </AbsoluteFill>
  );
};
