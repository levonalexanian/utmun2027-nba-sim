import tailwindcss from "@tailwindcss/vite";
import react from "@vitejs/plugin-react";
import { defineConfig } from "vite";

const port = process.env.PORT;

export default defineConfig({
  plugins: [react(), tailwindcss()],
  build: { manifest: true },
  server: {
    port: 5173,
    strictPort: true,
    proxy: {
      "/api": {
        target: `http://127.0.0.1:${port?.length ? port : "8080"}`,
        bypass(req) {
          if (process.env.DEV_HOST && process.env.DEV_HOST !== "127.0.0.1") {
            const path = req.url?.split("?")[0] ?? "";
            if (
              !["GET", "HEAD"].includes(req.method ?? "") ||
              !/^\/api\/(?!admin)[a-z0-9/-]+$/i.test(path)
            ) {
              return false;
            }
          }
        },
      },
    },
  },
});
