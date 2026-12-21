export interface EloUpdate {
  newRatingA: number;
  newRatingB: number;
  deltaA: number;
  deltaB: number;
}

export function getLeague(elo: number): string {
  if (elo < 800) return "Iron";
  if (elo < 1000) return "Bronze";
  if (elo < 1200) return "Silver";
  if (elo < 1400) return "Gold";
  if (elo < 1600) return "Platinum";
  if (elo < 1800) return "Diamond";
  if (elo < 2000) return "Master";
  if (elo < 2200) return "Grandmaster";
  return "Ascendant";
}

export function computeEloUpdate(ratingA: number, ratingB: number, scoreA: 0 | 0.5 | 1, kFactor = 32): EloUpdate {
  const expectedA = 1 / (1 + Math.pow(10, (ratingB - ratingA) / 400));
  const expectedB = 1 - expectedA;
  const scoreB = 1 - scoreA;
  const deltaA = Math.round(kFactor * (scoreA - expectedA));
  const deltaB = Math.round(kFactor * (scoreB - expectedB));
  return {
    newRatingA: Math.max(0, ratingA + deltaA),
    newRatingB: Math.max(0, ratingB + deltaB),
    deltaA,
    deltaB,
  };
}
