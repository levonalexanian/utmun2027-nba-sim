import { useSyncExternalStore } from "react";

export function useDesktop() {
  return useSyncExternalStore(subscribe, desktop, () => false);
}

function desktop() {
  return window.matchMedia?.("(min-width: 64rem)").matches ?? false;
}

function subscribe(change: () => void) {
  const media = window.matchMedia?.("(min-width: 64rem)");
  media?.addEventListener("change", change);
  return () => media?.removeEventListener("change", change);
}
