import { describe, expect, it, vi } from 'vitest';
const mocks = vi.hoisted(() => ({ order: vi.fn() }));
vi.mock('@/integrations/supabase/client', () => ({ supabase: {
  from: () => ({ select: () => ({ order: mocks.order }) }),
} }));
import { db } from './db';

describe('database read failures', () => {
  it.each(['getMembers', 'getPayments', 'getExpenses', 'getAuditLogs', 'getVisitorLogs', 'getAnnouncements', 'getTreasuryTransactions'] as const)(
    '%s rejects failed reads instead of returning a misleading empty list', async method => {
      const error = new Error('connection failed');
      mocks.order.mockResolvedValue({ data: null, error });
      await expect(db[method]()).rejects.toBe(error);
    },
  );
});