// Must load first: it declares the Tailwind layer order that component styles rely on.
import "./index.css";
import { StrictMode } from "react";
import { BrowserRouter } from "react-router";
import { createRoot } from "react-dom/client";
import App, { isPublicSurface } from "./App";
import { initializeTheme } from "./ui/theme";

initializeTheme(isPublicSurface(window.location.pathname));

const root = document.getElementById("root");
if (!root) throw new Error("Missing application root.");
createRoot(root).render(
  <StrictMode>
    <BrowserRouter>
      <App />
    </BrowserRouter>
  </StrictMode>,
);
