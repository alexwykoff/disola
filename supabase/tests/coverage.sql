-- Extra cases that reach the outcomes scenario.sql does not.
-- Run after scenario.sql against the same database.
\set ON_ERROR_STOP 0
-- Fixtures (as owner): an agent with no mandate, and one whose mandate is
-- not yet valid and already expired is impossible, so two agents.
insert into public.agents (id, org_id, name, key_hash) values
 ('00000000-0000-0000-0000-0000000000c1','00000000-0000-0000-0000-0000000000a1','no-mandate agent', sha256(convert_to('k-none','UTF8'))),
 ('00000000-0000-0000-0000-0000000000c2','00000000-0000-0000-0000-0000000000a1','future agent',     sha256(convert_to('k-future','UTF8'))),
 ('00000000-0000-0000-0000-0000000000c3','00000000-0000-0000-0000-0000000000a1','expired agent',    sha256(convert_to('k-expired','UTF8')));
insert into public.mandates (org_id, agent_id, version, per_tx_limit, period_limit, period_seconds, allowed_assets, allowed_chains, valid_from, expires_at) values
 ('00000000-0000-0000-0000-0000000000a1','00000000-0000-0000-0000-0000000000c2',1,100,100,86400,'{USDC}','{arc-testnet}', now()+interval '1 day', now()+interval '2 days'),
 ('00000000-0000-0000-0000-0000000000a1','00000000-0000-0000-0000-0000000000c3',1,100,100,86400,'{USDC}','{arc-testnet}', now()-interval '2 days', now()-interval '1 day');
set role anon;
\echo '--- no mandate'
select public.submit_intent('k-none','5493001KJTIIGC8Y1R12','arc-testnet','USDC',10, now()+interval '1 hour','0x'||repeat('a',64))->'reasons';
\echo '--- not yet valid / expired'
select public.submit_intent('k-future','5493001KJTIIGC8Y1R12','arc-testnet','USDC',10, now()+interval '1 hour','0x'||repeat('a',64))->'reasons';
select public.submit_intent('k-expired','5493001KJTIIGC8Y1R12','arc-testnet','USDC',10, now()+interval '1 hour','0x'||repeat('a',64))->'reasons';
\echo '--- zero amount, past deadline, far deadline, bad invoice hash'
select public.submit_intent('demo-agent-key','5493001KJTIIGC8Y1R12','arc-testnet','USDC',0, now()+interval '1 hour','0x'||repeat('a',64))->'reasons';
select public.submit_intent('demo-agent-key','5493001KJTIIGC8Y1R12','arc-testnet','USDC',10, now()-interval '1 minute','0x'||repeat('a',64))->'reasons';
select public.submit_intent('demo-agent-key','5493001KJTIIGC8Y1R12','arc-testnet','USDC',10, now()+interval '30 days','0x'||repeat('a',64))->'reasons';
select public.submit_intent('demo-agent-key','5493001KJTIIGC8Y1R12','arc-testnet','USDC',10, now()+interval '1 hour','not-a-hash')->'reasons';
\echo '--- bad admin keys (expect errors)'
select public.revoke_mandate('nope','00000000-0000-0000-0000-0000000000b1');
select public.reset_demo('nope');
\echo '--- agent_view bad key (expect error)'
select public.agent_view('nope');
\echo '--- read-only views'
select (public.dashboard_view()->>'chain_valid') as dashboard_chain_valid;
select jsonb_array_length(public.agent_case('00000000-0000-0000-0000-0000000000b1')->'timeline') > 0 as case_has_rows;
select public.agent_case('00000000-0000-0000-0000-0000000000ff');
reset role;
