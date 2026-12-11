import { describe, expect, it } from 'vitest';
import { reconcileTreasury } from './treasuryReconciliation';

describe('treasury reconciliation', () => {
  it('reports the recorded surplus rather than silently adjusting balances', () => {
    expect(reconcileTreasury(58670, 56270)).toEqual({ difference: 2400, matches: false });
  });
  it('reports a shortage with a negative difference', () => {
    expect(reconcileTreasury(100, 150)).toEqual({ difference: -50, matches: false });
  });
  it('marks equal totals as matched at currency precision', () => {
    expect(reconcileTreasury(0.1 + 0.2, 0.3)).toEqual({ difference: 0, matches: true });
  });
});