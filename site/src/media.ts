// The README's recordings (docs/media), each with its poster and what it shows.
// Vite copies the ones the page imports into the build.
import detectJpg from "../../docs/media/detect.jpg";
import detectMp4 from "../../docs/media/detect.mp4";
import hideJpg from "../../docs/media/hide.jpg";
import hideMp4 from "../../docs/media/hide.mp4";
import notchJpg from "../../docs/media/notch.jpg";
import notchMp4 from "../../docs/media/notch.mp4";
import povJpg from "../../docs/media/pov.jpg";
import povMp4 from "../../docs/media/pov.mp4";
import settingsJpg from "../../docs/media/settings.jpg";
import settingsMp4 from "../../docs/media/settings.mp4";
import setupJpg from "../../docs/media/setup.jpg";
import setupMp4 from "../../docs/media/setup.mp4";
import watchJpg from "../../docs/media/watch.jpg";
import watchMp4 from "../../docs/media/watch.mp4";

export interface Recording {
  src: string;
  poster: string;
  /** Width / height of the recording. */
  aspect: number;
  /** What it shows, for screen readers (the README's alt text). */
  label: string;
}

export const media = {
  pov: {
    src: povMp4,
    poster: povJpg,
    aspect: 1920 / 1080,
    label:
      "Two views of one call. On your screen, a bank statement and a private note are open. Start Hideout turns on Do Not Disturb, Hide Private Apps hides them and covers the desktop icons, and Hideout's controls open in the notch. What Alex sees in the call: only the meeting window, and nothing at the notch. When you're done, everything comes back.",
  },
  detect: {
    src: detectMp4,
    poster: detectJpg,
    aspect: 1200 / 660,
    label:
      "The Hideout menu says Watching for sharing. A meeting starts presenting, Do Not Disturb turns on, and the menu now says You're sharing your screen.",
  },
  hide: {
    src: hideMp4,
    poster: hideJpg,
    aspect: 1920 / 1246,
    label:
      "During a share, Hide Private Apps hides Preview with a bank statement, minimizes a note titled Private, and covers the desktop icons.",
  },
  watch: {
    src: watchMp4,
    poster: watchJpg,
    aspect: 1600 / 904,
    label:
      "A .env file comes to the front during a share. The menu bar icon turns red and the menu says Something private is in front.",
  },
  notch: {
    src: notchMp4,
    poster: notchJpg,
    aspect: 1280 / 718,
    label: "Hovering the notch opens Hideout's controls.",
  },
  setup: {
    src: setupMp4,
    poster: setupJpg,
    aspect: 1280 / 1218,
    label:
      "The setup window with Screen Recording, Accessibility and the Focus shortcuts all allowed.",
  },
  settings: {
    src: settingsMp4,
    poster: settingsJpg,
    aspect: 1600 / 1108,
    label:
      "A walk through the Settings panes: General, Detection, Quiet, Curtain, Watch, Permissions and About.",
  },
} satisfies Record<string, Recording>;
