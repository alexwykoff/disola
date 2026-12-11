-- Read-only, keyless aggregate view of the demo for the public dashboard.
-- Exposes only demo data already visible on the demo page.
create function public.dashboard_view()
returns jsonb
language plpgsql stable security definer set search_path = ''
as $$
declare
  v_org uuid := '00000000-0000-0000-0000-0000000000a1';
  v_m   public.mandates%rowtype;
  v_chain_ok boolean;
begin
  select * into v_m from public.mandates where org_id = v_org order by version desc limit 1;
  select coalesce(bool_and(prev_hash = coalesce(prev, repeat('0', 64))
           and hash = encode(sha256(convert_to(prev_hash || event || detail::text, 'UTF8')), 'hex')), true)
    into v_chain_ok
    from (select prev_hash, hash, event, detail, lag(hash) over (order by id) as prev
            from public.audit_log where org_id = v_org) z;
  return jsonb_build_object(
    'generated_at', now(),
    'totals', (select jsonb_build_object(
        'accepted', count(*) filter (where status = 'accepted'),
        'rejected', count(*) filter (where status = 'rejected'),
        'accepted_amount', coalesce(sum(amount) filter (where status = 'accepted'), 0),
        'blocked_amount', coalesce(sum(amount) filter (where status = 'rejected'), 0))
      from public.intents i join public.agents a on a.id = i.agent_id where a.org_id = v_org),
    'reasons', (select coalesce(jsonb_object_agg(r, n), '{}'::jsonb) from (
        select r, count(*) n from public.intents i join public.agents a on a.id = i.agent_id,
               unnest(i.reasons) r where a.org_id = v_org group by r) x),
    'mandate', jsonb_build_object('version', v_m.version, 'revoked', v_m.revoked_at is not null,
        'per_tx_limit', v_m.per_tx_limit, 'period_limit', v_m.period_limit,
        'spent_in_period', (select coalesce(sum(amount), 0) from public.intents
            where mandate_id = v_m.id and status = 'accepted'
              and created_at > now() - make_interval(secs => v_m.period_seconds))),
    'chain_valid', v_chain_ok,
    'audit', (select coalesce(jsonb_agg(jsonb_build_object('id', id, 'at', at, 'event', event,
                'detail', detail, 'hash', hash) order by id desc), '[]'::jsonb)
              from (select * from public.audit_log where org_id = v_org order by id desc limit 50) a));
end $$;
revoke execute on function public.dashboard_view() from public;
grant  execute on function public.dashboard_view() to anon, authenticated;
