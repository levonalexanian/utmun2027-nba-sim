import { useEffect, useState, type ReactNode } from "react";
import { StatusProvider } from "../ui/status";
import "./screen.css";

export function ScreenShell({ children }: { children: ReactNode }) {
  const [scale, setScale] = useState(() =>
    Math.min(window.innerWidth / 1920, window.innerHeight / 1080),
  );
  useEffect(() => {
    function resize() {
      setScale(Math.min(window.innerWidth / 1920, window.innerHeight / 1080));
    }
    window.addEventListener("resize", resize);
    return () => {
      window.removeEventListener("resize", resize);
    };
  }, []);
  return (
    <div className="projection-viewport">
      <div
        className="projection-canvas"
        style={{ transform: `translate(-50%, -50%) scale(${String(scale)})` }}
      >
        <StatusProvider projector>
          <main className="projection-main">{children}</main>
        </StatusProvider>
      </div>
    </div>
  );
}
