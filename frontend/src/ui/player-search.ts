export function validPlayerSearch(value: string) {
  return !value.includes("\0") && new TextEncoder().encode(value).length <= 80;
}

export const playerSearchError = "Enter a search of at most 80 bytes.";
