-- Run as anon against a local DB with migration + seed applied.
\set ON_ERROR_STOP 0
set role anon;
\echo '--- accept 400'
select public.submit_intent('demo-agent-key','5493001KJTIIGC8Y1R12','arc-testnet','USDC',400, now()+interval '1 hour','0x'||repeat('a',64))->>'status' as s;
\echo '--- over per-tx'
select public.submit_intent('demo-agent-key','5493001KJTIIGC8Y1R12','arc-testnet','USDC',1500, now()+interval '1 hour','0x'||repeat('a',64))->'reasons';
\echo '--- accept 1000 x2 then over period'
select public.submit_intent('demo-agent-key','5493001KJTIIGC8Y1R12','monad-testnet','USDC',1000, now()+interval '1 hour','0x'||repeat('b',64))->>'status';
select public.submit_intent('demo-agent-key','5493001KJTIIGC8Y1R12','monad-testnet','USDC',1000, now()+interval '1 hour','0x'||repeat('c',64))->'reasons';
select public.submit_intent('demo-agent-key','5493001KJTIIGC8Y1R12','monad-testnet','USDC',200, now()+interval '1 hour','0x'||repeat('d',64))->'reasons';
\echo '--- unknown LEI, unapproved LEI, wrong asset, wrong chain'
select public.submit_intent('demo-agent-key','HWUPKR0MPOU8FGXBT394','arc-testnet','USDC',10, now()+interval '1 hour','0x'||repeat('a',64))->'reasons';
select public.submit_intent('demo-agent-key','529900T8BM49AURSDO55','arc-testnet','USDC',10, now()+interval '1 hour','0x'||repeat('a',64))->'reasons';
select public.submit_intent('demo-agent-key','5493001KJTIIGC8Y1R12','arc-testnet','EURC',10, now()+interval '1 hour','0x'||repeat('a',64))->'reasons';
select public.submit_intent('demo-agent-key','5493001KJTIIGC8Y1R12','ethereum','USDC',10, now()+interval '1 hour','0x'||repeat('a',64))->'reasons';
\echo '--- bad agent key (expect error)'
select public.submit_intent('nope','5493001KJTIIGC8Y1R12','arc-testnet','USDC',10, now()+interval '1 hour','0x'||repeat('a',64));
\echo '--- revoke then retry'
select public.revoke_mandate('demo-admin-key','00000000-0000-0000-0000-0000000000b1');
select public.submit_intent('demo-agent-key','5493001KJTIIGC8Y1R12','arc-testnet','USDC',10, now()+interval '1 hour','0x'||repeat('a',64))->'reasons';
\echo '--- reset then accept'
select public.reset_demo('demo-admin-key');
select public.submit_intent('demo-agent-key','5493001KJTIIGC8Y1R12','arc-testnet','USDC',10, now()+interval '1 hour','0x'||repeat('a',64))->>'status';
\echo '--- anon direct table access (expect permission denied x2)'
select count(*) from public.intents;
insert into public.audit_log(org_id,event,detail,prev_hash,hash) values ('00000000-0000-0000-0000-0000000000a1','x','{}','x','x');
\echo '--- internal fn not callable by anon (expect denied)'
select public._audit_append(null,null,null,null,'x','{}');
reset role;
\echo '--- audit immutability as owner (expect append-only error)'
update public.audit_log set event='x' where id=1;
delete from public.audit_log;
\echo '--- chain check'
select count(*) as rows, bool_and(prev_hash = coalesce(lag, repeat('0',64))) as chain_ok
from (select prev_hash, lag(hash) over (order by id) from public.audit_log) z;
select jsonb_array_length(public.agent_view('demo-agent-key')->'audit') as audit_rows;
