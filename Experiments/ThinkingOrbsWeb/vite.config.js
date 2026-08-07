import { resolve, dirname } from "node:path";
import { fileURLToPath } from "node:url";
import { defineConfig } from "vite";

const projectDirectory = dirname(fileURLToPath(import.meta.url));

export default defineConfig({
  define: {
    "process.env.NODE_ENV": JSON.stringify("production"),
  },
  build: {
    lib: {
      entry: resolve(projectDirectory, "src/main.jsx"),
      name: "MeiniuThinkingOrbsBundle",
      formats: ["iife"],
      fileName: () => "thinking-orbs.iife.js",
    },
    outDir: "dist",
    emptyOutDir: true,
    minify: "esbuild",
  },
});
