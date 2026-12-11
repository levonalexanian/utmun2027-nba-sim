import { createClient } from "./create-client";
import { httpTransport } from "./transport";

export { createClient } from "./create-client";
export type { OfficeApi } from "./create-client";

const useMock = import.meta.env.VITE_API_MODE === "mock" || (import.meta.env.MODE === "test" && import.meta.env.VITE_API_MODE !== "http");
const transport = useMock ? (await import("./mock")).mockTransport : httpTransport();
export const api = createClient(transport);
export const fixtureMode = useMock;
