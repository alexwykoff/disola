// Fails if solidity-coverage statement, branch, function or line coverage is under MIN_COVERAGE (default 70).
const cov = require("../../coverage.json");
const min = Number(process.env.MIN_COVERAGE || 70);
const pct = (hit, all) => (all ? (100 * hit) / all : 100);
let s = [0, 0], b = [0, 0], f = [0, 0], l = [0, 0];
for (const file of Object.values(cov)) {
  for (const n of Object.values(file.s)) { s[1]++; if (n) s[0]++; }
  for (const arr of Object.values(file.b)) for (const n of arr) { b[1]++; if (n) b[0]++; }
  for (const n of Object.values(file.f)) { f[1]++; if (n) f[0]++; }
  for (const n of Object.values(file.l || {})) { l[1]++; if (n) l[0]++; }
}
const r = { statements: pct(...s), branches: pct(...b), functions: pct(...f), lines: pct(...l) };
console.log(JSON.stringify(r));
for (const [k, v] of Object.entries(r)) if (v < min) { console.error(`${k} ${v.toFixed(1)}% < ${min}%`); process.exit(1); }
