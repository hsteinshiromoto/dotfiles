#!/usr/bin/env node
// Does this bloom shader glow this colour?
//
//   node glowcheck.mjs '#A855F7' '#55A2FF' ...
//   GLOWCHECK_SHADER=tokyonight-red-bloom-h.glsl node glowcheck.mjs '#f7768e'
//
// The shader only blooms a glyph whose colour lies within a small tolerance of
// the ray from the terminal background toward one of its source colours. That
// is not a property you can judge by eye: the ray spans every brightness along
// its length, so darkening a colour does not take it off one.
//
// This reimplements classifyPixel() from the named shader. The backgrounds, the
// tinted surfaces and the source colours all come from the shader named by
// GLOWCHECK_SHADER (default: blade-runner-bloom-h.glsl), so the tool reports
// the truth for any shader that keeps the same structure. DS0[k].xyz is
// SRC[k] - BG0, so the sources are recoverable exactly.
//
// The one thing still duplicated is the hue-sector dispatch in SECTORS, which
// is control flow rather than data. If you change those constants in the
// shader, change SECTORS below to match, or this tool will quietly disagree
// with reality.

import fs from 'fs';
import path from 'path';
import { fileURLToPath } from 'url';
import { execFileSync } from 'child_process';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const SHADER = process.env.GLOWCHECK_SHADER || path.join(HERE, 'blade-runner-bloom-h.glsl');

const hex2rgb = h => [0,1,2].map(i => parseInt(h.slice(1+i*2,3+i*2),16)/255);
const rgb2hex = c => '#' + c.map(v => Math.round(Math.min(Math.max(v,0),1)*255).toString(16).padStart(2,'0')).join('').toUpperCase();
const sub = (a,b) => a.map((v,i)=>v-b[i]);
const dot = (a,b) => a.reduce((s,v,i)=>s+v*b[i],0);
const sq  = a => a.map(v=>v*v);
const near = (a,b,tol) => Math.max(...sub(a,b).map(Math.abs)) < tol;

// --- parse the shader -------------------------------------------------------
const src = fs.readFileSync(SHADER, 'utf8');

function bgConst(text, name) {
  const m = text.match(new RegExp(`const vec3 ${name}\\s*= vec3\\(([-\\d.]+), ([-\\d.]+), ([-\\d.]+)\\)`));
  if (!m) throw new Error(`background constant ${name} not found`);
  return m.slice(1,4).map(Number);
}

function vec3Array(text, name, label = SHADER) {
  const m = text.match(new RegExp(`const vec3 ${name}\\[(\\d+)\\] = vec3\\[\\d+\\]\\(\\n([\\s\\S]*?)\\n\\);`));
  if (!m) throw new Error(`${name} not found in ${label}`);
  const rows = [...m[2].matchAll(/vec3\(\s*(-?[\d.]+),\s*(-?[\d.]+),\s*(-?[\d.]+)\s*\)/g)].map(r => r.slice(1,4).map(Number));
  if (rows.length !== Number(m[1])) throw new Error(`${name}: declared ${m[1]}, parsed ${rows.length}`);
  return rows;
}

function vec4Array(text, name, label = SHADER) {
  const m = text.match(new RegExp(`const vec4 ${name}\\[(\\d+)\\] = vec4\\[\\d+\\]\\(\\n([\\s\\S]*?)\\n\\);`));
  if (!m) throw new Error(`${name} not found in ${label}`);
  const rows = [...m[2].matchAll(/vec4\(\s*(-?[\d.]+),\s*(-?[\d.]+),\s*(-?[\d.]+),\s*(-?[\d.]+)\s*\)/g)]
    .map(r => r.slice(1,5).map(Number));
  if (rows.length !== Number(m[1])) throw new Error(`${name}: declared ${m[1]}, parsed ${rows.length}`);
  return rows;
}

const BG0 = bgConst(src, 'BG0'), BG1 = bgConst(src, 'BG1');
const TINTED = vec3Array(src, 'TINTED_SURFS');

const DS0 = vec4Array(src, 'DS0'), DL0 = vec4Array(src, 'DL0');
const DS1 = vec4Array(src, 'DS1'), DL1 = vec4Array(src, 'DL1');
const N = DS0.length;

// TOK_PARM entries are expressions; pull tol, gain and sigma out textually.
const pm = src.match(/const vec4 TOK_PARM\[\d+\] = vec4\[\d+\]\(\n([\s\S]*?)\n\);/);
if (!pm) throw new Error('TOK_PARM not found');
const PARM = [...pm[1].matchAll(/vec4\(\s*([\d.]+),\s*([\d.]+) \/ \(TWO_PI \* \(([\d.]+) \* BLOOM_SCALE\)/g)]
  .map(m => ({ tol: Number(m[1]), gain: Number(m[2]), sigma: Number(m[3]) }));
if (PARM.length !== N) throw new Error(`TOK_PARM parsed ${PARM.length}, expected ${N}`);

// Names from the trailing // C_XXX comments, where present.
const NAMES = (src.match(/const vec4 TOK_PARM\[\d+\][\s\S]*?\n\);/)[0]
  .match(/\/\/ (C_\w+)/g) || []).map(s => s.slice(3));

// Source colours, recovered exactly: SRC[k] = DS0[k].xyz + BG0
const SRC = DS0.map(d => [d[0]+BG0[0], d[1]+BG0[1], d[2]+BG0[2]]);

// --- hue-sector dispatch (mirrors classifyPixel; keep in sync by hand) -------
function SECTORS(d0) {
  if (d0[2] > d0[0] && d0[2] > d0[1])
    return [(d0[2] > d0[1]+0.018 && d0[2] > 0.08) ? 3 : 2, 5];
  if (d0[1] >= d0[0]-0.015)
    return [0, (d0[1] > d0[0]+0.015 && d0[0] < 0.65*d0[1]) ? 3 : 6];
  if (d0[1] > d0[2]+0.01) {
    if (d0[0] > 0.18 && d0[1] > 0.56*d0[0]) return [5, 8];
    if (d0[0] > 0.18 && d0[1] < 0.50*d0[0]) return [8, 10];
    return [5, 10];
  }
  return [(d0[1] < d0[2]-0.010 && d0[0] > 0.12) ? 10 : 8, N];
}

function matchRayAlg(dCol, dLen2, dColSq, dSqLen2, ds, dl, tol) {
  const tol2 = tol*tol;
  let best2 = tol2, bestCov = 0;
  const dps = dot(dCol, ds.slice(0,3)), ts = dps*ds[3];
  if (ts > 0.03 && ts < 1.05) {
    const tc = Math.min(ts,1);
    const vv = ts <= 1 ? Math.max(dLen2 - ts*dps, 0) : dot(sub(dCol,ds.slice(0,3)), sub(dCol,ds.slice(0,3)));
    const dm2 = Math.max(ts,0.12)**2;
    if (vv < best2*dm2) { best2 = vv/dm2; bestCov = tc; if (best2 <= tol2*0.3025) return bestCov; }
  }
  const dpl = dot(dColSq, dl.slice(0,3)), tl = dpl*dl[3];
  if (tl > 0.02 && tl < 1.05) {
    const tc = Math.min(tl,1);
    const vv = tl <= 1 ? Math.max(dSqLen2 - tl*dpl, 0) : dot(sub(dColSq,dl.slice(0,3)), sub(dColSq,dl.slice(0,3)));
    const dm2 = Math.max(tl,0.10)**2;
    if (vv < best2*dm2) { best2 = vv/dm2; bestCov = Math.sqrt(tc); }
  }
  return best2 >= tol2 ? 0 : bestCov;
}

export function classify(hex) {
  const col = hex2rgb(hex), d0 = sub(col, BG0);
  const mx = Math.max(...d0);
  if (mx < 0.025) return { glow:false, why:'fast reject: too close to the background' };
  const mn = Math.min(...d0);
  if ((mx-mn) < 0.18*mx) return { glow:false, why:'fast reject: near-neutral grey or white' };
  if (near(col, BG1, 0.014)) return { glow:false, why:'reject: CursorLine' };
  if (Math.max(...col) <= 0.60)
    for (const t of TINTED) if (near(col, t, 0.014))
      return { glow:false, why:`reject: tinted surface ${rgb2hex(t)}` };

  const [k0, k1] = SECTORS(d0);
  const colSq = sq(col), d0Sq = sub(colSq, sq(BG0));
  const d0Len2 = dot(d0,d0), d0SqLen2 = dot(d0Sq,d0Sq);
  let bi = -1, bc = 0;
  for (let k=k0; k<k1; k++) {
    const m = matchRayAlg(d0, d0Len2, d0Sq, d0SqLen2, DS0[k], DL0[k], PARM[k].tol);
    if (m > bc) { bc = m; bi = k; if (m > 0.40) break; }
  }
  if (bc <= 0.40) {
    const d1 = sub(col, BG1);
    if (Math.max(...d1) >= 0.020) {
      const d1Sq = sub(colSq, sq(BG1)), d1Len2 = dot(d1,d1), d1SqLen2 = dot(d1Sq,d1Sq);
      for (let k=k0; k<k1; k++) {
        const m = matchRayAlg(d1, d1Len2, d1Sq, d1SqLen2, DS1[k], DL1[k], PARM[k].tol);
        if (m > bc) { bc = m; bi = k; if (m > 0.40) break; }
      }
    }
  }
  if (bc <= 0) return { glow:false, why:`no ray match (tested rays ${k0}..${k1-1})` };
  return { glow:true, idx:bi, tok:NAMES[bi] || `#${bi}`, cov:bc, gain:PARM[bi].gain, sigma:PARM[bi].sigma };
}

function siblingConsistency() {
  const sibling = SHADER.includes('-h.glsl') ? SHADER.replace('-h.glsl', '-v.glsl')
    : SHADER.includes('-v.glsl') ? SHADER.replace('-v.glsl', '-h.glsl')
    : null;
  if (!sibling || !fs.existsSync(sibling)) return [];
  const other = fs.readFileSync(sibling, 'utf8');
  const label = path.basename(sibling);
  const fail = [];

  for (const name of ['BG0', 'BG1', 'BG_DARK', 'BG0_LIN', 'BG1_LIN']) {
    const a = bgConst(src, name), b = bgConst(other, name);
    for (let i = 0; i < 3; i++) if (Math.abs(a[i] - b[i]) > 1e-7) fail.push(`${name} differs in ${label}`);
  }

  const ta = vec3Array(src, 'TINTED_SURFS'), tb = vec3Array(other, 'TINTED_SURFS', label);
  if (ta.length !== tb.length) fail.push(`TINTED_SURFS length differs in ${label}`);
  else {
    for (let i = 0; i < ta.length; i++) for (let j = 0; j < 3; j++)
      if (Math.abs(ta[i][j] - tb[i][j]) > 1e-7) { fail.push(`TINTED_SURFS row ${i} differs in ${label}`); break; }
  }

  for (const name of ['DS0', 'DL0', 'DS1', 'DL1', 'DLIN0', 'DLIN1']) {
    const a = vec4Array(src, name), b = vec4Array(other, name, label);
    if (a.length !== b.length) { fail.push(`${name} length differs in ${label}`); continue; }
    for (let i = 0; i < a.length; i++) for (let j = 0; j < 4; j++)
      if (Math.abs(a[i][j] - b[i][j]) > 1e-9) { fail.push(`${name} row ${i} differs in ${label}`); break; }
  }

  // TOK_PARM rows are expressions, not numeric literals; compare textually.
  const parmRe = /const vec4 TOK_PARM\[\d+\] = vec4\[\d+\]\(\n([\s\S]*?)\n\);/;
  const pa = src.match(parmRe), pb = other.match(parmRe);
  if (!pa || !pb) fail.push(`TOK_PARM not found in one of the shaders`);
  else {
    const norm = s => s.replace(/\s+/g, ' ').trim();
    if (norm(pa[1]) !== norm(pb[1])) fail.push(`TOK_PARM differs in ${label}`);
  }

  return fail;
}

// --- controls ---------------------------------------------------------------
// A checker that answers "no glow" to everything would look identical to a
// working one on the cases you expect to fail. These make that detectable.
function controls() {
  const fail = [];
  SRC.forEach((c, i) => {
    if (!classify(rgb2hex(c)).glow) fail.push(`source ${NAMES[i] || i} ${rgb2hex(c)} does not glow`);
  });
  const bgHex = rgb2hex(BG0);
  if (classify(bgHex).glow) fail.push(`background ${bgHex} glows`);
  // A neutral halfway between the background and white. No palette has a ray through it.
  const greyHex = rgb2hex(BG0.map(v => (v + 1) / 2));
  if (classify(greyHex).glow) fail.push(`neutral grey ${greyHex} glows`);
  // Must still discriminate: a half-strength first source sits ON its own ray.
  const midHex = rgb2hex(SRC[0].map((v, i) => BG0[i] + (v - BG0[i]) * 0.5));
  if (!classify(midHex).glow) fail.push(`${midHex} should glow (sits on the first ray)`);
  fail.push(...siblingConsistency());
  return fail;
}

if (import.meta.url === `file://${process.argv[1]}`) {
  const fails = controls();
  console.log(`shader: ${SHADER}`);
  console.log(fails.length
    ? `CONTROLS FAILED (${fails.length}) -- results below are worthless:\n  ${fails.join('\n  ')}`
    : `controls ok: all ${N} source colours glow, background and foreground do not, and a known on-ray colour still glows`);

  const args = process.argv.slice(2);
  if (!args.length) {
    console.log('\nsource colours in this shader:');
    SRC.forEach((c,i) => console.log(`  [${String(i).padStart(2)}] ${rgb2hex(c)}  ${(NAMES[i]||'').padEnd(10)} gain=${PARM[i].gain} sigma=${PARM[i].sigma}`));
    console.log('\nusage: node glowcheck.mjs \'#RRGGBB\' [...]');
  } else {
    console.log('');
    for (const h of args) {
      if (!/^#[0-9A-Fa-f]{6}$/.test(h)) { console.log(`${h}  not a #RRGGBB colour`); continue; }
      const r = classify(h);
      console.log(r.glow
        ? `${h.toUpperCase()}  GLOWS  ${r.tok.padEnd(10)} coverage=${r.cov.toFixed(2)} gain=${r.gain} sigma=${r.sigma}`
        : `${h.toUpperCase()}  no glow -- ${r.why}`);
    }
  }
  process.exit(fails.length ? 1 : 0);
}
