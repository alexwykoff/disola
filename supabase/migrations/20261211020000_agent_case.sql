-- Per-agent investigator case file (issue #8). Read-only, keyless, demo org only.
-- Demo data only; skipped on a fresh database where the demo org is seeded later.
insert into public.agents (id, org_id, name, key_hash)
select '00000000-0000-0000-0000-0000000000b2', '00000000-0000-0000-0000-0000000000a1',
       'FX desk agent', sha256(convert_to('demo-fx-key', 'UTF8'))
where exists (select 1 from public.orgs where id = '00000000-0000-0000-0000-0000000000a1')
on conflict (id) do nothing;

insert into public.mandates (org_id, agent_id, version, per_tx_limit, period_limit,
                             period_seconds, allowed_assets, allowed_chains, expires_at)
select '00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000b2',
       1, 250, 1000, 86400, array['USDC','EURC'], array['arc-testnet'], now() + interval '30 days'
where exists (select 1 from public.agents where id = '00000000-0000-0000-0000-0000000000b2')
  and not exists (select 1 from public.mandates where agent_id = '00000000-0000-0000-0000-0000000000b2');

create or replace function public.agent_case(p_agent_id uuid)
returns jsonb
language plpgsql stable security definer set search_path = ''
as $$
declare
  v_org uuid := '00000000-0000-0000-0000-0000000000a1';
  v_agent public.agents%rowtype;
  v_chain_ok boolean;
begin
  select * into v_agent from public.agents where id = p_agent_id and org_id = v_org;
  if not found then raise exception 'unknown agent'; end if;
  select coalesce(bool_and(prev_hash = coalesce(prev, repeat('0', 64))
           and hash = encode(sha256(convert_to(prev_hash || event || detail::text, 'UTF8')), 'hex')), true)
    into v_chain_ok
    from (select prev_hash, hash, event, detail, lag(hash) over (order by id) as prev
            from public.audit_log where org_id = v_org) z;
  return jsonb_build_object(
    'generated_at', now(),
    'org', (select name from public.orgs where id = v_org),
    'agent', jsonb_build_object('id', v_agent.id, 'name', v_agent.name, 'created_at', v_agent.created_at),
    'agents', (select jsonb_agg(jsonb_build_object('id', id, 'name', name) order by created_at, name)
                 from public.agents where org_id = v_org),
    'mandates', (select coalesce(jsonb_agg(to_jsonb(m) - 'org_id' order by m.version), '[]'::jsonb)
                   from public.mandates m where m.agent_id = p_agent_id),
    'counterparties', (select coalesce(jsonb_agg(jsonb_build_object('lei', lei, 'name', name,
                         'chain', chain, 'approved', approved) order by name, chain), '[]'::jsonb)
                         from public.counterparties where org_id = v_org),
    'timeline', (select coalesce(jsonb_agg(jsonb_build_object(
                   'id', l.id, 'at', l.at, 'event', l.event, 'detail', l.detail, 'hash', l.hash,
                   'prev_hash', l.prev_hash, 'mandate_version', m.version,
                   'per_tx_limit', m.per_tx_limit, 'period_limit', m.period_limit,
                   'allowed_assets', m.allowed_assets, 'allowed_chains', m.allowed_chains,
                   'settlement', i.settlement_status) order by l.id), '[]'::jsonb)
                 from public.audit_log l
                 left join public.mandates m on m.id = l.mandate_id
                 left join public.intents i on i.id = l.intent_id
                 where l.org_id = v_org and l.agent_id = p_agent_id),
    'integrity', jsonb_build_object('chain_valid', v_chain_ok,
       'org_rows', (select count(*) from public.audit_log where org_id = v_org),
       'algorithm', 'sha256(prev_hash || event || detail)'));
end $$;
revoke execute on function public.agent_case(uuid) from public;
grant  execute on function public.agent_case(uuid) to anon, authenticated;
