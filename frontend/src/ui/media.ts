import { useSyncExternalStore } from "react";

export const desktopQuery = "(min-width: 1024px)";

export function useDesktop() {
  return useSyncExternalStore(subscribe, desktop, () => false);
}

function desktop() {
  return window.matchMedia?.(desktopQuery).matches ?? false;
}

function subscribe(change: () => void) {
  const media = window.matchMedia?.(desktopQuery);
  media?.addEventListener("change", change);
  return () => media?.removeEventListener("change", change);
}
