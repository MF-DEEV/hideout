// A recording that shows its poster until it scrolls near, loads only then,
// plays while most of it is on screen and pauses when it leaves. A visitor's
// Pause sticks. Under reduced motion nothing starts on its own.
import { useReducedMotion } from "motion/react";
import { useCallback, useEffect, useRef, useState } from "react";

export interface Clip {
  /** True once the clip has come near; the <video> gets its src then. */
  loaded: boolean;
  playing: boolean;
  failed: boolean;
  toggle: () => void;
}

export function useClip(
  ref: React.RefObject<HTMLVideoElement | null>,
  { autoplay = true, src }: { autoplay?: boolean; src: string },
): Clip {
  const reduce = useReducedMotion() ?? false;
  const [loaded, setLoaded] = useState(false);
  const [playing, setPlaying] = useState(false);
  const [failed, setFailed] = useState(false);
  /** The visitor paused it; scrolling doesn't start it again. */
  const held = useRef(false);
  /** Someone asked for playback (the visitor, or autoplay while in view). */
  const wanted = useRef(false);
  const loadedRef = useRef(false);

  const start = useCallback(() => {
    wanted.current = true;
    if (!loadedRef.current) {
      loadedRef.current = true;
      setLoaded(true);
      return; // The effect below plays it once the src is in.
    }
    ref.current?.play().catch(() => {
      // Autoplay refused (a data saver, say). The button still works.
    });
  }, [ref]);

  const stop = useCallback(() => {
    wanted.current = false;
    ref.current?.pause();
  }, [ref]);

  useEffect(() => {
    const video = ref.current;
    if (!video) return;
    const near = new IntersectionObserver(
      ([entry]) => {
        if (entry?.isIntersecting && !loadedRef.current) {
          loadedRef.current = true;
          setLoaded(true);
        }
      },
      { rootMargin: "600px 0px" },
    );
    const seen = new IntersectionObserver(
      ([entry]) => {
        const inView = (entry?.intersectionRatio ?? 0) >= 0.4;
        if (inView && autoplay && !held.current && !reduce) start();
        if (!inView) stop();
      },
      { threshold: [0, 0.4, 0.8] },
    );
    near.observe(video);
    seen.observe(video);
    const onPlay = () => setPlaying(true);
    const onPause = () => setPlaying(false);
    const onError = () => setFailed(true);
    video.addEventListener("play", onPlay);
    video.addEventListener("pause", onPause);
    video.addEventListener("error", onError);
    return () => {
      near.disconnect();
      seen.disconnect();
      video.removeEventListener("play", onPlay);
      video.removeEventListener("pause", onPause);
      video.removeEventListener("error", onError);
    };
  }, [ref, autoplay, reduce, start, stop]);

  // Once the src is in (first load, or a channel change), play if wanted.
  useEffect(() => {
    if (!loaded || !wanted.current) return;
    ref.current?.play().catch(() => {});
  }, [ref, src, loaded]);

  const toggle = useCallback(() => {
    if (ref.current?.paused ?? true) {
      held.current = false;
      start();
    } else {
      held.current = true;
      stop();
    }
  }, [ref, start, stop]);

  return { loaded, playing, failed, toggle };
}
