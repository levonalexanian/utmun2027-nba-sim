import { Link, Route, Routes, useLocation } from "react-router";
import { PublicShell, useTheme } from "./ui/shell";
import { PageTitle } from "./ui/ui";

export default function App() {
  const { pathname } = useLocation();
  const theme = useTheme(!/^\/(screen|office)(\/|$)/.test(pathname));
  return <PublicShell theme={theme}>
    <Routes>
      <Route index element={<PageTitle title="The League" detail="UTMUN 2027 basketball simulation" />} />
      <Route path="*" element={<>
        <PageTitle title="Page unavailable" detail="Check the URL or return to the league home page." />
        <Link className="action w-fit" to="/">League home</Link>
      </>} />
    </Routes>
  </PublicShell>;
}
