const dark = "#0B0E14";
const white = "#FFFFFF";

export const teams = {
  ATL: { primary: "#FF4405", onPrimary: dark },
  BKN: { primary: "#7992B8", onPrimary: dark },
  BOS: { primary: "#31A324", onPrimary: dark },
  CHA: { primary: "#16B8B0", onPrimary: dark },
  CHI: { primary: "#CC0422", onPrimary: white },
  CLE: { primary: "#8F115D", onPrimary: white },
  DAL: { primary: "#025C7A", onPrimary: white },
  DEN: { primary: "#05A8FF", onPrimary: dark },
  DET: { primary: "#283EB8", onPrimary: white },
  GSW: { primary: "#FFC71F", onPrimary: dark },
  HOU: { primary: "#CC7445", onPrimary: dark },
  IND: { primary: "#8F8103", onPrimary: dark },
  LAC: { primary: "#0479B8", onPrimary: white },
  LAL: { primary: "#AC53F5", onPrimary: dark },
  LVJ: { primary: "#FF38CD", onPrimary: dark },
  MEM: { primary: "#A8A8FF", onPrimary: dark },
  MIA: { primary: "#F51D74", onPrimary: dark },
  MIL: { primary: "#147A0F", onPrimary: white },
  MIN: { primary: "#118F7C", onPrimary: dark },
  NOP: { primary: "#8F6047", onPrimary: white },
  NYK: { primary: "#FF8F05", onPrimary: dark },
  OKC: { primary: "#38D7FF", onPrimary: dark },
  ORL: { primary: "#5770FF", onPrimary: dark },
  PHI: { primary: "#7C5CB8", onPrimary: white },
  PHX: { primary: "#F57A99", onPrimary: dark },
  POR: { primary: "#8F2603", onPrimary: white },
  SAC: { primary: "#9004CC", onPrimary: white },
  SAS: { primary: "#B8AB79", onPrimary: dark },
  SEA: { primary: "#04E09E", onPrimary: dark },
  TOR: { primary: "#B8289B", onPrimary: white },
  UTA: { primary: "#A8CC18", onPrimary: dark },
  WAS: { primary: "#5C3D7A", onPrimary: white },
} as const;

export function teamColor(abbr: string | null | undefined) {
  return abbr && Object.hasOwn(teams, abbr)
    ? teams[abbr as keyof typeof teams]
    : undefined;
}
