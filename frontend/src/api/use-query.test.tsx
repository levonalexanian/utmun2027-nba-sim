import { act, cleanup, renderHook, waitFor } from "@testing-library/react";
import { afterEach, expect, it, vi } from "vitest";
import { useQuery } from "./use-query";

afterEach(cleanup);

it("shares one in-flight read and reuses the response for another subscriber", async () => {
  const fetchData = vi.fn().mockResolvedValueOnce("opening night").mockResolvedValueOnce("tipoff");
  const first = renderHook(() => useQuery("/api/shared-read", fetchData));
  const second = renderHook(() => useQuery("/api/shared-read", fetchData));

  await waitFor(() => expect(first.result.current.data).toBe("opening night"));
  expect(second.result.current.data).toBe("opening night");
  expect(fetchData).toHaveBeenCalledTimes(1);
  first.unmount();
  const third = renderHook(() => useQuery("/api/shared-read", fetchData));
  expect(third.result.current.data).toBe("opening night");

  act(() => second.result.current.retry());
  await waitFor(() => expect(third.result.current.data).toBe("tipoff"));
  expect(fetchData).toHaveBeenCalledTimes(2);
});

it("aborts an in-flight read when the final subscriber unmounts", async () => {
  const fetchData = vi.fn((_signal: AbortSignal) => new Promise<string>(() => {}));
  const first = renderHook(() => useQuery("/api/abort-read", fetchData));
  const second = renderHook(() => useQuery("/api/abort-read", fetchData));

  await waitFor(() => expect(fetchData).toHaveBeenCalledTimes(1));
  const [signal] = fetchData.mock.calls[0]!;
  first.unmount();
  expect(signal.aborted).toBe(false);
  second.unmount();
  expect(signal.aborted).toBe(true);
});
