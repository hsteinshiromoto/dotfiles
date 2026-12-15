#!/usr/bin/env node
// Re-apply this repository's local changes to the Blade Runner bloom shaders.
//
//   node apply-local-changes.mjs            # patch the shaders in this folder
//   node apply-local-changes.mjs --check    # report state, change nothing
//   node apply-local-changes.mjs <dir>      # patch the copies in <dir>
//
// The shaders are generated upstream by alibi85/blade-runner.nvim, so a refresh
// from that repository overwrites them and silently drops both changes below.
// This script puts them back. It is idempotent: run it after every refresh, or
// run it now, it makes no difference.
//
//   1. C_PURPLE, a seventeenth source colour inserted at index 4. Upstream has
//      no purple and nothing purple can glow without one, because classifyPixel
//      routes every blue-dominant colour to the single #55A2FF ray.
//   2. C_BLUE raised from upstream's gain 0.35 / sigma 5.64 to 1.21 / 9.18.
//      Upstream keeps blue faint because it colours operators and brackets.
//      Nothing else here sits on that ray, so faint is just invisible.
//
// It parses the arrays structurally rather than matching line numbers or patch
// context, so an upstream edit elsewhere in the file does not break it. What it
// cannot survive is upstream renaming an array, changing the hue-sector
// constants, or adding a source colour of its own: each of those makes an
// assertion fail loudly rather than producing a quietly wrong shader.

import fs from 'fs';
import path from 'path';
import { fileURLToPath } from 'url';

const PURPLE = '#A855F7';
const HALO = [0.60000, 0.25098, 1.00000];        // #9940FF
const P_TOL = 0.048, P_GAIN = 1.40, P_SIGMA = 9.34, P_MOAT = 2.42; // C_TEAL tier
const BLUE_FROM = { gain: '0.35', sigma: '5.64', moat: '0.56' };
const BLUE_TO   = { gain: '1.21', sigma: '9.18', moat: '2.78' };

const ARRAYS = {
  'blade-runner-bloom-h.glsl': ['TOK_HALO','TOK_PARM','TOK_HGAIN','DS0','DL0','DS1','DL1','DLIN0','DLIN1'],
  'blade-runner-bloom-v.glsl': ['TOK_PARM','DS0','DL0','DS1','DL1','DLIN0','DLIN1'],
};

// Inserting at index 4 moves every later token up by one, so each hue-sector
// bound in classifyPixel moves with it.
const DISPATCH = [
  ['k1 = 4;', 'k1 = 5;'],
  ['k1 = pureTeal ? 3 : 5;', 'k1 = pureTeal ? 3 : 6;'],
  ['{ k0 = 4; k1 = 7; }', '{ k0 = 5; k1 = 8; }'],
  ['{ k0 = 7; k1 = 9; }', '{ k0 = 8; k1 = 10; }'],
  ['{ k0 = 4; k1 = 9; }', '{ k0 = 5; k1 = 10; }'],
  ['? 9 : 7;', '? 10 : 8;'],
  ['k1 = 16;', 'k1 = 17;'],
];

// Comments that must move with the indices. Only present in the horizontal
// pass, so a miss here is not an error.
const COMMENTS = [
  ['// [0..2] Teal/Green/Cyan, [3] Blue, [4..6] Yellow/Gold/Amber, [7..8] Coral/Warn, [9..15] Pink/Red/Magenta',
   '// [0..2] Teal/Green/Cyan, [3] Blue, [4] Purple, [5..7] Yellow/Gold/Amber, [8..9] Coral/Warn, [10..16] Pink/Red/Magenta\n' +
   '//\n' +
   '// C_PURPLE at index 4 and the raised C_BLUE gain are local additions that\n' +
   '// the upstream generator does not produce. Re-apply them after refreshing\n' +
   '// this file with: node apply-local-changes.mjs'],
];

const hex2rgb = h => [0,1,2].map(i => parseInt(h.slice(1+i*2,3+i*2),16)/255);
const srgb2lin = c => c <= 0.04045 ? c/12.92 : Math.pow((c+0.055)/1.055, 2.4);
const sub = (a,b) => a.map((v,i)=>v-b[i]);
const dot = (a,b) => a.reduce((s,v,i)=>s+v*b[i],0);
const sq = a => a.map(v=>v*v);
const f6 = n => n.toFixed(6);

// Background constants come out of the shader, not out of this file, so an
// upstream palette change does not silently produce wrong ray vectors.
function bgConst(text, name) {
  const m = text.match(new RegExp(`const vec3 ${name}\\s*= vec3\\(([-\\d.]+), ([-\\d.]+), ([-\\d.]+)\\)`));
  if (!m) throw new Error(`background constant ${name} not found`);
  return m.slice(1,4).map(Number);
}

function splitEntries(body) {
  const out = []; let depth = 0, cur = '';
  for (const line of body.split('\n')) {
    cur += (cur ? '\n' : '') + line;
    for (const ch of line) { if (ch === '(') depth++; else if (ch === ')') depth--; }
    if (depth === 0 && cur.trim()) { out.push(cur); cur = ''; }
  }
  if (cur.trim()) out.push(cur);
  return out;
}

function findArray(text, name) {
  const m = text.match(new RegExp(`const (vec3|vec4|float) ${name}\\[(\\d+)\\] = \\1\\[\\d+\\]\\(\\n`));
  if (!m) throw new Error(`array ${name} not found`);
  const start = m.index + m[0].length;
  const end = text.indexOf('\n);', start);
  if (end < 0) throw new Error(`array ${name} has no terminator`);
  return { m, start, end, size: Number(m[2]), entries: splitEntries(text.slice(start, end)) };
}

function insertEntry(text, name, entryText) {
  const a = findArray(text, name);
  if (a.size !== 16) throw new Error(`${name}: declared size ${a.size}, expected 16`);
  if (a.entries.length !== 16) throw new Error(`${name}: ${a.entries.length} entries, expected 16`);
  const norm = e => e.replace(/,\s*$/, '').replace(/,(\s*\/\/)/, '$1');
  const rows = a.entries.map(norm);
  rows.splice(4, 0, norm(entryText));
  const rebuilt = rows.map((e, i) => {
    if (i === rows.length - 1) return e;
    const cm = e.match(/^([\s\S]*?)(\s*\/\/.*)$/);
    return cm ? `${cm[1]},${cm[2]}` : `${e},`;
  }).join('\n');
  return text.slice(0, a.m.index) + a.m[0].replace(/\[16\]/g, '[17]') + rebuilt + text.slice(a.end);
}

function purpleEntries(text) {
  const BG0 = bgConst(text, 'BG0'), BG1 = bgConst(text, 'BG1');
  const BG0_LIN = bgConst(text, 'BG0_LIN'), BG1_LIN = bgConst(text, 'BG1_LIN');
  const SRC = hex2rgb(PURPLE), LIN = SRC.map(srgb2lin);
  const ray = (v, bg) => { const d = sub(v, bg); return [...d, 1/dot(d,d)].map(f6).join(', '); };
  const s = `(${P_SIGMA.toFixed(2)} * BLOOM_SCALE)`;
  return {
    TOK_HALO: `    vec3(${HALO.map(v=>v.toFixed(5)).join(', ')}), // C_PURPLE  ${PURPLE} -> #9940FF folder / violet accent (local addition)`,
    TOK_PARM: `    vec4(${P_TOL.toFixed(3)}, ${P_GAIN.toFixed(2)} / (TWO_PI * ${s} * ${s}), -0.5 / (${s} * ${s}), ${P_MOAT.toFixed(2)}), // C_PURPLE (local addition)`,
    TOK_HGAIN: `    2.0 * (${P_GAIN.toFixed(2)} / (TWO_PI * ${s} * ${s})) * (${P_SIGMA.toFixed(2)} / 8.85), // C_PURPLE (local addition)`,
    DS0:   `    vec4(${ray(SRC, BG0)}),`,
    DL0:   `    vec4(${ray(sq(SRC), sq(BG0))}),`,
    DS1:   `    vec4(${ray(SRC, BG1)}),`,
    DL1:   `    vec4(${ray(sq(SRC), sq(BG1))}),`,
    DLIN0: `    vec4(${ray(LIN, BG0_LIN)}),`,
    DLIN1: `    vec4(${ray(LIN, BG1_LIN)}),`,
  };
}

function raiseBlue(text, file) {
  const note = ' (locally raised from Shimmer 460 to Strong 475)';
  const parm = new RegExp(
    `vec4\\(0\\.048, ${BLUE_FROM.gain} / \\(TWO_PI \\* \\(${BLUE_FROM.sigma} \\* BLOOM_SCALE\\) \\* \\(${BLUE_FROM.sigma} \\* BLOOM_SCALE\\)\\), ` +
    `-0\\.5 / \\(\\(${BLUE_FROM.sigma} \\* BLOOM_SCALE\\) \\* \\(${BLUE_FROM.sigma} \\* BLOOM_SCALE\\)\\), ${BLUE_FROM.moat}\\), // C_BLUE`, 'g');
  const s = `(${BLUE_TO.sigma} * BLOOM_SCALE)`;
  let n = 0;
  text = text.replace(parm, () => { n++; return `vec4(0.048, ${BLUE_TO.gain} / (TWO_PI * ${s} * ${s}), -0.5 / (${s} * ${s}), ${BLUE_TO.moat}), // C_BLUE${note}`; });

  if (file.endsWith('-h.glsl')) {
    const hg = new RegExp(
      `2\\.0 \\* \\(${BLUE_FROM.gain} / \\(TWO_PI \\* \\(${BLUE_FROM.sigma} \\* BLOOM_SCALE\\) \\* \\(${BLUE_FROM.sigma} \\* BLOOM_SCALE\\)\\)\\) \\* ` +
      `\\(${BLUE_FROM.sigma} / 8\\.85\\), // C_BLUE`, 'g');
    text = text.replace(hg, () => { n++; return `2.0 * (${BLUE_TO.gain} / (TWO_PI * ${s} * ${s})) * (${BLUE_TO.sigma} / 8.85), // C_BLUE${note}`; });
  }
  return { text, n };
}

// --- run --------------------------------------------------------------------
const argv = process.argv.slice(2);
const check = argv.includes('--check');
const dir = argv.find(a => !a.startsWith('--')) || path.dirname(fileURLToPath(import.meta.url));

let changed = 0, problems = [];
for (const [file, arrays] of Object.entries(ARRAYS)) {
  const p = path.join(dir, file);
  if (!fs.existsSync(p)) { problems.push(`${file}: not found in ${dir}`); continue; }
  let t = fs.readFileSync(p, 'utf8');
  const before = t;
  const moatBefore = (t.match(/MOAT_16\[16\]/g) || []).length;

  const hasPurple = /C_PURPLE/.test(t);
  if (!hasPurple) {
    const E = purpleEntries(t);
    for (const a of arrays) t = insertEntry(t, a, E[a]);
    for (const [from, to] of DISPATCH) {
      if (!t.includes(from)) throw new Error(`${file}: dispatch pattern missing: ${from}`);
      t = t.split(from).join(to);
    }
  }

  // Applied whether or not the rays were just inserted, so a file whose
  // comments drifted is brought back into line.
  for (const [from, to] of COMMENTS) if (t.includes(from)) t = t.split(from).join(to);

  const blue = raiseBlue(t, file);
  t = blue.text;

  // Invariants, checked whatever path was taken.
  const expectBlue = file.endsWith('-h.glsl') ? 2 : 1;
  const blueNow = (t.match(/1\.21 \/ \(TWO_PI \* \(9\.18 \* BLOOM_SCALE\)[\s\S]{0,200}?C_BLUE/g) || []).length;
  if (blueNow !== expectBlue) problems.push(`${file}: C_BLUE at strong tier in ${blueNow} of ${expectBlue} sites`);
  if ((t.match(/MOAT_16\[16\]/g) || []).length !== moatBefore)
    problems.push(`${file}: MOAT_16 was altered (it is a sample-offset grid, not a token array)`);
  for (const a of arrays) {
    const arr = findArray(t, a);
    if (arr.size !== 17 || arr.entries.length !== 17)
      problems.push(`${file}: ${a} is ${arr.size}/${arr.entries.length}, expected 17/17`);
  }

  const state = hasPurple ? 'C_PURPLE already present' : 'C_PURPLE inserted';
  if (t === before) { console.log(`${file}: already up to date (${state})`); }
  else if (check)   { console.log(`${file}: WOULD CHANGE (${state}, ${blue.n} C_BLUE site(s) raised)`); changed++; }
  else              { fs.writeFileSync(p, t); console.log(`${file}: patched (${state}, ${blue.n} C_BLUE site(s) raised)`); changed++; }
}

if (problems.length) {
  console.error(`\nFAILED:\n  ${problems.join('\n  ')}`);
  process.exit(1);
}
console.log(changed
  ? `\n${check ? `${changed} file(s) would change.` : `${changed} file(s) patched.`} Verify with: node glowcheck.mjs`
  : `\nNothing to do. Verify with: node glowcheck.mjs`);
process.exit(check && changed ? 1 : 0);
