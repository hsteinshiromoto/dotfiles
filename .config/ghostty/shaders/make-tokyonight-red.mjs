#!/usr/bin/env node
// Generates tokyonight-red-bloom-{h,v}.glsl from the Blade Runner bloom shaders.
//
//   node make-tokyonight-red.mjs            # write both files
//   node make-tokyonight-red.mjs --check    # compare, exit 1 on difference
//
// It reads the Blade Runner shaders as source and rewrites only the background
// constants, the tinted-surface list, the nine token arrays, and comment hexes.
// It asserts its own output before writing. It does not import
// apply-local-changes.mjs, because that file writes the Blade Runner shaders at
// module load.

import fs from 'fs';
import path from 'path';
import { fileURLToPath } from 'url';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const CHECK = process.argv.includes('--check');

const hex2rgb = h => [0,1,2].map(i => parseInt(h.slice(1+i*2,3+i*2),16)/255);
const srgb2lin = c => c <= 0.04045 ? c/12.92 : Math.pow((c+0.055)/1.055, 2.4);
const lin = a => a.map(srgb2lin);
const sq  = a => a.map(v => v*v);
const sub = (a,b) => a.map((v,i)=>v-b[i]);
const dot = (a,b) => a.reduce((s,v,i)=>s+v*b[i],0);
const f5 = n => n.toFixed(5);
const f6 = n => n.toFixed(6);
// A ray row: the vector from the background to the colour, then 1 / its squared length.
const ray = (v, bg) => { const d = sub(v, bg); return [...d, 1/dot(d,d)].map(f6).join(', '); };

// BG_DARK is a gate anchor only. isBladeRunnerCanvasLin rejects any colour
// whose linear maximum exceeds 0.04, which rules out #292e42 (0.05448) and
// #24293b (0.04374). #15161e measures 0.01298 and passes. See decision D03.
const BG_HEX = { BG0: '#1a1b26', BG1: '#16161e', BG_DARK: '#15161e' };

// One source colour per classifyPixel slot. Every slot holds a red or an
// orange, so no other hue has a ray to match against. See decision D05.
const SLOT_SRC = [
  '#f7768e', '#f7768e', '#f7768e', '#f7768e', '#f7768e',  //  0..4  unreachable duplicates
  '#ff9e64', '#ff9e64', '#ff9e64',                        //  5..7  orange sector
  '#db4b4b', '#db4b4b',                                   //  8..9  error-red sector
  '#f7768e', '#ff899d', '#f7768e', '#ff899d',             // 10..13 red / bright red sector
  '#f7768e', '#ff899d', '#f7768e',                        // 14..16 same sector
];

// One bloom tier for all 17 slots. See decision D07.
const TIER = { tol: '0.048', gain: '1.21', sigma: '9.18', moat: '2.78' };

// TokyoNight Night surfaces that classifyPixel must never treat as a glyph.
// Read out of a live Neovim on 2026-12-22 and out of .tmux.conf.
const TINTED = [
  ['#292e42', 'CursorLine'],
  ['#283457', 'Visual / Ghostty selection-background'],
  ['#4a272f', 'DiffDelete'],
  ['#243e4a', 'DiffAdd'],
  ['#394b70', 'DiffText'],
  ['#2d202a', 'DiagnosticVirtualTextError'],
  ['#2e2a2d', 'DiagnosticVirtualTextWarn'],
  ['#3d59a1', 'Search'],
  ['#15161e', 'ColorColumn / ANSI black; also BG_DARK'],
  ['#24293b', 'tmux status segment / lualine panel'],
];

const BG0 = hex2rgb(BG_HEX.BG0);
const BG1 = hex2rgb(BG_HEX.BG1);
const BGD = hex2rgb(BG_HEX.BG_DARK);

function fmtVec3(a) { return a.map(f5).join(', '); }
function fmtVec6(a) { return a.map(f6).join(', '); }

function bgLine(name, value, decimals, commentHex) {
  const fmt = decimals === 5 ? fmtVec3 : fmtVec6;
  const pad = name === 'BG0' ? '     ' : name === 'BG1' ? '     ' : name === 'BG_DARK' ? ' ' : name === 'BG0_LIN' ? ' ' : ' ';
  return `const vec3 ${name}${pad}= vec3(${fmt(value)}); // ${commentHex} ${name === 'BG0' ? 'editor background' : name === 'BG1' ? 'statusline / inactive pane / popup' : name === 'BG_DARK' ? 'dark surface anchor' : name === 'BG0_LIN' ? 'linear editor background' : 'linear statusline / inactive pane'}`;
}

function replaceBgLine(text, name, value, decimals, commentHex, comment) {
  const fmt = decimals === 5 ? fmtVec3 : fmtVec6;
  const re = new RegExp(`^const vec3 ${name}\\s*= vec3\\([^\\n]*\\);[^\\n]*$`, 'm');
  if (!re.test(text)) throw new Error(`background line ${name} not found`);
  return text.replace(re, `const vec3 ${name.padEnd(7)} = vec3(${fmt(value)}); // ${commentHex} ${comment}`);
}

function replaceBgConstants(text) {
  text = replaceBgLine(text, 'BG0', BG0, 5, BG_HEX.BG0, 'editor background');
  text = replaceBgLine(text, 'BG1', BG1, 5, BG_HEX.BG1, 'statusline / inactive pane / popup');
  text = replaceBgLine(text, 'BG_DARK', BGD, 5, BG_HEX.BG_DARK, 'dark surface anchor');
  text = replaceBgLine(text, 'BG0_LIN', lin(BG0), 6, BG_HEX.BG0, 'linear editor background');
  text = replaceBgLine(text, 'BG1_LIN', lin(BG1), 6, BG_HEX.BG1, 'linear statusline / inactive pane');
  return text;
}

function replaceTintedSurfs(text) {
  const count = TINTED.length;
  const rows = TINTED.map(([hex, name], i) => {
    const rgb = hex2rgb(hex).map(f5).join(', ');
    const comma = i === TINTED.length - 1 ? '' : ',';
    return `    vec3(${rgb})${comma} // ${hex} ${name}`;
  }).join('\n');
  const block = `const int NUM_TINTED_SURFS = ${count};\nconst vec3 TINTED_SURFS[${count}] = vec3[${count}](\n${rows}\n);`;
  const re = /const int NUM_TINTED_SURFS = \d+;\nconst vec3 TINTED_SURFS\[\d+\] = vec3\[\d+\]\(\n[\s\S]*?\n\);/;
  if (!re.test(text)) throw new Error('TINTED_SURFS block not found');
  return text.replace(re, block);
}

function findArray(text, name) {
  const m = text.match(new RegExp(`const (vec3|vec4|float) ${name}\\[(\\d+)\\] = \\1\\[\\d+\\]\\(\\n`));
  if (!m) return null;
  const start = m.index + m[0].length;
  const end = text.indexOf('\n);', start);
  if (end < 0) throw new Error(`array ${name} has no terminator`);
  return { m, start, end, type: m[1], size: Number(m[2]) };
}

function replaceArray(text, name, rows) {
  const a = findArray(text, name);
  if (!a) return text; // not present in this shader (e.g. TOK_HALO in vertical)
  if (a.size !== 17) throw new Error(`${name}: declared size ${a.size}, expected 17`);
  const body = rows.map((row, i) => {
    const comma = i === rows.length - 1 ? '' : ',';
    const commentIdx = row.indexOf(' //');
    if (commentIdx !== -1) return `    ${row.slice(0, commentIdx)}${comma}${row.slice(commentIdx)}`;
    return `    ${row}${comma}`;
  }).join('\n');
  return text.slice(0, a.start) + body + text.slice(a.end);
}

function tokParmRow() {
  const { tol, gain, sigma, moat } = TIER;
  const s = `(${sigma} * BLOOM_SCALE)`;
  return `vec4(${tol}, ${gain} / (TWO_PI * ${s} * ${s}), -0.5 / (${s} * ${s}), ${moat})`;
}

function tokHgainRow() {
  const { gain, sigma } = TIER;
  const s = `(${sigma} * BLOOM_SCALE)`;
  return `2.0 * (${gain} / (TWO_PI * ${s} * ${s})) * (${sigma} / 8.85)`;
}

function buildRows() {
  const rows = { TOK_HALO: [], TOK_PARM: [], TOK_HGAIN: [], DS0: [], DL0: [], DS1: [], DL1: [], DLIN0: [], DLIN1: [] };
  for (let k = 0; k < SLOT_SRC.length; k++) {
    const hex = SLOT_SRC[k];
    const S = hex2rgb(hex);
    const maxS = Math.max(...S);
    const halo = S.map(v => v / maxS);
    rows.TOK_HALO.push(`vec3(${halo.map(f5).join(', ')}) // slot ${k} ${hex}`);
    rows.TOK_PARM.push(`${tokParmRow()} // slot ${k} ${hex}`);
    rows.TOK_HGAIN.push(`${tokHgainRow()} // slot ${k} ${hex}`);
    rows.DS0.push(`vec4(${ray(S, BG0)}) // slot ${k} ${hex}`);
    rows.DL0.push(`vec4(${ray(sq(S), sq(BG0))}) // slot ${k} ${hex}`);
    rows.DS1.push(`vec4(${ray(S, BG1)}) // slot ${k} ${hex}`);
    rows.DL1.push(`vec4(${ray(sq(S), sq(BG1))}) // slot ${k} ${hex}`);
    rows.DLIN0.push(`vec4(${ray(lin(S), lin(BG0))}) // slot ${k} ${hex}`);
    rows.DLIN1.push(`vec4(${ray(lin(S), lin(BG1))}) // slot ${k} ${hex}`);
  }
  return rows;
}

function replaceCommentHexes(text) {
  const reps = [
    ['#141A28', '#1a1b26'],
    ['#1B2335', '#16161e'],
    ['#101520', '#15161e'],
    ['#E8EEF5', '#c0caf5'],
    ['#606870', '#414868'],
  ];
  for (const [from, to] of reps) text = text.split(from).join(to);
  return text;
}

function addHeader(text, pass) {
  const header = `// GENERATED. Do not edit by hand.
// Source: blade-runner-bloom-${pass}.glsl from alibi85/blade-runner.nvim.
// Generator: make-tokyonight-red.mjs in this folder. Re-run it after any change.
// Backgrounds are TokyoNight Night. All 17 source colours are red or orange,
// so nothing else in the palette blooms.
`;
  return header + text;
}

// --- assertion helpers (ported from glowcheck.mjs) -------------------------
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
  return [(d0[1] < d0[2]-0.010 && d0[0] > 0.12) ? 10 : 8, 17];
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

function assertOutput() {
  const tol = Number(TIER.tol);
  const required = ['#f7768e', '#ff899d', '#db4b4b', '#ff9e64'];

  for (const hex of required) {
    const col = hex2rgb(hex);
    const d0 = sub(col, BG0);
    const [k0, k1] = SECTORS(d0);
    const slotsInSector = [];
    for (let k = k0; k < k1; k++) slotsInSector.push(`${k}:${SLOT_SRC[k]}`);
    const matching = [];
    for (let k = k0; k < k1; k++) {
      if (SLOT_SRC[k].toLowerCase() === hex.toLowerCase()) matching.push(k);
    }
    if (matching.length === 0) {
      console.error(`ASSERTION FAILED: ${hex} landed in sector [${k0}, ${k1}) but no slot there holds that colour.`);
      console.error(`  sector slots: ${slotsInSector.join(', ')}`);
      process.exit(1);
    }
    // Check coverage via the BG0 ray of the first matching slot.
    const k = matching[0];
    const S = hex2rgb(SLOT_SRC[k]);
    const ds = [...sub(S, BG0), 1/dot(sub(S, BG0), sub(S, BG0))];
    const dl = [...sub(sq(S), sq(BG0)), 1/dot(sub(sq(S), sq(BG0)), sub(sq(S), sq(BG0)))];
    const colSq = sq(col);
    const d0Sq = sub(colSq, sq(BG0));
    const cov = matchRayAlg(d0, dot(d0, d0), d0Sq, dot(d0Sq, d0Sq), ds, dl, tol);
    if (cov <= 0.9) {
      console.error(`ASSERTION FAILED: ${hex} matched slot ${k} but coverage was ${cov.toFixed(4)} (expected > 0.9).`);
      console.error(`  sector [${k0}, ${k1}), slots: ${slotsInSector.join(', ')}`);
      process.exit(1);
    }
  }

  // 4. Gate colours survive the linear path.
  for (const [name, hex] of Object.entries(BG_HEX)) {
    const mx = Math.max(...lin(hex2rgb(hex)));
    if (mx > 0.04) {
      console.error(`ASSERTION FAILED: ${name} ${hex} has linear max ${mx.toFixed(5)} > 0.04 (would fail isBladeRunnerCanvasLin).`);
      process.exit(1);
    }
  }

  // 5. No tinted surface sits on a slot colour.
  const uniqueSlotColours = [...new Set(SLOT_SRC.map(s => s.toLowerCase()))];
  for (const [tHex, tName] of TINTED) {
    const tRgb = hex2rgb(tHex);
    for (const sHex of uniqueSlotColours) {
      const sRgb = hex2rgb(sHex);
      const maxDiff = Math.max(...tRgb.map((v, i) => Math.abs(v - sRgb[i])));
      if (maxDiff < 0.014) {
        console.error(`ASSERTION FAILED: tinted surface ${tHex} (${tName}) is within 0.014 of slot colour ${sHex} (max channel diff ${maxDiff.toFixed(5)}).`);
        process.exit(1);
      }
    }
  }
}

function generate(pass) {
  const srcName = `blade-runner-bloom-${pass}.glsl`;
  const outName = `tokyonight-red-bloom-${pass}.glsl`;
  const srcPath = path.join(HERE, srcName);
  const outPath = path.join(HERE, outName);
  let text = fs.readFileSync(srcPath, 'utf8');

  text = replaceBgConstants(text);
  text = replaceTintedSurfs(text);

  const rows = buildRows();
  const names = ['TOK_HALO','TOK_PARM','TOK_HGAIN','DS0','DL0','DS1','DL1','DLIN0','DLIN1'];
  for (const name of names) {
    text = replaceArray(text, name, rows[name]);
  }

  text = replaceCommentHexes(text);
  text = addHeader(text, pass);

  return { srcPath, outPath, outName, text };
}

function main() {
  const results = ['h', 'v'].map(generate);

  // Assert before writing anything.
  assertOutput();

  // Extra sanity: ensure we actually replaced the key markers.
  for (const r of results) {
    for (const old of ['#141A28', '#1B2335', '#101520']) {
      if (r.text.includes(old)) {
        console.error(`ASSERTION FAILED: ${r.outName} still contains ${old}`);
        process.exit(1);
      }
    }
    for (const name of ['TOK_PARM','DS0','DL0','DS1','DL1','DLIN0','DLIN1']) {
      const a = findArray(r.text, name);
      if (!a) { console.error(`ASSERTION FAILED: ${r.outName} missing ${name}`); process.exit(1); }
      if (a.size !== 17) { console.error(`ASSERTION FAILED: ${r.outName} ${name} size ${a.size}`); process.exit(1); }
    }
    // H also has TOK_HALO and TOK_HGAIN
    if (r.outName.includes('-h.glsl')) {
      for (const name of ['TOK_HALO','TOK_HGAIN']) {
        const a = findArray(r.text, name);
        if (!a || a.size !== 17) { console.error(`ASSERTION FAILED: ${r.outName} missing/bad ${name}`); process.exit(1); }
      }
    }
  }

  let changed = false;
  for (const r of results) {
    const existing = fs.existsSync(r.outPath) ? fs.readFileSync(r.outPath, 'utf8') : null;
    if (existing === r.text) {
      console.log(`${r.outName}: up to date`);
    } else {
      changed = true;
      if (CHECK) {
        console.log(`${r.outName}: WOULD CHANGE`);
      } else {
        fs.writeFileSync(r.outPath, r.text);
        console.log(`${r.outName}: wrote ${r.text.split('\n').length} lines`);
      }
    }
  }

  if (CHECK && changed) process.exit(1);
}

main();
