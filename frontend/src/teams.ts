const dark = "#0B0E14";
const white = "#FFFFFF";

export const teams = {
  ATL: { abbr: "ATL", primary: "#D48C68", onPrimary: dark },
  BKN: { abbr: "BKN", primary: "#615A72", onPrimary: white },
  BOS: { abbr: "BOS", primary: "#76C7A0", onPrimary: dark },
  CHA: { abbr: "CHA", primary: "#A99ADB", onPrimary: dark },
  CHI: { abbr: "CHI", primary: "#9D465F", onPrimary: white },
  CLE: { abbr: "CLE", primary: "#81556E", onPrimary: white },
  DAL: { abbr: "DAL", primary: "#81A2C5", onPrimary: dark },
  DEN: { abbr: "DEN", primary: "#8ABAC8", onPrimary: dark },
  DET: { abbr: "DET", primary: "#616AB3", onPrimary: white },
  GSW: { abbr: "GSW", primary: "#AD99D1", onPrimary: dark },
  HOU: { abbr: "HOU", primary: "#A84C50", onPrimary: white },
  IND: { abbr: "IND", primary: "#D3B989", onPrimary: dark },
  LAC: { abbr: "LAC", primary: "#82586A", onPrimary: white },
  LAL: { abbr: "LAL", primary: "#B6A0E2", onPrimary: dark },
  LVJ: { abbr: "LVJ", primary: "#E49DBE", onPrimary: dark },
  MEM: { abbr: "MEM", primary: "#9AAFE2", onPrimary: dark },
  MIA: { abbr: "MIA", primary: "#ED9DA3", onPrimary: dark },
  MIL: { abbr: "MIL", primary: "#54694C", onPrimary: white },
  MIN: { abbr: "MIN", primary: "#8FAFA6", onPrimary: dark },
  NOP: { abbr: "NOP", primary: "#82743E", onPrimary: white },
  NYK: { abbr: "NYK", primary: "#DAAA87", onPrimary: dark },
  OKC: { abbr: "OKC", primary: "#7CB7C9", onPrimary: dark },
  ORL: { abbr: "ORL", primary: "#758FDA", onPrimary: dark },
  PHI: { abbr: "PHI", primary: "#706CB1", onPrimary: white },
  PHX: { abbr: "PHX", primary: "#E4A087", onPrimary: dark },
  POR: { abbr: "POR", primary: "#9B5151", onPrimary: white },
  SAC: { abbr: "SAC", primary: "#9983C5", onPrimary: dark },
  SAS: { abbr: "SAS", primary: "#BB9C88", onPrimary: dark },
  SEA: { abbr: "SEA", primary: "#69CAB7", onPrimary: dark },
  TOR: { abbr: "TOR", primary: "#C482A8", onPrimary: dark },
  UTA: { abbr: "UTA", primary: "#BD976F", onPrimary: dark },
  WAS: { abbr: "WAS", primary: "#6D638E", onPrimary: white },
} as const;

export function teamColor(abbr: string | null | undefined) {
  return teams[abbr as keyof typeof teams];
}
