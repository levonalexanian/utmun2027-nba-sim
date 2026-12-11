import { ApiError, type Transport } from "./transport";
import type { Status } from "./types";

const status: Status = { seasonYear: 2026, phase: "REGULAR_SEASON", simDay: 41, popularity: 63, tradeDeadlinePassed: false };

export const mockTransport: Transport = async <T>(path: string): Promise<T> => {
  if (path === "/status") return structuredClone(status) as T;
  throw new ApiError("This fixture is unavailable.", 404, "NOT_FOUND");
};
