import { spawn } from "node:child_process";
import { once } from "node:events";
import { createServer } from "node:net";
import { setTimeout as sleep } from "node:timers/promises";

async function availablePort() {
  const socket = createServer().listen(0, "127.0.0.1");
  await once(socket, "listening");
  const { port } = socket.address();
  await new Promise((done) => socket.close(done));
  return port;
}

export async function launchServer(executable, env, cwd, attempts = 3) {
  for (let attempt = 0; attempt < attempts; attempt++) {
    const port = await availablePort();
    const origin = `http://127.0.0.1:${port}`;
    const app = spawn(executable, [], { cwd, env: { PORT: String(port), ...env },
      stdio: ["ignore", "pipe", "pipe"] });
    const closed = once(app, "close");
    let output = "";
    for (const stream of [app.stdout, app.stderr]) {
      stream.setEncoding("utf8").on("data", (data) => { output = (output + data).slice(-48_000); });
    }
    const stop = async () => {
      app.kill("SIGTERM");
      await closed;
      return output;
    };
    const wait = async (check) => {
      const deadline = performance.now() + 12_000;
      while (performance.now() < deadline && app.exitCode === null && app.signalCode === null) {
        if (await check()) return;
        await sleep(25);
      }
      throw new Error(`Backend did not become ready: ${output}`);
    };
    const ready = () => wait(async () => {
      try {
        const health = await fetch(`${origin}/api/health`, { signal: AbortSignal.timeout(250) });
        return health.ok && (await health.json()).status === "ok";
      } catch {
        return false;
      }
    });
    const server = { origin, ready, stop, closed, log: () => output, waitForLog: (pattern) => wait(() => pattern.test(output)) };
    if (attempts === 1) return server;
    try {
      await ready();
      return server;
    } catch (error) {
      await stop();
      if (!/address already in use|EADDRINUSE/i.test(output)) throw error;
    }
  }
  throw new Error("Backend could not bind an available port");
}
