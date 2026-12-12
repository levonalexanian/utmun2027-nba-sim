export function playerSearchError(value: string) {
  if (value.includes("\0")) return "Remove the null character from your search.";
  if (new TextEncoder().encode(value).length > 80) return "Enter a search of at most 80 bytes.";
}

export function validPlayerSearch(value: string) {
  return !playerSearchError(value);
}
