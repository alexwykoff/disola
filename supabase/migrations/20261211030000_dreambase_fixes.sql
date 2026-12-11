-- Fixes from the Dreambase launch-readiness audit (Security 71, Indexing 93).
-- 1. Index foreign keys used by joins in agent_case / dashboard_view.
create index if not exists agents_org_idx        on public.agents (org_id);
create index if not exists audit_log_agent_idx   on public.audit_log (agent_id);
create index if not exists audit_log_intent_idx  on public.audit_log (intent_id);
create index if not exists audit_log_mandate_idx on public.audit_log (mandate_id);
create index if not exists intents_mandate_idx   on public.intents (mandate_id);
create index if not exists mandates_org_idx      on public.mandates (org_id);
-- 2. The site only calls these as anon; signed-in users have no reason to.
revoke execute on function public.submit_intent(text,text,text,text,numeric,timestamptz,text) from authenticated;
revoke execute on function public.revoke_mandate(text,uuid) from authenticated;
revoke execute on function public.agent_view(text) from authenticated;
revoke execute on function public.reset_demo(text) from authenticated;
revoke execute on function public.dashboard_view() from authenticated;
revoke execute on function public.agent_case(uuid) from authenticated;
-- Anon execute on the SECURITY DEFINER functions is deliberate: they are the
-- only API, tables stay closed to anon, and each function checks a key or is
-- read-only over demo data. Not changed here.
