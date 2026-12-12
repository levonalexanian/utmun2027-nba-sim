import { defineConfig } from "prisma/config";

const url = process.env.DATABASE_URL ?? "";
if (process.env.DB_PATH && (!url.startsWith("file:/") || /[?#%]/.test(process.env.DB_PATH) || url.includes("?"))) {
  throw new Error("Use an absolute DB_PATH without URL delimiters (?, #, %)");
}

export default defineConfig({
  schema: "schema.prisma",
  migrations: { path: "migrations" },
  datasource: {
    url,
  },
});
