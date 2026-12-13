export const missing = "–";

export function decimal(value: number | null | undefined, digits = 1) {
  return value == null ? missing : value.toFixed(digits);
}

export function fraction(value: number | null | undefined) {
  return value == null ? missing : value.toFixed(3).replace(/^0/, "");
}

export function signed(value: number | null | undefined) {
  return value == null
    ? missing
    : value > 0
      ? `+${String(value)}`
      : String(value);
}

export function words(value: string) {
  return value
    .toLowerCase()
    .replaceAll("_", " ")
    .replace(/^./, (letter) => letter.toUpperCase());
}

export function seasonLabel(year: number) {
  return `${String(year)}–${String(year + 1).slice(-2)}`;
}
