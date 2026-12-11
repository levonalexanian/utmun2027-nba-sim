import type { RequestOptions, Transport } from "./transport";
import { readLeague } from "./fixtures/league";
import { publicRead } from "./fixtures/reads";

export const mockTransport: Transport = async <T>(path: string, options?: RequestOptions): Promise<T> => {
  options?.signal?.throwIfAborted();
  return publicRead(readLeague(), path, options?.query) as T;
};
