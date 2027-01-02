// Data lint for index.html. Run by CI (build-test) and by hand:
//
//   node scripts/lint-data.mjs                  check index.html, exit 1 on a new error
//   node scripts/lint-data.mjs --write-known    rewrite scripts/lint-data.known.txt with today's errors
//
// What it checks, and why:
//   1. Every inline <script> parses and the rc-providers-data JSON parses. CI only checked the
//      two small external files; the page's own 200 KB script, where everything lives, was unchecked.
//   2. The same phone number, or the same name, in both LISTINGS and the provider JSON. Search
//      dedupes by name only, so a duplicate shows twice (different names) or hides one copy (same name).
//   3. Every need tag, alias, related-need, stage priority and section name points at something in
//      NEEDS/EXTRA_CATS. The page silently drops unknown needs and invents unknown sections.
//   4. Every pocket packet has six items and each resolves to a record tagged with that need.
//      renderPacket skips a miss without a word, so a renamed listing quietly shrinks the packet.
//   5. Address towns are in a county's town list, and agree with cov.county when set. isLocal only
//      recognises those towns, so a listing elsewhere never sorts first for its own county.
//   6. Every record has a phone, an email in its description, a web address or a street address.
//
// How it reads the data: the page keeps each store as one `var NAME=...` statement, and tags
// providers in the `PROVIDERS.forEach(function(p){p._p=true...` line. This script lifts exactly
// those statements out of index.html and evaluates them in a sandbox, with the provider JSON in
// place of the DOM lookup, so the lint sees the same tags the site computes. If a statement is
// renamed or reshaped the lint fails with "could not find ..." rather than checking nothing.
//
// Known errors: scripts/lint-data.known.txt lists error lines that are accepted for now, one per
// line. The lint fails on any error not in that file, and also when a listed error no longer
// occurs (delete the line in the same pull request as the fix). Shrinking it is the rule; CI
// checks that the file matches today's errors, and review checks that nobody added a line.
import { readFileSync, writeFileSync, existsSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import vm from "node:vm";

const args = process.argv.slice(2);
const writeKnown = args.includes("--write-known");
const file = args.find((a) => !a.startsWith("--")) || join(dirname(fileURLToPath(import.meta.url)), "..", "index.html");
const knownFile = join(dirname(fileURLToPath(import.meta.url)), "lint-data.known.txt");
const html = readFileSync(file, "utf8");

const errors = [];
const warnings = [];
const err = (m) => errors.push(m);
const warn = (m) => warnings.push(m);
let data = null;

// 1. Syntax.
const scriptRe = /<script\b([^>]*)>([\s\S]*?)<\/script>/gi;
let m;
let inlineCount = 0;
let providersJson = null;
while ((m = scriptRe.exec(html))) {
  const attrs = m[1];
  const body = m[2];
  const line = html.slice(0, m.index).split("\n").length;
  if (/\bsrc=/.test(attrs)) continue;
  if (/type=["']application\/json["']/.test(attrs)) {
    if (/id=["']rc-providers-data["']/.test(attrs)) {
      try { providersJson = JSON.parse(body); } catch (e) { err(`index.html:${line} rc-providers-data JSON does not parse: ${e.message}`); }
    }
    continue;
  }
  inlineCount++;
  try { new vm.Script(body, { filename: `index.html:${line}` }); } catch (e) { err(`index.html:${line} inline script has a syntax error: ${e.message}`); }
}
if (!providersJson) err("rc-providers-data JSON block not found");
if (!inlineCount) err("no inline <script> found");
if (errors.length) finish();

// 2. Lift the data statements out of the page.
function varStmt(name) {
  const start = html.search(new RegExp(`^var ${name}=`, "m"));
  if (start < 0) { err(`could not find the ${name} statement in index.html`); return ""; }
  let depth = 0;
  let quote = null;
  for (let i = html.indexOf("=", start) + 1; i < html.length; i++) {
    const c = html[i];
    if (quote) { if (c === "\\") i++; else if (c === quote) quote = null; continue; }
    if (c === "'" || c === '"' || c === "`") quote = c;
    else if (c === "[" || c === "{" || c === "(") depth++;
    else if (c === "]" || c === "}" || c === ")") { depth--; if (depth === 0) return html.slice(start, i + 1) + ";"; }
  }
  err(`could not find the end of the ${name} statement`);
  return "";
}
function lineStmt(name, re) {
  const mm = html.match(re);
  if (!mm) { err(`could not find the ${name} statement in index.html`); return ""; }
  return mm[0];
}
const src = [
  varStmt("NEEDS"), varStmt("EXTRA_CATS"), varStmt("ALIAS"), varStmt("RELATED"),
  varStmt("LISTINGS"), varStmt("COUNTIES"), varStmt("PGROUPS"),
  "var PROVIDERS=__providers;",
  lineStmt("provider tagging", /^PROVIDERS\.forEach\(function\(p\)\{p\._p=true.*$/m),
  varStmt("STAGES"),
  "var ALLCATS=NEEDS.concat(EXTRA_CATS);",
  "__out={ALLCATS,ALIAS,RELATED,LISTINGS,COUNTIES,PROVIDERS,STAGES};",
].join("\n");
if (errors.length) finish();
const sandbox = { __providers: providersJson.providers || [], __out: null };
try { vm.runInNewContext(src, sandbox, { filename: "extracted-data", timeout: 5000 }); } catch (e) { err(`could not evaluate the extracted data statements: ${e.message}`); finish(); }
data = sandbox.__out;
const { ALLCATS, ALIAS, RELATED, LISTINGS, COUNTIES, PROVIDERS, STAGES } = data;
const NEEDKEYS = new Set(ALLCATS.map((c) => c.k));
const SECS = Object.fromEntries(ALLCATS.map((c) => [c.k, new Set(c.secs || [])]));
const ALL = LISTINGS.concat(PROVIDERS);
const label = (r) => `${r._p ? "provider" : "listing"} "${r.n}"`;

// 3. Duplicate phones across stores, duplicate names anywhere.
const digits = (p) => { let d = String(p || "").replace(/\D/g, ""); if (d.length === 11 && d[0] === "1") d = d.slice(1); return d; };
const phonesOf = (r) => {
  const out = new Set();
  for (const p of [r.ph, r.ph2]) if (p) out.add(digits(p));
  for (const L of r.loc || []) if (L.phone) out.add(digits(L.phone));
  out.delete("");
  return out;
};
const byPhone = new Map();
for (const r of ALL) for (const p of phonesOf(r)) { if (!byPhone.has(p)) byPhone.set(p, []); byPhone.get(p).push(r); }
for (const [p, rs] of byPhone) {
  const stores = new Set(rs.map((r) => (r._p ? "providers" : "LISTINGS")));
  const names = rs.map(label).join(", ");
  if (stores.size > 1) err(`phone ${p} appears in both data stores: ${names}`);
  else if (rs.length > 1) warn(`phone ${p} appears ${rs.length} times in ${[...stores][0]}: ${names}`);
}
const byName = new Map();
for (const r of ALL) byName.set(r.n, (byName.get(r.n) || 0) + 1);
for (const [n, c] of byName) if (c > 1) err(`name "${n}" appears ${c} times; search dedupes by name so only one shows`);

// 4. Needs, sections, aliases, related needs, stage priorities.
for (const r of ALL) {
  if (!Array.isArray(r.needs) || !r.needs.length) { err(`${label(r)} has no needs`); continue; }
  for (const k of r.needs) if (!NEEDKEYS.has(k)) err(`${label(r)} has unknown need "${k}"`);
  for (const [k, s] of Object.entries(r.sec || {})) {
    if (!r.needs.includes(k)) warn(`${label(r)} has a section for "${k}" but is not tagged with that need`);
    else if (SECS[k] && !SECS[k].has(s)) err(`${label(r)} uses section "${s}" which is not in the ${k} section list`);
  }
}
for (const [a, k] of Object.entries(ALIAS)) if (!NEEDKEYS.has(k)) err(`ALIAS ${a} points at unknown need "${k}"`);
for (const [k, list] of Object.entries(RELATED)) {
  if (!NEEDKEYS.has(k)) err(`RELATED has unknown need "${k}"`);
  for (const x of list) if (!NEEDKEYS.has(x)) err(`RELATED ${k} points at unknown need "${x}"`);
}
for (const s of STAGES) {
  for (const k of s.pri) if (!NEEDKEYS.has(k)) err(`stage ${s.id} pri has unknown need "${k}"`);
  for (const k of Object.keys(s.labels || {})) if (!s.pri.includes(k)) warn(`stage ${s.id} has a label for "${k}" which is not in its pri list`);
  for (const k of s.pri) if (!(s.labels || {})[k]) warn(`stage ${s.id} has no label for "${k}"`);
}

// 5. Pocket packets.
for (const s of STAGES) {
  const packet = s.packet || [];
  if (packet.length !== 6) err(`stage ${s.id} packet has ${packet.length} items; the page promises six`);
  for (const p of packet) {
    if (!NEEDKEYS.has(p.cat)) { err(`stage ${s.id} packet item "${p.name}" uses unknown need "${p.cat}"`); continue; }
    if (ALL.some((r) => r.n === p.name && r.needs.includes(p.cat))) continue;
    const elsewhere = ALL.find((r) => r.n === p.name);
    err(`stage ${s.id} packet item "${p.name}" does not resolve under ${p.cat}` + (elsewhere ? ` (a record with that name is tagged ${elsewhere.needs.join(",")})` : " (no record has that name)"));
  }
}

// 6. Towns and counties.
const COUNTY_NAMES = new Set(COUNTIES.map((c) => c.name));
const townCounty = new Map();
for (const c of COUNTIES) for (const t of c.cities) { if (!townCounty.has(t)) townCounty.set(t, []); townCounty.get(t).push(c.name); }
for (const [t, cs] of townCounty) if (cs.length > 1) warn(`town "${t}" is listed under ${cs.length} counties (${cs.join(", ")}); a town is in one county`);
// Same rule as town() in index.html: "street, town, state zip" -> town; otherwise the first part.
const town = (a) => { const p = a.split(",").map((s) => s.trim()); return p.length >= 3 ? p[p.length - 2] : p[0]; };
for (const r of LISTINGS) {
  const cov = r.cov || {};
  if (!["county", "statewide", "unverified"].includes(cov.type)) err(`${label(r)} has unknown coverage type "${cov.type}"`);
  if (cov.type === "county" && !COUNTY_NAMES.has(cov.county)) err(`${label(r)} covers unknown county "${cov.county}"`);
  if (!r.addr) continue;
  const t = town(r.addr);
  const cs = townCounty.get(t);
  if (!cs) {
    if (cov.type === "county") warn(`${label(r)} town "${t}" is not in any county's town list (still local through cov.county ${cov.county})`);
    else err(`${label(r)} town "${t}" is not in any county's town list, so it never sorts as local`);
  } else if (cov.type === "county" && !cs.includes(cov.county)) {
    err(`${label(r)} is in ${t} (${cs.join("/")}) but covers ${cov.county}`);
  }
}
for (const p of PROVIDERS) {
  for (const L of p.loc || []) if (L.county && L.county !== "all" && !COUNTY_NAMES.has(L.county)) err(`${label(p)} location county "${L.county}" is unknown`);
  for (const c of (p.cov && p.cov.in_person_counties) || []) if (!COUNTY_NAMES.has(c)) err(`${label(p)} in_person_counties has unknown county "${c}"`);
}

// 7. Contact.
for (const r of ALL) {
  // Same as heroFor in index.html: an email address in the description counts as a contact.
  const email = /[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}/.test(r.d || "");
  const has = !!(r.ph || r.ph2 || r.u || r.addr || email || (r.loc || []).some((L) => L.phone || L.address));
  if (!has) err(`${label(r)} has no phone, email, web address or street address`);
  for (const k of ["ph", "ph2"]) if (r[k] && !/^(\d{3}|\d{6}|\d{3}-\d{3}-\d{4}|1-\d{3}-\d{3}-\d{4})$/.test(r[k])) warn(`${label(r)} ${k} "${r[k]}" is not in a usual format`);
  if (r.u && !/^https?:\/\//.test(r.u)) err(`${label(r)} web address "${r.u}" is not http(s)`);
}

finish();

function finish() {
  const known = existsSync(knownFile)
    ? readFileSync(knownFile, "utf8").split("\n").map((l) => l.trim()).filter((l) => l && !l.startsWith("#"))
    : [];
  if (writeKnown) {
    const header = "# Known data errors accepted by scripts/lint-data.mjs. One exact error line each.\n# Delete a line in the same pull request that fixes it. Adding a line is a review decision, not a fix.\n# Regenerate with: node scripts/lint-data.mjs --write-known\n";
    writeFileSync(knownFile, header + errors.map((e) => e + "\n").join(""));
    console.log(`wrote ${errors.length} known error(s) to ${knownFile}`);
    process.exit(0);
  }
  const knownSet = new Set(known);
  const seen = new Set(errors);
  const fresh = errors.filter((e) => !knownSet.has(e));
  // If the page did not even parse, every check was skipped; only report "fixed" after a full run.
  const fixed = data ? known.filter((k) => !seen.has(k)) : [];
  for (const w of warnings) console.log(`warning: ${w}`);
  for (const e of errors) if (knownSet.has(e)) console.log(`known: ${e}`);
  for (const e of fresh) console.log(`error: ${e}`);
  for (const k of fixed) console.log(`error: this known error no longer occurs, so remove it from scripts/lint-data.known.txt: ${k}`);
  const n = (a) => (a ? a.length : "?");
  console.log(`\n${n(data && data.LISTINGS)} listings, ${n(data && data.PROVIDERS)} providers, ${n(data && data.STAGES)} stages. ${fresh.length} new error(s), ${errors.length - fresh.length} known, ${fixed.length} fixed, ${warnings.length} warning(s).`);
  if (fresh.length || fixed.length) {
    console.log(fresh.length ? "Fix the new errors above, or list them in scripts/lint-data.known.txt if they must wait." : "Shrink scripts/lint-data.known.txt to match.");
    process.exit(1);
  }
}
