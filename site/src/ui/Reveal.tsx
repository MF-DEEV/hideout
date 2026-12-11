// Enter animations. Things arrive with a little cartoon overshoot when they
// scroll into view; under reduced motion they are simply there.
import { motion, useReducedMotion } from "motion/react";
import { Fragment, type ReactNode } from "react";

const POP = { type: "spring", stiffness: 140, damping: 15 } as const;

export function Reveal({
  children,
  className,
  delay = 0,
  y = 32,
}: {
  children: ReactNode;
  className?: string;
  delay?: number;
  y?: number;
}) {
  const reduce = useReducedMotion() ?? false;
  return (
    <motion.div
      className={className}
      initial={reduce ? false : { opacity: 0, y, scale: 0.97 }}
      whileInView={{ opacity: 1, y: 0, scale: 1 }}
      viewport={{ once: true, amount: 0.25 }}
      transition={{ ...POP, delay }}
    >
      {children}
    </motion.div>
  );
}

/**
 * A headline whose words hop up one after another. `outline` words follow
 * the plain ones in the logo's outlined style. The headline itself watches
 * for the viewport (its words start clipped, so they can't).
 */
export function PopHeading({
  plain,
  outline,
  as = "h2",
  className,
  id,
}: {
  plain: string;
  outline?: string;
  as?: "h1" | "h2" | "h3";
  className?: string;
  id?: string;
}) {
  const reduce = useReducedMotion() ?? false;
  const Tag = as === "h1" ? motion.h1 : as === "h3" ? motion.h3 : motion.h2;
  const words = [
    ...plain.split(" ").map((w) => ({ w, o: false })),
    ...(outline ? outline.split(" ").map((w) => ({ w, o: true })) : []),
  ];
  return (
    <Tag
      id={id}
      className={className}
      initial={reduce ? false : "hidden"}
      whileInView="shown"
      viewport={{ once: true, amount: 0.5 }}
      variants={{ hidden: {}, shown: { transition: { staggerChildren: 0.06 } } }}
    >
      {words.map(({ w, o }, i) => (
        <Fragment key={`${w}-${String(i)}`}>
          <span className="inline-block overflow-hidden pb-[0.08em] align-bottom">
            <motion.span
              className={`inline-block ${o ? "outline-text" : ""}`}
              variants={{
                hidden: { y: "105%", rotate: -6 },
                shown: { y: "0%", rotate: 0, transition: { ...POP, stiffness: 170 } },
              }}
            >
              {w}
            </motion.span>
          </span>
          {i < words.length - 1 ? " " : null}
        </Fragment>
      ))}
    </Tag>
  );
}
