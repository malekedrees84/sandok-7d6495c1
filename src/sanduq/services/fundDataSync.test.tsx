import React from 'react';
import { describe, expect, it, vi, beforeEach } from 'vitest';
import { act, renderHook, waitFor } from '@testing-library/react';
import { QueryClient, QueryClientProvider, onlineManager } from '@tanstack/react-query';

vi.mock('./db', () => ({ db: {
  getMembers: vi.fn(), getPayments: vi.fn(), getExpenses: vi.fn(),
  getAuditLogs: vi.fn(), getVisitorLogs: vi.fn(), getAnnouncements: vi.fn(), getTreasuryTransactions: vi.fn(),
} }));
import { db } from './db';
import { fetchFundData, useFundDataSync } from './fundDataSync';

beforeEach(() => {
  vi.resetAllMocks();
  Object.values(db).forEach(fn => vi.mocked(fn).mockResolvedValue([] as never));
  onlineManager.setOnline(true);
});

function wrapper({ children }: { children: React.ReactNode }) {
  return <QueryClientProvider client={new QueryClient()}>{children}</QueryClientProvider>;
}

describe('fresh fund data', () => {
  it('requests a fresh copy on entry and return to the site', async () => {
    const { result, unmount } = renderHook(() => useFundDataSync('admin'), { wrapper });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(db.getMembers).toHaveBeenCalledTimes(1);
    act(() => window.dispatchEvent(new Event('focus')));
    await waitFor(() => expect(db.getMembers).toHaveBeenCalledTimes(2));
    await waitFor(() => expect(result.current.isFetching).toBe(false));
    act(() => window.dispatchEvent(new Event('pageshow')));
    await waitFor(() => expect(db.getMembers).toHaveBeenCalledTimes(3));
    await waitFor(() => expect(result.current.isFetching).toBe(false));
    act(() => document.dispatchEvent(new Event('visibilitychange')));
    await waitFor(() => expect(db.getMembers).toHaveBeenCalledTimes(4));
    unmount();
  });

  it('requests fresh data after reconnection', async () => {
    const { result, unmount } = renderHook(() => useFundDataSync('admin'), { wrapper });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    act(() => onlineManager.setOnline(false));
    act(() => onlineManager.setOnline(true));
    await waitFor(() => expect(db.getMembers).toHaveBeenCalledTimes(2));
    unmount();
  });

  it('does not confirm success when any required table fails to load', async () => {
    vi.mocked(db.getPayments).mockRejectedValue(new Error('unavailable'));
    await expect(fetchFundData('admin')).rejects.toThrow('unavailable');
  });

  it('does not request private tables for visitors or admin-only logs for moderators', async () => {
    await fetchFundData(null);
    expect(db.getMembers).not.toHaveBeenCalled();
    await fetchFundData('moderator');
    expect(db.getMembers).toHaveBeenCalledTimes(1);
    expect(db.getAuditLogs).not.toHaveBeenCalled();
    expect(db.getVisitorLogs).not.toHaveBeenCalled();
  });
});