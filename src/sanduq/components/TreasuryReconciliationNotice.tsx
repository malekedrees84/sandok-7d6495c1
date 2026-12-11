import React from 'react';
import { formatCurrency } from '../utils';
import { reconcileTreasury } from '../treasuryReconciliation';

export function TreasuryReconciliationNotice({ totalTreasury, netFund }: { totalTreasury: number; netFund: number }) {
  const { matches, difference } = reconcileTreasury(totalTreasury, netFund);
  return (
    <div role={matches ? 'status' : 'alert'} className={`rounded-xl border p-3 text-xs space-y-1 ${matches ? 'border-border bg-secondary/40 text-foreground' : 'border-destructive/40 bg-destructive/10 text-destructive'}`}>
      <p className="font-bold">{matches ? 'مجموع الخزائن مطابق لصافي الصندوق' : 'تنبيه: مجموع الخزائن غير مطابق لصافي الصندوق'}</p>
      <p>مجموع الخزائن: {formatCurrency(totalTreasury)} — صافي الصندوق: {formatCurrency(netFund)}</p>
      {!matches && <>
        <p>فرق المطابقة: {formatCurrency(Math.abs(difference))} {difference > 0 ? 'زيادة في الخزائن' : 'نقص في الخزائن'}</p>
        <p>الصافي محسوب من إجماليات الأعضاء ناقص المصروفات. راجع السجلات قبل أي تسوية؛ لم تُعدّل الأرصدة تلقائياً.</p>
      </>}
    </div>
  );
}