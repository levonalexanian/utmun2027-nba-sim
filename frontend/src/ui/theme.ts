import {
  useEffect,
  useLayoutEffect,
  useState,
  useSyncExternalStore,
} from "react";

type Theme = "light" | "dark";
const themeStorageKey = "league-theme";
const preference = "(prefers-color-scheme: light)";

function savedTheme(): Theme | undefined {
  try {
    const saved = localStorage.getItem(themeStorageKey);
    if (saved === "light" || saved === "dark") return saved;
  } catch {
    return undefined;
  }
}

function systemTheme(): Theme {
  return typeof window.matchMedia === "function" &&
    window.matchMedia(preference).matches
    ? "light"
    : "dark";
}

function subscribeToSystem(update: () => void) {
  if (typeof window.matchMedia !== "function") return ignoreSystem();
  const media = window.matchMedia(preference);
  media.addEventListener("change", update);
  return () => {
    media.removeEventListener("change", update);
  };
}

function ignoreSystem() {
  return () => undefined;
}

export function initializeTheme(publicSurface: boolean) {
  document.documentElement.dataset.theme = publicSurface
    ? (savedTheme() ?? systemTheme())
    : "dark";
}

export function useTheme(publicSurface: boolean) {
  const [explicit, setExplicit] = useState(savedTheme);
  const system = useSyncExternalStore(
    publicSurface && !explicit ? subscribeToSystem : ignoreSystem,
    systemTheme,
  );
  const theme = explicit ?? system;
  useEffect(() => {
    function sync(event: StorageEvent) {
      if (event.key === themeStorageKey || event.key === null)
        setExplicit(savedTheme());
    }
    window.addEventListener("storage", sync);
    return () => {
      window.removeEventListener("storage", sync);
    };
  }, []);
  useLayoutEffect(() => {
    document.documentElement.dataset.theme = publicSurface ? theme : "dark";
  }, [publicSurface, theme]);
  return {
    theme,
    toggle: () => {
      const next = theme === "dark" ? "light" : "dark";
      setExplicit(next);
      try {
        localStorage.setItem(themeStorageKey, next);
      } catch {
        return;
      }
    },
  };
}
