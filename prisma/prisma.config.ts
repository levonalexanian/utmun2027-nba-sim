import { defineConfig } from "prisma/config";

const url = process.env.DATABASE_URL ?? "";
if (process.env.DB_PATH && (!url.startsWith("file:/") || url.includes("?"))) {
  throw new Error("Use an absolute DB_PATH without '?'");
}

export default defineConfig({
  schema: "schema.prisma",
  migrations: { path: "migrations" },
  datasource: {
    url,
  },
});
