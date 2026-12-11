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

-- Second demo agent for the investigator case file (key: demo-fx-key).
insert into public.agents (id, org_id, name, key_hash)
values ('00000000-0000-0000-0000-0000000000b2', '00000000-0000-0000-0000-0000000000a1',
        'FX desk agent', sha256(convert_to('demo-fx-key', 'UTF8')))
on conflict (id) do nothing;
insert into public.mandates (org_id, agent_id, version, per_tx_limit, period_limit,
                             period_seconds, allowed_assets, allowed_chains, expires_at)
select '00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000b2',
       1, 250, 1000, 86400, array['USDC','EURC'], array['arc-testnet'], now() + interval '30 days'
where not exists (select 1 from public.mandates where agent_id = '00000000-0000-0000-0000-0000000000b2');
