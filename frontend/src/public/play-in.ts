import type { Conference, Game } from "../api/types";

const matchups = {
  "7-8": "Seeds 7–8",
  "9-10": "Seeds 9–10",
  "8-SEED": "Eighth-seed game",
} as const;
const sides = { E: "EAST", W: "WEST" } as const;

export function groupPlayIn(games: Game[]) {
  const groups: Record<Conference, { game: Game; label: string }[]> = {
    EAST: [],
    WEST: [],
  };
  const bySlot = new Map(games.map((game) => [game.playInSlot, game]));
  for (const [prefix, conference] of Object.entries(sides)) {
    for (const [slot, label] of Object.entries(matchups)) {
      const game = bySlot.get(`${prefix}-${slot}`);
      if (game) groups[conference].push({ game, label });
    }
  }
  return groups;
}
