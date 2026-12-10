import { Composition } from "remotion";
import { Film, FPS, totalFrames } from "./Film";

export const RemotionRoot: React.FC = () => (
  <Composition
    id="Pov"
    component={Film}
    durationInFrames={totalFrames}
    fps={FPS}
    width={1920}
    height={1080}
  />
);
