DROP POLICY IF EXISTS "Allow all access to members" ON public.members;
DROP POLICY IF EXISTS "Allow all access to payments" ON public.payments;
DROP POLICY IF EXISTS "Allow all access to expenses" ON public.expenses;
DROP POLICY IF EXISTS "Allow all access to treasury_transactions" ON public.treasury_transactions;
DROP POLICY IF EXISTS "Allow all access to audit_logs" ON public.audit_logs;
DROP POLICY IF EXISTS "Allow all access to visitor_logs" ON public.visitor_logs;
DROP POLICY IF EXISTS "Allow all access to announcements" ON public.announcements;

REVOKE ALL ON public.members, public.payments, public.expenses, public.treasury_transactions, public.audit_logs, public.visitor_logs, public.announcements FROM PUBLIC, anon, authenticated;

GRANT SELECT, INSERT, UPDATE, DELETE ON public.members, public.treasury_transactions, public.announcements TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.payments, public.expenses TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.audit_logs TO authenticated;
GRANT SELECT ON public.announcements TO anon;
GRANT INSERT ON public.visitor_logs TO anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.visitor_logs TO authenticated;
GRANT ALL ON public.members, public.payments, public.expenses, public.treasury_transactions, public.audit_logs, public.visitor_logs, public.announcements TO service_role;

CREATE POLICY "Staff manage members"
ON public.members FOR ALL TO authenticated
USING ((select public.has_role((select auth.uid()), 'admin')) OR (select public.has_role((select auth.uid()), 'moderator')))
WITH CHECK ((select public.has_role((select auth.uid()), 'admin')) OR (select public.has_role((select auth.uid()), 'moderator')));

CREATE POLICY "Staff read payments"
ON public.payments FOR SELECT TO authenticated
USING ((select public.has_role((select auth.uid()), 'admin')) OR (select public.has_role((select auth.uid()), 'moderator')));
CREATE POLICY "Staff add payments"
ON public.payments FOR INSERT TO authenticated
WITH CHECK ((select public.has_role((select auth.uid()), 'admin')) OR (select public.has_role((select auth.uid()), 'moderator')));
CREATE POLICY "Staff update payments"
ON public.payments FOR UPDATE TO authenticated
USING ((select public.has_role((select auth.uid()), 'admin')) OR (select public.has_role((select auth.uid()), 'moderator')))
WITH CHECK ((select public.has_role((select auth.uid()), 'admin')) OR (select public.has_role((select auth.uid()), 'moderator')));
CREATE POLICY "Admins delete payments"
ON public.payments FOR DELETE TO authenticated
USING ((select public.has_role((select auth.uid()), 'admin')));

CREATE POLICY "Staff read expenses"
ON public.expenses FOR SELECT TO authenticated
USING ((select public.has_role((select auth.uid()), 'admin')) OR (select public.has_role((select auth.uid()), 'moderator')));
CREATE POLICY "Staff add expenses"
ON public.expenses FOR INSERT TO authenticated
WITH CHECK ((select public.has_role((select auth.uid()), 'admin')) OR (select public.has_role((select auth.uid()), 'moderator')));
CREATE POLICY "Staff update expenses"
ON public.expenses FOR UPDATE TO authenticated
USING ((select public.has_role((select auth.uid()), 'admin')) OR (select public.has_role((select auth.uid()), 'moderator')))
WITH CHECK ((select public.has_role((select auth.uid()), 'admin')) OR (select public.has_role((select auth.uid()), 'moderator')));
CREATE POLICY "Admins delete expenses"
ON public.expenses FOR DELETE TO authenticated
USING ((select public.has_role((select auth.uid()), 'admin')));

CREATE POLICY "Staff manage treasury transactions"
ON public.treasury_transactions FOR ALL TO authenticated
USING ((select public.has_role((select auth.uid()), 'admin')) OR (select public.has_role((select auth.uid()), 'moderator')))
WITH CHECK ((select public.has_role((select auth.uid()), 'admin')) OR (select public.has_role((select auth.uid()), 'moderator')));

CREATE POLICY "Admins read audit logs"
ON public.audit_logs FOR SELECT TO authenticated
USING ((select public.has_role((select auth.uid()), 'admin')));
CREATE POLICY "Staff add audit logs"
ON public.audit_logs FOR INSERT TO authenticated
WITH CHECK ((select public.has_role((select auth.uid()), 'admin')) OR (select public.has_role((select auth.uid()), 'moderator')));
CREATE POLICY "Admins update audit logs"
ON public.audit_logs FOR UPDATE TO authenticated
USING ((select public.has_role((select auth.uid()), 'admin')))
WITH CHECK ((select public.has_role((select auth.uid()), 'admin')));
CREATE POLICY "Admins delete audit logs"
ON public.audit_logs FOR DELETE TO authenticated
USING ((select public.has_role((select auth.uid()), 'admin')));

CREATE POLICY "Admins read visitor logs"
ON public.visitor_logs FOR SELECT TO authenticated
USING ((select public.has_role((select auth.uid()), 'admin')));
CREATE POLICY "Visitors log subscription checks"
ON public.visitor_logs FOR INSERT TO anon
WITH CHECK (char_length(trim(phone)) BETWEEN 7 AND 25 AND phone ~ '^[+0-9() -]+$' AND char_length(timestamp) BETWEEN 10 AND 40);
CREATE POLICY "Staff log subscription checks"
ON public.visitor_logs FOR INSERT TO authenticated
WITH CHECK (((select public.has_role((select auth.uid()), 'admin')) OR (select public.has_role((select auth.uid()), 'moderator'))) AND char_length(trim(phone)) BETWEEN 7 AND 25 AND phone ~ '^[+0-9() -]+$' AND char_length(timestamp) BETWEEN 10 AND 40);
CREATE POLICY "Admins update visitor logs"
ON public.visitor_logs FOR UPDATE TO authenticated
USING ((select public.has_role((select auth.uid()), 'admin')))
WITH CHECK ((select public.has_role((select auth.uid()), 'admin')));
CREATE POLICY "Admins delete visitor logs"
ON public.visitor_logs FOR DELETE TO authenticated
USING ((select public.has_role((select auth.uid()), 'admin')));

CREATE POLICY "Visitors read active announcements"
ON public.announcements FOR SELECT TO anon
USING (active = true);
CREATE POLICY "Staff manage announcements"
ON public.announcements FOR ALL TO authenticated
USING ((select public.has_role((select auth.uid()), 'admin')) OR (select public.has_role((select auth.uid()), 'moderator')))
WITH CHECK ((select public.has_role((select auth.uid()), 'admin')) OR (select public.has_role((select auth.uid()), 'moderator')));

CREATE OR REPLACE FUNCTION public.lookup_member_subscription(phone_input text)
RETURNS TABLE(member_name text, paid_until text)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  WITH cleaned AS (
    SELECT regexp_replace(coalesce(phone_input, ''), '[^0-9]', '', 'g') AS digits
  ), matches AS (
    SELECT
      m.name AS matched_name,
      m.paid_until AS matched_paid_until,
      CASE WHEN regexp_replace(coalesce(m.phone, ''), '[^0-9]', '', 'g') = cleaned.digits THEN 0 ELSE 1 END AS match_rank,
      m.created_at AS matched_created_at
    FROM public.members AS m
    CROSS JOIN cleaned
    WHERE length(cleaned.digits) BETWEEN 9 AND 15
      AND length(regexp_replace(coalesce(m.phone, ''), '[^0-9]', '', 'g')) BETWEEN 9 AND 15
      AND (
        regexp_replace(coalesce(m.phone, ''), '[^0-9]', '', 'g') = cleaned.digits
        OR regexp_replace(coalesce(m.phone, ''), '[^0-9]', '', 'g') LIKE '%' || cleaned.digits
        OR cleaned.digits LIKE '%' || regexp_replace(coalesce(m.phone, ''), '[^0-9]', '', 'g')
      )
    ORDER BY match_rank, matched_created_at DESC
    LIMIT 1
  )
  SELECT matched_name, matched_paid_until FROM matches;
$$;

REVOKE ALL ON FUNCTION public.lookup_member_subscription(text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.lookup_member_subscription(text) TO anon, authenticated, service_role;