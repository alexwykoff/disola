// Drives the four pages in Chromium with Supabase RPC calls answered by a real
// local Postgres (migrations + seed applied), and measures V8 block coverage of
// the pages' own inline scripts. Env: PGHOST/PGPORT/PGUSER/PGPASSWORD/PGDATABASE,
// MIN_COVERAGE (default 70).
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import assert from 'node:assert/strict';
import pg from 'pg';
import { createRequire } from 'node:module';
const { chromium } = createRequire(import.meta.url)('playwright');

const ROOT = path.resolve('web');
const SUPA = 'https://jelkwpcxodqpoykzsoao.supabase.co';
const types = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css' };
const server = http.createServer((req, res) => {
  let p = decodeURIComponent(new URL(req.url, 'http://x').pathname);
  if (p.endsWith('/')) p += 'index.html';
  const f = path.join(ROOT, p);
  if (!f.startsWith(ROOT) || !fs.existsSync(f)) { res.writeHead(404); return res.end(); }
  res.writeHead(200, { 'content-type': types[path.extname(f)] || 'application/octet-stream' });
  fs.createReadStream(f).pipe(res);
}).listen(0);
const base = `http://127.0.0.1:${server.address().port}`;

const db = new pg.Client();
await db.connect();
await db.query('set role anon');
let failNext = false;
async function rpc(route) {
  const fn = route.request().url().split('/rpc/')[1].split('?')[0];
  if (!/^[a-z_]+$/.test(fn)) return route.fulfill({ status: 404, body: '{}' });
  if (failNext) {
    failNext = false;
    return route.fulfill({ status: 500, contentType: 'application/json', body: JSON.stringify({ message: 'forced failure' }) });
  }
  const args = JSON.parse(route.request().postData() || '{}');
  const keys = Object.keys(args).filter(k => /^p_[a-z_]+$/.test(k));
  const sql = `select to_jsonb(public.${fn}(${keys.map((k, i) => `${k} => $${i + 1}`).join(', ')})) as r`;
  try {
    const { rows } = await db.query(sql, keys.map(k => args[k]));
    await route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify(rows[0].r) });
  } catch (e) {
    await route.fulfill({ status: 400, contentType: 'application/json', body: JSON.stringify({ message: e.message, code: e.code }) });
  }
}

const browser = await chromium.launch();
const page = await browser.newPage({ acceptDownloads: true });
const errors = [];
page.on('pageerror', e => errors.push(e.message));
await page.route(`${SUPA}/rest/v1/rpc/**`, rpc);
await page.route('**/*.{png,jpg,jpeg}', r => r.fulfill({ status: 204 }));
await page.route('https://fonts.googleapis.com/**', r => r.fulfill({ status: 200, contentType: 'text/css', body: '' }));
const collected = [];
await page.coverage.startJSCoverage({ resetOnNavigation: false });
// V8 drops a document's scripts on navigation, so collect before each one.
async function flush() {
  collected.push(...await page.coverage.stopJSCoverage());
  await page.coverage.startJSCoverage({ resetOnNavigation: false });
}

// Landing page: static, no script of its own.
await page.goto(`${base}/`);
assert.match(await page.title(), /mandates/);

// Demo: every button, then forced RPC failures.
await flush(); await page.goto(`${base}/demo/`);
await page.waitForSelector('#mandate dt:text("version")');
for (const a of ['ok', 'pertx', 'lei', 'unapproved', 'asset', 'drain', 'revoke', 'ok', 'reset', 'ok']) {
  await page.evaluate(() => { document.getElementById('result').textContent = '…'; });
  await page.click(`button[data-a="${a}"]`);
  await page.waitForFunction(() => document.getElementById('result').textContent !== '…');
}
assert.match(await page.textContent('#result'), /ACCEPTED/);
assert.ok((await page.$$('#audit tr')).length > 5);
failNext = true;
await page.click('button[data-a="ok"]');
await page.waitForFunction(() => /error/.test(document.getElementById('result').textContent));
failNext = true;
await flush(); await page.reload();
await page.waitForSelector('#mandate dt.bad');

// Dashboard: a new row between ticks runs the highlight path, then a failure.
await flush(); await page.goto(`${base}/dashboard/`);
await page.waitForFunction(() => /updated/.test(document.getElementById('ts').textContent));
await db.query(`select public.submit_intent('demo-agent-key','5493001KJTIIGC8Y1R12','arc-testnet','USDC',5, now()+interval '1 hour','0x'||repeat('e',64))`);
await page.waitForSelector('#audit tr.new', { timeout: 8000 });
assert.equal(await page.textContent('#chain'), 'verified');
failNext = true;
await page.waitForFunction(() => /error/.test(document.getElementById('ts').textContent), null, { timeout: 8000 });

// Case file: both agents, CSV export, unknown agent, default agent.
for (const id of ['b1', 'b2']) {
  await flush(); await page.goto(`${base}/audit/?agent=00000000-0000-0000-0000-0000000000${id}`);
  await page.waitForSelector('#tl tr');
}
const [dl] = await Promise.all([page.waitForEvent('download'), page.click('#csv')]);
const csv = fs.readFileSync(await dl.path(), 'utf8');
assert.match(csv.split('\n')[0], /^record_id,time_utc,event/);
await flush(); await page.goto(`${base}/audit/?agent=00000000-0000-0000-0000-0000000000ff`);
await page.waitForFunction(() => /error/.test(document.getElementById('meta').textContent));
await flush(); await page.goto(`${base}/audit/`);
await page.waitForSelector('#tl tr');

const cov = [...collected, ...await page.coverage.stopJSCoverage()];
await browser.close();
server.close();
await db.end();
assert.deepEqual(errors, [], 'page errors: ' + errors.join('; '));

// Merge V8 block coverage per page script across all loads of that page.
const files = new Map();
if (process.env.DEBUG_COV) for (const e of cov) console.log('cov', e.url, (e.source||'').length);
for (const e of cov) {
  if (!e.url.startsWith(base) || e.url.endsWith('.js') || !(e.source || '').trim()) continue;
  const key = new URL(e.url).pathname;
  const text = e.source;
  const id = key + '\0' + text.length;
  const f = files.get(id) || { key, text, hit: new Uint8Array(text.length) };
  const paint = new Uint8Array(text.length);
  const ranges = e.functions.flatMap(fn => fn.ranges).sort((a, b) => a.startOffset - b.startOffset || b.endOffset - a.endOffset);
  for (const r of ranges) paint.fill(r.count > 0 ? 1 : 2, r.startOffset, r.endOffset);
  for (let i = 0; i < text.length; i++) if (paint[i] === 1) f.hit[i] = 1;
  files.set(id, f);
}
const byPage = {};
for (const f of files.values()) {
  const p = byPage[f.key] ||= { used: 0, total: 0 };
  for (let i = 0; i < f.text.length; i++) if (!/\s/.test(f.text[i])) { p.total++; if (f.hit[i]) p.used++; }
}
let U = 0, T = 0;
console.log('Page script coverage (V8 block coverage, non-whitespace characters):');
for (const [k, p] of Object.entries(byPage)) {
  U += p.used; T += p.total;
  console.log(`  ${k.padEnd(18)} ${(100 * p.used / p.total).toFixed(1)}%`);
}
const pct = 100 * U / T;
console.log(`  ${'all'.padEnd(18)} ${pct.toFixed(1)}%`);
const min = Number(process.env.MIN_COVERAGE || 70);
if (pct < min) { console.error(`web coverage ${pct.toFixed(1)}% is below ${min}%`); process.exit(1); }
