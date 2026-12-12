import { spawn } from "node:child_process";
import { once } from "node:events";
import { createServer } from "node:net";
import { setTimeout as sleep } from "node:timers/promises";

export async function availablePorts(count) {
  const sockets = [];
  try {
    while (sockets.length < count) {
      const socket = createServer().listen(0, "127.0.0.1");
      sockets.push(socket);
      await once(socket, "listening");
    }
    return sockets.map((socket) => socket.address().port);
  } finally {
    await Promise.all(sockets.map((socket) => new Promise((done) => socket.close(done))));
  }
}

export async function spawnServer(executable, env, cwd, port) {
  port ??= (await availablePorts(1))[0];
  const origin = `http://127.0.0.1:${port}`;
  const app = spawn(executable, [], { cwd, env: { ...env, PORT: String(port) },
    stdio: ["ignore", "pipe", "pipe"] });
  let output = "";
  let error;
  let stopping;
  app.on("error", (cause) => { error = cause; });
  const closed = new Promise((resolve) => app.once("close", (code, signal) => resolve([code, signal])));
  for (const stream of [app.stdout, app.stderr]) {
    stream.setEncoding("utf8").on("data", (data) => { output = (output + data).slice(-48_000); });
  }
  await once(app, "spawn");

  const running = () => app.exitCode === null && app.signalCode === null;
  async function waitForExit(ms) {
    let timer;
    try {
      const timeout = new Promise((resolve) => { timer = setTimeout(resolve, ms); });
      const result = await Promise.race([closed, timeout]);
      if (error) throw error;
      return result;
    } finally {
      clearTimeout(timer);
    }
  }
  async function shutdown() {
    if (running()) app.kill("SIGTERM");
    if (!await waitForExit(1000)) {
      if (running()) app.kill("SIGKILL");
      if (!await waitForExit(2000)) {
        app.stdout.destroy();
        app.stderr.destroy();
        app.unref();
        throw new Error(`Backend failed to stop: ${output}`);
      }
    }
    return output;
  }
  const stop = () => stopping ??= shutdown();
  async function wait(check) {
    const deadline = performance.now() + 12_000;
    while (!error && running() && performance.now() < deadline) {
      if (await check() && running()) return;
      await sleep(25);
    }
    throw error ?? new Error(`Backend did not become ready: ${output}`);
  }
  const ready = () => wait(async () => {
    try {
      const health = await fetch(`${origin}/api/health`, { signal: AbortSignal.timeout(250) });
      return health.ok && (await health.json()).status === "ok";
    } catch {
      return false;
    }
  });
  return { origin, ready, stop, running, waitForExit, log: () => output, waitForLog: (pattern) => wait(() => pattern.test(output)) };
}

export async function launchServer(executable, env, cwd, attempts = 3) {
  for (let attempt = 0; attempt < attempts; attempt++) {
    const server = await spawnServer(executable, env, cwd);
    try {
      await server.ready();
      return server;
    } catch (error) {
      const log = await server.stop();
      if (!/address already in use|EADDRINUSE/i.test(log)) throw error;
    }
  }
  throw new Error("Backend could not bind an available port");
}
