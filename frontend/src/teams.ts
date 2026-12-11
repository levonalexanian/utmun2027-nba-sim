const dark = "#0B0E14";
const white = "#FFFFFF";

export const teams = {
  ATL: { abbr: "ATL", primary: "#FF4405", onPrimary: dark },
  BKN: { abbr: "BKN", primary: "#7992B8", onPrimary: dark },
  BOS: { abbr: "BOS", primary: "#31A324", onPrimary: dark },
  CHA: { abbr: "CHA", primary: "#16B8B0", onPrimary: dark },
  CHI: { abbr: "CHI", primary: "#CC0422", onPrimary: white },
  CLE: { abbr: "CLE", primary: "#8F115D", onPrimary: white },
  DAL: { abbr: "DAL", primary: "#025C7A", onPrimary: white },
  DEN: { abbr: "DEN", primary: "#05A8FF", onPrimary: dark },
  DET: { abbr: "DET", primary: "#283EB8", onPrimary: white },
  GSW: { abbr: "GSW", primary: "#FFC71F", onPrimary: dark },
  HOU: { abbr: "HOU", primary: "#CC7445", onPrimary: dark },
  IND: { abbr: "IND", primary: "#8F8103", onPrimary: dark },
  LAC: { abbr: "LAC", primary: "#0479B8", onPrimary: white },
  LAL: { abbr: "LAL", primary: "#AC53F5", onPrimary: dark },
  LVJ: { abbr: "LVJ", primary: "#FF38CD", onPrimary: dark },
  MEM: { abbr: "MEM", primary: "#A8A8FF", onPrimary: dark },
  MIA: { abbr: "MIA", primary: "#F51D74", onPrimary: dark },
  MIL: { abbr: "MIL", primary: "#147A0F", onPrimary: white },
  MIN: { abbr: "MIN", primary: "#118F7C", onPrimary: dark },
  NOP: { abbr: "NOP", primary: "#8F6047", onPrimary: white },
  NYK: { abbr: "NYK", primary: "#FF8F05", onPrimary: dark },
  OKC: { abbr: "OKC", primary: "#38D7FF", onPrimary: dark },
  ORL: { abbr: "ORL", primary: "#5770FF", onPrimary: dark },
  PHI: { abbr: "PHI", primary: "#7C5CB8", onPrimary: white },
  PHX: { abbr: "PHX", primary: "#F57A99", onPrimary: dark },
  POR: { abbr: "POR", primary: "#8F2603", onPrimary: white },
  SAC: { abbr: "SAC", primary: "#9004CC", onPrimary: white },
  SAS: { abbr: "SAS", primary: "#B8AB79", onPrimary: dark },
  SEA: { abbr: "SEA", primary: "#04E09E", onPrimary: dark },
  TOR: { abbr: "TOR", primary: "#B8289B", onPrimary: white },
  UTA: { abbr: "UTA", primary: "#A8CC18", onPrimary: dark },
  WAS: { abbr: "WAS", primary: "#5C3D7A", onPrimary: white },
} as const;

export function teamColor(abbr: string | null | undefined) {
  return abbr && Object.hasOwn(teams, abbr) ? teams[abbr as keyof typeof teams] : undefined;
}
