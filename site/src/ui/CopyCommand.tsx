import { Check, Copy } from "@phosphor-icons/react";
import { AnimatePresence, motion } from "motion/react";
import { useEffect, useState } from "react";

/** A shell command with a Copy button that says when it worked. */
export function CopyCommand({ command }: { command: string }) {
  const [state, setState] = useState<"idle" | "copied" | "failed">("idle");
  useEffect(() => {
    if (state === "idle") return;
    const t = setTimeout(() => setState("idle"), 1800);
    return () => clearTimeout(t);
  }, [state]);
  const copy = () => {
    navigator.clipboard.writeText(command).then(
      () => setState("copied"),
      () => setState("failed"),
    );
  };
  return (
    <div className="flex w-full max-w-2xl items-center gap-3 rounded-2xl border-[length:var(--line)] border-paper py-2 pr-2 pl-5 text-left">
      <span aria-hidden="true" className="font-mono text-mute">
        $
      </span>
      <code className="min-w-0 flex-1 overflow-x-auto py-2 font-mono text-sm whitespace-nowrap sm:text-base">
        {command}
      </code>
      <button
        type="button"
        onClick={copy}
        className="relative grid h-11 min-w-11 shrink-0 place-items-center rounded-xl px-3 transition-colors hover:bg-paper/10"
        aria-label="Copy the command"
      >
        <AnimatePresence mode="wait" initial={false}>
          <motion.span
            key={state}
            className="flex items-center gap-2 font-display text-sm"
            initial={{ y: 10, opacity: 0 }}
            animate={{ y: 0, opacity: 1 }}
            exit={{ y: -10, opacity: 0 }}
            transition={{ duration: 0.16 }}
          >
            {state === "copied" ? (
              <>
                <Check size={20} weight="bold" aria-hidden="true" /> Copied
              </>
            ) : state === "failed" ? (
              "Select it"
            ) : (
              <Copy size={22} weight="bold" aria-hidden="true" />
            )}
          </motion.span>
        </AnimatePresence>
        <span className="sr-only" role="status">
          {state === "copied"
            ? "Copied"
            : state === "failed"
              ? "Copy didn't work, select the command instead"
              : ""}
        </span>
      </button>
    </div>
  );
}
