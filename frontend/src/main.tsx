import { StrictMode } from "react";
import { BrowserRouter } from "react-router";
import { createRoot } from "react-dom/client";
import App, { isPublicSurface } from "./App";
import { initializeTheme } from "./ui/theme";
import "./index.css";

initializeTheme(isPublicSurface(window.location.pathname));

createRoot(document.getElementById("root")!).render(
  <StrictMode>
    <BrowserRouter>
      <App />
    </BrowserRouter>
  </StrictMode>,
);
