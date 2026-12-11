import { useEffect } from 'react';
import { useQuery } from '@tanstack/react-query';
import { db } from './db';
import { StaffRole } from './auth';

export async function fetchFundData(role: StaffRole | null) {
  if (!role) {
    return { role, members: [], payments: [], expenses: [], auditLogs: [], visitorLogs: [],
      announcements: await db.getAnnouncements(), treasuryTx: [] };
  }
  const [members, payments, expenses, auditLogs, visitorLogs, announcements, treasuryTx] = await Promise.all([
    db.getMembers(), db.getPayments(), db.getExpenses(),
    role === 'admin' ? db.getAuditLogs() : Promise.resolve([]),
    role === 'admin' ? db.getVisitorLogs() : Promise.resolve([]),
    db.getAnnouncements(), db.getTreasuryTransactions(),
  ]);
  return { role, members, payments, expenses, auditLogs, visitorLogs, announcements, treasuryTx };
}

export function useFundDataSync(role: StaffRole | null) {
  const query = useQuery({
    queryKey: ['fund-data', role],
    queryFn: () => fetchFundData(role),
    staleTime: 0,
    gcTime: 0,
    retry: 1,
    refetchOnMount: 'always',
    refetchOnWindowFocus: false, // Explicit events also cover browser back/forward restoration.
    refetchOnReconnect: 'always',
  });
  const { refetch } = query;
  useEffect(() => {
    const refresh = () => {
      if (document.visibilityState === 'visible') void refetch({ cancelRefetch: false });
    };
    window.addEventListener('focus', refresh);
    window.addEventListener('pageshow', refresh);
    document.addEventListener('visibilitychange', refresh);
    return () => {
      window.removeEventListener('focus', refresh);
      window.removeEventListener('pageshow', refresh);
      document.removeEventListener('visibilitychange', refresh);
    };
  }, [refetch]);
  return query;
}