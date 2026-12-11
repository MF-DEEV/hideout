// The landing page. The recordings and the logo come from ../docs/media, the
// same files the README shows, so the build reaches one folder up for them.
import tailwind from "@tailwindcss/vite";
import react from "@vitejs/plugin-react";
import { resolve } from "node:path";
import { defineConfig } from "vite";

const root = import.meta.dirname;

export default defineConfig({
  plugins: [react(), tailwind()],
  server: { fs: { allow: [resolve(root, "..")] } },
  build: {
    // Recordings and posters keep their own files, never inlined.
    assetsInlineLimit: 0,
    rolldownOptions: { input: { index: resolve(root, "index.html") } },
  },
});
