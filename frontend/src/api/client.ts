import { createClient } from "./create-client";
import { httpTransport } from "./transport";

export type { OfficeApi } from "./create-client";

const useMock = import.meta.env.VITE_API_MODE === "mock";
const transport =
  import.meta.env.VITE_API_MODE === "mock"
    ? (await import("./mock")).mockTransport
    : httpTransport();
export const api = createClient(transport);
export const fixtureMode = useMock;
