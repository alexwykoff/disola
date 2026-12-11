-- disola: delegated-authority enforcement at the database boundary.
--
-- An agent never writes tables directly. Its only entry point is
-- public.submit_intent(), which checks the intent against the agent's active
-- mandate and records an accept or a reject, with reasons, in an append-only,
-- hash-chained audit log. RLS is enabled on every table with no policies, so
-- the anon and authenticated roles can neither read nor write rows directly.
--
-- Settlement is a STUB: accepted intents get settlement_status = 'stub_pending'.
-- Nothing here moves funds or touches a chain.

-- ---------------------------------------------------------------- tables

create table public.orgs (
  id             uuid primary key default gen_random_uuid(),
  name           text not null,
  admin_key_hash bytea not null,
  created_at     timestamptz not null default now()
);

create table public.agents (
  id         uuid primary key default gen_random_uuid(),
  org_id     uuid not null references public.orgs(id),
  name       text not null,
  key_hash   bytea not null unique,
  created_at timestamptz not null default now()
);

-- Approved payees, keyed by LEI (ISO 17442, 20 chars) per chain.
create table public.counterparties (
  id         uuid primary key default gen_random_uuid(),
  org_id     uuid not null references public.orgs(id),
  lei        text not null check (lei ~ '^[A-Z0-9]{18}[0-9]{2}$'),
  name       text not null,
  chain      text not null,
  address    text not null check (address ~ '^0x[0-9a-fA-F]{40}$'),
  approved   boolean not null default true,
  created_at timestamptz not null default now(),
  unique (org_id, lei, chain)
);

-- A mandate is the authority a principal grants an agent. Versions are
-- append-only: a change is a new row, so every intent points at the exact
-- version it was checked against.
create table public.mandates (
  id             uuid primary key default gen_random_uuid(),
  org_id         uuid not null references public.orgs(id),
  agent_id       uuid not null references public.agents(id),
  version        int  not null,
  per_tx_limit   numeric(20,6) not null check (per_tx_limit > 0),
  period_limit   numeric(20,6) not null check (period_limit >= per_tx_limit),
  period_seconds int  not null check (period_seconds > 0),
  allowed_assets text[] not null,
  allowed_chains text[] not null,
  max_deadline_seconds int not null default 86400,
  valid_from     timestamptz not null default now(),
  expires_at     timestamptz not null,
  revoked_at     timestamptz,
  created_at     timestamptz not null default now(),
  unique (agent_id, version)
);

create table public.intents (
  id                uuid primary key default gen_random_uuid(),
  agent_id          uuid not null references public.agents(id),
  mandate_id        uuid references public.mandates(id),
  payee_lei         text not null,
  chain             text not null,
  asset             text not null,
  amount            numeric(20,6) not null,
  deadline          timestamptz not null,
  invoice_hash      text not null,
  intent_hash       text not null,
  status            text not null check (status in ('accepted','rejected')),
  reasons           text[] not null default '{}',
  settlement_status text not null default 'none'
                    check (settlement_status in ('none','stub_pending')),
  created_at        timestamptz not null default now()
);
create index intents_agent_accepted_idx
  on public.intents (agent_id, created_at) where status = 'accepted';

create table public.audit_log (
  id         bigint generated always as identity primary key,
  at         timestamptz not null default now(),
  org_id     uuid not null references public.orgs(id),
  agent_id   uuid references public.agents(id),
  mandate_id uuid references public.mandates(id),
  intent_id  uuid references public.intents(id),
  event      text not null,
  detail     jsonb not null,
  prev_hash  text not null,
  hash       text not null
);
create index audit_log_org_idx on public.audit_log (org_id, id);

-- ---------------------------------------------------------------- RLS

alter table public.orgs           enable row level security;
alter table public.agents         enable row level security;
alter table public.counterparties enable row level security;
alter table public.mandates       enable row level security;
alter table public.intents        enable row level security;
alter table public.audit_log      enable row level security;
-- No policies on purpose: client roles get no direct row access.
revoke all on public.orgs, public.agents, public.counterparties,
              public.mandates, public.intents, public.audit_log
  from anon, authenticated;

-- ---------------------------------------------------------------- audit log

create function public._audit_append(
  p_org uuid, p_agent uuid, p_mandate uuid, p_intent uuid,
  p_event text, p_detail jsonb
) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  v_prev text;
begin
  -- Serialise appends per org so the hash chain has no forks.
  perform pg_advisory_xact_lock(hashtext('audit:' || p_org::text));
  select hash into v_prev from public.audit_log
   where org_id = p_org order by id desc limit 1;
  v_prev := coalesce(v_prev, repeat('0', 64));
  insert into public.audit_log (org_id, agent_id, mandate_id, intent_id, event, detail, prev_hash, hash)
  values (p_org, p_agent, p_mandate, p_intent, p_event, p_detail, v_prev,
          encode(sha256(convert_to(v_prev || p_event || p_detail::text, 'UTF8')), 'hex'));
end $$;

create function public._audit_immutable() returns trigger
language plpgsql set search_path = ''
as $$
begin
  raise exception 'audit_log is append-only';
end $$;

create trigger audit_log_no_update before update or delete on public.audit_log
  for each row execute function public._audit_immutable();
create trigger audit_log_no_truncate before truncate on public.audit_log
  for each statement execute function public._audit_immutable();

-- ---------------------------------------------------------------- agent entry point

create function public.submit_intent(
  p_agent_key    text,
  p_payee_lei    text,
  p_chain        text,
  p_asset        text,
  p_amount       numeric,
  p_deadline     timestamptz,
  p_invoice_hash text
) returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  v_agent   public.agents%rowtype;
  v_m       public.mandates%rowtype;
  v_cp      public.counterparties%rowtype;
  v_spent   numeric := 0;
  v_reasons text[] := '{}';
  v_status  text;
  v_hash    text;
  v_id      uuid;
begin
  select * into v_agent from public.agents
   where key_hash = sha256(convert_to(coalesce(p_agent_key, ''), 'UTF8'));
  if not found then
    raise exception 'unknown agent key' using errcode = '28000';
  end if;

  -- Latest mandate version for this agent, locked so concurrent intents
  -- cannot both pass the period limit.
  select * into v_m from public.mandates
   where agent_id = v_agent.id
   order by version desc limit 1
   for update;

  if not found then
    v_reasons := array_append(v_reasons, 'no_mandate');
  else
    if v_m.revoked_at is not null then v_reasons := array_append(v_reasons, 'mandate_revoked'); end if;
    if now() < v_m.valid_from     then v_reasons := array_append(v_reasons, 'mandate_not_yet_valid'); end if;
    if now() >= v_m.expires_at    then v_reasons := array_append(v_reasons, 'mandate_expired'); end if;
    if not (p_asset = any (v_m.allowed_assets)) then v_reasons := array_append(v_reasons, 'asset_not_allowed'); end if;
    if not (p_chain = any (v_m.allowed_chains)) then v_reasons := array_append(v_reasons, 'chain_not_allowed'); end if;
    if p_amount is null or p_amount <= 0 then
      v_reasons := array_append(v_reasons, 'amount_not_positive');
    elsif p_amount > v_m.per_tx_limit then
      v_reasons := array_append(v_reasons, 'over_per_tx_limit');
    end if;
    if p_deadline is null or p_deadline <= now() then
      v_reasons := array_append(v_reasons, 'deadline_passed');
    elsif p_deadline > now() + make_interval(secs => v_m.max_deadline_seconds) then
      v_reasons := array_append(v_reasons, 'deadline_too_far');
    end if;

    select coalesce(sum(amount), 0) into v_spent from public.intents
     where mandate_id = v_m.id and status = 'accepted'
       and created_at > now() - make_interval(secs => v_m.period_seconds);
    if p_amount > 0 and v_spent + p_amount > v_m.period_limit then
      v_reasons := array_append(v_reasons, 'over_period_limit');
    end if;
  end if;

  select * into v_cp from public.counterparties
   where org_id = v_agent.org_id and lei = p_payee_lei and chain = p_chain;
  if not found then
    v_reasons := array_append(v_reasons, 'unknown_counterparty');
  elsif not v_cp.approved then
    v_reasons := array_append(v_reasons, 'counterparty_not_approved');
  end if;

  if coalesce(p_invoice_hash, '') !~ '^0x[0-9a-f]{64}$' then
    v_reasons := array_append(v_reasons, 'bad_invoice_hash');
  end if;

  v_status := case when cardinality(v_reasons) = 0 then 'accepted' else 'rejected' end;
  v_hash := encode(sha256(convert_to(concat_ws('|',
              v_agent.id, v_m.id, p_payee_lei, p_chain, p_asset, p_amount,
              p_deadline, p_invoice_hash), 'UTF8')), 'hex');

  insert into public.intents (agent_id, mandate_id, payee_lei, chain, asset, amount,
                              deadline, invoice_hash, intent_hash, status, reasons,
                              settlement_status)
  values (v_agent.id, v_m.id, coalesce(p_payee_lei, ''), coalesce(p_chain, ''),
          coalesce(p_asset, ''), coalesce(p_amount, 0), coalesce(p_deadline, now()),
          coalesce(p_invoice_hash, ''), v_hash, v_status, v_reasons,
          case when v_status = 'accepted' then 'stub_pending' else 'none' end)
  returning id into v_id;

  perform public._audit_append(v_agent.org_id, v_agent.id, v_m.id, v_id,
    'intent_' || v_status,
    jsonb_build_object('intent_hash', v_hash, 'payee_lei', p_payee_lei,
      'payee_address', v_cp.address, 'chain', p_chain, 'asset', p_asset,
      'amount', p_amount, 'reasons', v_reasons, 'mandate_version', v_m.version,
      'spent_in_period_before', v_spent));

  return jsonb_build_object('intent_id', v_id, 'status', v_status, 'reasons', v_reasons,
    'intent_hash', v_hash, 'mandate_version', v_m.version,
    'settlement', case when v_status = 'accepted' then 'stub_pending (no chain call in this demo)' else null end);
end $$;

-- ---------------------------------------------------------------- principal actions

create function public.revoke_mandate(p_admin_key text, p_agent_id uuid)
returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  v_org public.orgs%rowtype;
  v_m   public.mandates%rowtype;
begin
  select * into v_org from public.orgs
   where admin_key_hash = sha256(convert_to(coalesce(p_admin_key, ''), 'UTF8'));
  if not found then raise exception 'unknown admin key' using errcode = '28000'; end if;

  update public.mandates set revoked_at = now()
   where id = (select id from public.mandates
                where agent_id = p_agent_id and org_id = v_org.id
                order by version desc limit 1)
     and revoked_at is null
  returning * into v_m;
  if not found then return jsonb_build_object('revoked', false); end if;

  perform public._audit_append(v_org.id, p_agent_id, v_m.id, null, 'mandate_revoked',
    jsonb_build_object('version', v_m.version));
  return jsonb_build_object('revoked', true, 'mandate_version', v_m.version);
end $$;

-- Read view for the demo page: the agent's own mandate, spend and audit trail.
create function public.agent_view(p_agent_key text)
returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  v_agent public.agents%rowtype;
begin
  select * into v_agent from public.agents
   where key_hash = sha256(convert_to(coalesce(p_agent_key, ''), 'UTF8'));
  if not found then raise exception 'unknown agent key' using errcode = '28000'; end if;

  return jsonb_build_object(
    'agent', jsonb_build_object('id', v_agent.id, 'name', v_agent.name),
    'mandate', (select to_jsonb(m) - 'org_id' from public.mandates m
                 where m.agent_id = v_agent.id order by version desc limit 1),
    'counterparties', (select coalesce(jsonb_agg(jsonb_build_object(
                         'lei', lei, 'name', name, 'chain', chain, 'address', address,
                         'approved', approved) order by name), '[]'::jsonb)
                       from public.counterparties where org_id = v_agent.org_id),
    'audit', (select coalesce(jsonb_agg(to_jsonb(a) - 'org_id' order by a.id desc), '[]'::jsonb)
              from (select * from public.audit_log
                     where org_id = v_agent.org_id order by id desc limit 50) a));
end $$;

-- ---------------------------------------------------------------- grants

revoke execute on function public._audit_append(uuid, uuid, uuid, uuid, text, jsonb) from public, anon, authenticated;
revoke execute on function public._audit_immutable() from public, anon, authenticated;
revoke execute on function public.submit_intent(text, text, text, text, numeric, timestamptz, text) from public;
revoke execute on function public.revoke_mandate(text, uuid) from public;
revoke execute on function public.agent_view(text) from public;
grant  execute on function public.submit_intent(text, text, text, text, numeric, timestamptz, text) to anon, authenticated;
grant  execute on function public.revoke_mandate(text, uuid) to anon, authenticated;
grant  execute on function public.agent_view(text) to anon, authenticated;

-- ---------------------------------------------------------------- demo reset
-- The demo keys are public, so anyone can revoke. reset_demo issues a fresh
-- mandate version (same terms, not revoked). Nothing is deleted: intents and
-- the audit log keep full history. Period spend is counted per mandate
-- version (see submit_intent), so a new version starts a fresh period.
-- That is a demo simplification: in production a re-issued mandate should
-- not reset spend.
create function public.reset_demo(p_admin_key text)
returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  v_org public.orgs%rowtype;
  v_m   public.mandates%rowtype;
  v_new public.mandates%rowtype;
begin
  select * into v_org from public.orgs
   where admin_key_hash = sha256(convert_to(coalesce(p_admin_key, ''), 'UTF8'));
  if not found then raise exception 'unknown admin key' using errcode = '28000'; end if;

  for v_m in
    select distinct on (agent_id) * from public.mandates
     where org_id = v_org.id order by agent_id, version desc
  loop
    insert into public.mandates (org_id, agent_id, version, per_tx_limit, period_limit,
      period_seconds, allowed_assets, allowed_chains, max_deadline_seconds, expires_at)
    values (v_m.org_id, v_m.agent_id, v_m.version + 1, v_m.per_tx_limit, v_m.period_limit,
      v_m.period_seconds, v_m.allowed_assets, v_m.allowed_chains, v_m.max_deadline_seconds,
      greatest(v_m.expires_at, now() + interval '30 days'))
    returning * into v_new;
    perform public._audit_append(v_org.id, v_m.agent_id, v_new.id, null, 'mandate_reissued',
      jsonb_build_object('version', v_new.version, 'reason', 'demo_reset'));
  end loop;
  return jsonb_build_object('reset', true);
end $$;

revoke execute on function public.reset_demo(text) from public;
grant  execute on function public.reset_demo(text) to anon, authenticated;
-- DEMO DATA. The keys below are public demo credentials, not secrets.
-- Agent key: demo-agent-key   Admin key: demo-admin-key
-- Rotate or delete these rows before using this project for anything real.
with o as (
  insert into public.orgs (id, name, admin_key_hash)
  values ('00000000-0000-0000-0000-0000000000a1', 'Acme Treasury (demo)',
          sha256(convert_to('demo-admin-key', 'UTF8')))
  returning id
), a as (
  insert into public.agents (id, org_id, name, key_hash)
  select '00000000-0000-0000-0000-0000000000b1', id, 'AP agent',
         sha256(convert_to('demo-agent-key', 'UTF8')) from o
  returning id, org_id
), c as (
  insert into public.counterparties (org_id, lei, name, chain, address, approved)
  select org_id, v.lei, v.name, v.chain, v.addr, v.ok from a,
  (values
    ('5493001KJTIIGC8Y1R12', 'Globex Supplies (demo)',  'arc-testnet',    '0x1111111111111111111111111111111111111111', true),
    ('5493001KJTIIGC8Y1R12', 'Globex Supplies (demo)',  'monad-testnet',  '0x2222222222222222222222222222222222222222', true),
    ('529900T8BM49AURSDO55', 'Initech Freight (demo)',  'arc-testnet',    '0x3333333333333333333333333333333333333333', false)
  ) as v(lei, name, chain, addr, ok)
  returning 1
)
insert into public.mandates (org_id, agent_id, version, per_tx_limit, period_limit,
                             period_seconds, allowed_assets, allowed_chains, expires_at)
select org_id, id, 1, 1000, 2500, 86400, array['USDC'],
       array['arc-testnet','monad-testnet'], now() + interval '30 days'
from a;
