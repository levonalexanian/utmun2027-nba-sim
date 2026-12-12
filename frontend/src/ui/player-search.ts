export function playerSearchError(value: string) {
  if (value.includes("\0"))
    return "Remove the null character from your search.";
  if (new TextEncoder().encode(value).length > 80)
    return "Enter a search of at most 80 bytes.";
}

export function validPlayerSearch(value: string) {
  return !playerSearchError(value);
}

const transliterations: Record<string, string> = {
  đ: "d",
  ø: "o",
  ł: "l",
  ß: "ss",
  ı: "i",
  æ: "ae",
  œ: "oe",
};
export function foldSlug(value: string) {
  return value
    .normalize("NFKD")
    .toLowerCase()
    .replace(/[đøłßıæœ]/g, (letter) => transliterations[letter] ?? letter)
    .replace(/[.'’\p{Mark}]/gu, "")
    .replace(/[^a-z\d]+/g, "-")
    .replace(/^-|-$/g, "");
}
