import { useSyncExternalStore } from "react";

export const desktopQuery = "(min-width: 1024px)";

export function useDesktop() {
  return useSyncExternalStore(subscribe, desktop, () => false);
}

function desktop() {
  return (
    typeof window.matchMedia === "function" &&
    window.matchMedia(desktopQuery).matches
  );
}

function subscribe(change: () => void) {
  if (typeof window.matchMedia !== "function") return () => undefined;
  const media = window.matchMedia(desktopQuery);
  media.addEventListener("change", change);
  return () => {
    media.removeEventListener("change", change);
  };
}
