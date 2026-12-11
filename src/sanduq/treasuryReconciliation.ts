// Compare money in minor units to avoid floating-point rounding alerts.
export function reconcileTreasury(totalTreasury: number, netFund: number) {
  const difference = (Math.round(totalTreasury * 100) - Math.round(netFund * 100)) / 100;
  return { difference, matches: difference === 0 };
}