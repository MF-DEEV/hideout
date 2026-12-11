/** A shortcut drawn as keys, read out as one label. */
export function Keys({
  keys,
  label,
  className,
}: {
  keys: string[];
  label: string;
  className?: string;
}) {
  return (
    <span
      className={`inline-flex items-center gap-2 ${className ?? ""}`}
      role="img"
      aria-label={label}
    >
      {keys.map((k) => (
        <span key={k} className="key" aria-hidden="true">
          {k}
        </span>
      ))}
    </span>
  );
}

export const START_KEYS = ["⌃", "⌥", "⌘", "G"];
export const START_LABEL = "Control Option Command G";
export const HIDE_KEYS = ["⌃", "⌥", "⌘", "P"];
export const HIDE_LABEL = "Control Option Command P";
