#!/usr/bin/env node
// Assert harness for the TokyoNight red bloom shader.
// Exits 0 when every check passes, 1 on any failure.

import fs from 'fs';
import os from 'os';
import path from 'path';
import { execFileSync } from 'child_process';
import { fileURLToPath } from 'url';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const H = path.join(HERE, 'tokyonight-red-bloom-h.glsl');
const V = path.join(HERE, 'tokyonight-red-bloom-v.glsl');
const BR_H = path.join(HERE, 'blade-runner-bloom-h.glsl');

const hex2rgb = h => [0,1,2].map(i => parseInt(h.slice(1+i*2,3+i*2),16)/255);
const srgb2lin = c => c <= 0.04045 ? c/12.92 : Math.pow((c+0.055)/1.055, 2.4);
const lin = a => a.map(srgb2lin);
const f5 = n => n.toFixed(5);
const f6 = n => n.toFixed(6);

let passes = 0;
let failures = 0;
function ok(name, cond, detail = '') {
  if (cond) { passes++; console.log(`PASS  ${name}`); }
  else { failures++; console.log(`FAIL  ${name}${detail ? ' :: ' + detail : ''}`); }
}

function runGlowcheck(shaderPath, args = []) {
  try {
    const out = execFileSync(process.execPath, [path.join(HERE, 'glowcheck.mjs'), ...args], {
      env: { ...process.env, GLOWCHECK_SHADER: shaderPath },
      encoding: 'utf8',
      stdio: ['pipe', 'pipe', 'pipe'],
    });
    return { ok: true, out, err: '' };
  } catch (e) {
    const out = ((e.stdout || '') + (e.stderr || '')).toString();
    return { ok: false, out, err: String(e.message || e), status: e.status };
  }
}

function parseResults(out) {
  const map = new Map();
  for (const line of out.split('\n')) {
    const m = line.match(/^(#[0-9A-Fa-f]{6})\s+(.*)$/);
    if (!m) continue;
    const hex = m[1].toUpperCase();
    const rest = m[2];
    if (rest.includes('GLOWS')) map.set(hex, { glow: true, line });
    else if (rest.includes('no glow')) map.set(hex, { glow: false, line });
    else map.set(hex, { glow: null, line });
  }
  return map;
}

function expectGlow(map, hex, name) {
  const h = hex.toUpperCase();
  const r = map.get(h);
  ok(name, !!r && r.glow === true, r ? r.line : `missing result for ${h}`);
}
function expectNoGlow(map, hex, name) {
  const h = hex.toUpperCase();
  const r = map.get(h);
  ok(name, !!r && r.glow === false, r ? r.line : `missing result for ${h}`);
}

function bgConst(text, name) {
  const m = text.match(new RegExp(`const vec3 ${name}\\s*= vec3\\(([-\\d.]+), ([-\\d.]+), ([-\\d.]+)\\)`));
  if (!m) return null;
  return m.slice(1,4).map(Number);
}

function vec3Array(text, name) {
  const m = text.match(new RegExp(`const vec3 ${name}\\[(\\d+)\\] = vec3\\[\\d+\\]\\(\\n([\\s\\S]*?)\\n\\);`));
  if (!m) return null;
  const rows = [...m[2].matchAll(/vec3\(\s*(-?[\d.]+),\s*(-?[\d.]+),\s*(-?[\d.]+)\s*\)/g)].map(r => r.slice(1,4).map(Number));
  return { declared: Number(m[1]), rows };
}

function vec4Array(text, name) {
  const m = text.match(new RegExp(`const vec4 ${name}\\[(\\d+)\\] = vec4\\[\\d+\\]\\(\\n([\\s\\S]*?)\\n\\);`));
  if (!m) return null;
  const rows = [...m[2].matchAll(/vec4\(\s*(-?[\d.]+),\s*(-?[\d.]+),\s*(-?[\d.]+),\s*(-?[\d.]+)\s*\)/g)].map(r => r.slice(1,5).map(Number));
  return { declared: Number(m[1]), rows };
}

function floatArray(text, name) {
  const m = text.match(new RegExp(`const float ${name}\\[(\\d+)\\] = float\\[\\d+\\]\\(\\n([\\s\\S]*?)\\n\\);`));
  if (!m) return null;
  const valueRows = m[2].split('\n').filter(l => l.trim().length > 0);
  return { declared: Number(m[1]), rows: valueRows };
}

function blendHex(fgHex, bgHex, t) {
  const fg = hex2rgb(fgHex), bg = hex2rgb(bgHex);
  const ch = fg.map((v, i) => Math.round(255 * (bg[i] + (v - bg[i]) * t)));
  return '#' + ch.map(v => Math.min(255, Math.max(0, v)).toString(16).padStart(2, '0')).join('').toUpperCase();
}

function near(a, b, tol) { return Math.max(...a.map((v, i) => Math.abs(v - b[i]))) < tol; }

// 1. Positive control.
{
  const r = runGlowcheck(BR_H, ['#F2245C']);
  ok('positive control: blade-runner glowcheck exits 0', r.ok, r.err || r.out);
  ok('positive control: prints controls ok', r.out.includes('controls ok'), r.out.split('\n')[0]);
  const map = parseResults(r.out);
  expectGlow(map, '#F2245C', 'positive control: #F2245C glows on Blade Runner shader');
}

// 2. Red glows.
{
  const colours = ['#f7768e', '#ff899d', '#db4b4b', '#ff9e64'];
  const r = runGlowcheck(H, colours);
  ok('tokyonight: glowcheck exits 0', r.ok, r.err || r.out);
  ok('tokyonight: prints controls ok', r.out.includes('controls ok'), r.out.split('\n').slice(0,2).join(' | '));
  const map = parseResults(r.out);
  for (const c of colours) expectGlow(map, c, `red glows: ${c}`);
}

// 3. Dimmed red glows.
{
  const reds = ['#f7768e', '#ff899d', '#db4b4b', '#ff9e64'];
  const fracs = [0.20, 0.35, 0.50];
  const bg = '#1a1b26';
  const tText = fs.readFileSync(H, 'utf8');
  const tinted = vec3Array(tText, 'TINTED_SURFS');
  const blends = [];
  for (const red of reds) {
    for (const f of fracs) {
      const hex = blendHex(red, bg, f);
      // Ensure no blend collides with a tinted surface.
      const rgb = hex2rgb(hex);
      let collision = null;
      for (const row of tinted.rows) {
        if (near(rgb, row, 0.014)) { collision = row; break; }
      }
      ok(`blend safe: ${red} @${f} -> ${hex} not a tinted surface`, !collision, collision ? `collides with tinted ${collision}` : '');
      blends.push({ hex, red, f });
    }
  }
  const r = runGlowcheck(H, blends.map(b => b.hex));
  ok('dimmed reds: glowcheck exits 0', r.ok, r.err || r.out);
  const map = parseResults(r.out);
  for (const b of blends) expectGlow(map, b.hex, `dimmed red glows: ${b.red} @${b.f} -> ${b.hex}`);
}

// 4. Other palette colours are silent.
{
  const colours = ['#7aa2f7', '#9ece6a', '#bb9af7', '#7dcfff', '#e0af68', '#c0caf5', '#a9b1d6', '#9fe044', '#faba4a', '#8db0ff', '#c7a9ff', '#a4daff'];
  const r = runGlowcheck(H, colours);
  const map = parseResults(r.out);
  for (const c of colours) expectNoGlow(map, c, `silent palette: ${c}`);
  ok('other palette colours: glowcheck exits 0', r.ok, r.err || r.out);
}

// 5. Backgrounds and panels are silent.
{
  const colours = ['#1a1b26', '#16161e', '#15161e', '#292e42', '#283457', '#24293b', '#4a272f', '#2d202a', '#2e2a2d', '#243e4a', '#394b70'];
  const r = runGlowcheck(H, colours);
  const map = parseResults(r.out);
  for (const c of colours) expectNoGlow(map, c, `silent surface: ${c}`);
  ok('backgrounds/panels: glowcheck exits 0', r.ok, r.err || r.out);
}

// 6. Structural check.
{
  for (const [label, file] of [['h', H], ['v', V]]) {
    const text = fs.readFileSync(file, 'utf8');
    const names = label === 'h'
      ? ['TOK_HALO','TOK_PARM','TOK_HGAIN','DS0','DL0','DS1','DL1','DLIN0','DLIN1']
      : ['TOK_PARM','DS0','DL0','DS1','DL1','DLIN0','DLIN1'];
    for (const name of names) {
      if (name === 'TOK_HGAIN') {
        const a = floatArray(text, name);
        ok(`${label}: ${name} exists`, !!a, 'not found');
        if (a) {
          ok(`${label}: ${name} declares 17`, a.declared === 17, `declared ${a.declared}`);
          ok(`${label}: ${name} has 17 rows`, a.rows.length === 17, `rows ${a.rows.length}`);
        }
      } else if (name === 'TOK_HALO') {
        const a = vec3Array(text, name);
        ok(`${label}: ${name} exists`, !!a, 'not found');
        if (a) {
          ok(`${label}: ${name} declares 17`, a.declared === 17, `declared ${a.declared}`);
          ok(`${label}: ${name} has 17 rows`, a.rows.length === 17, `rows ${a.rows.length}`);
        }
      } else if (name === 'TOK_PARM') {
        const m = text.match(new RegExp(`const vec4 ${name}\\[(\\d+)\\] = vec4\\[\\d+\\]\\(\\n([\\s\\S]*?)\\n\\);`));
        ok(`${label}: ${name} exists`, !!m, 'not found');
        if (m) {
          const declared = Number(m[1]);
          const rows = m[2].split('\n').filter(l => l.trim().length > 0);
          ok(`${label}: ${name} declares 17`, declared === 17, `declared ${declared}`);
          ok(`${label}: ${name} has 17 rows`, rows.length === 17, `rows ${rows.length}`);
        }
      } else {
        const a = vec4Array(text, name);
        ok(`${label}: ${name} exists`, !!a, 'not found');
        if (a) {
          ok(`${label}: ${name} declares 17`, a.declared === 17, `declared ${a.declared}`);
          ok(`${label}: ${name} has 17 rows`, a.rows.length === 17, `rows ${a.rows.length}`);
        }
      }
    }
    for (const old of ['#141A28', '#1B2335', '#101520']) {
      ok(`${label}: does not contain ${old}`, !text.includes(old));
    }

    // BG constants match re-derived values
    const expected = {
      BG0: { hex: '#1a1b26', dec: 5 },
      BG1: { hex: '#16161e', dec: 5 },
      BG_DARK: { hex: '#15161e', dec: 5 },
      BG0_LIN: { hex: '#1a1b26', dec: 6, lin: true },
      BG1_LIN: { hex: '#16161e', dec: 6, lin: true },
    };
    for (const [name, spec] of Object.entries(expected)) {
      const actual = bgConst(text, name);
      ok(`${label}: ${name} exists`, !!actual, 'not found');
      if (actual) {
        const want = spec.lin ? lin(hex2rgb(spec.hex)) : hex2rgb(spec.hex);
        for (let i = 0; i < 3; i++) {
          ok(`${label}: ${name}[${i}] matches`, Math.abs(actual[i] - want[i]) <= 1e-5, `actual=${actual[i]} want=${want[i]}`);
        }
      }
    }

    // Linear maxima at or below 0.04
    for (const name of ['BG0', 'BG1', 'BG_DARK']) {
      const actual = bgConst(text, name);
      if (actual) {
        const mx = Math.max(...lin(actual));
        ok(`${label}: ${name} linear max <= 0.04`, mx <= 0.04, `max=${mx.toFixed(6)}`);
      }
    }
  }
}

// 7. Blade Runner is untouched.
{
  try {
    const out = execFileSync('git', ['status', '--porcelain', '--',
      '.config/ghostty/shaders/blade-runner-bloom-h.glsl',
      '.config/ghostty/shaders/blade-runner-bloom-v.glsl',
      '.config/ghostty/shaders/apply-local-changes.mjs'], { cwd: path.join(HERE, '..', '..', '..'), encoding: 'utf8' });
    ok('blade-runner files: git status clean', out.trim() === '', out.trim());
  } catch (e) {
    ok('blade-runner files: git status clean', false, String(e.message || e));
  }
  try {
    const out = execFileSync(process.execPath, [path.join(HERE, 'apply-local-changes.mjs'), '--check'], {
      cwd: HERE,
      encoding: 'utf8',
      stdio: ['pipe', 'pipe', 'pipe'],
    });
    const ok1 = out.includes('already up to date');
    const count = (out.match(/already up to date/g) || []).length;
    ok('apply-local-changes --check exits 0 and reports up to date', ok1 && count >= 2, `matches=${count}`);
  } catch (e) {
    const out = ((e.stdout || '') + (e.stderr || '')).toString();
    ok('apply-local-changes --check exits 0 and reports up to date', false, out || String(e.message || e));
  }
}

// 8. Compile check.
{
  function wrapShader(srcText) {
    return `#version 450
layout(location=0) uniform vec2 iResolution;
layout(location=1) uniform float iTime;
layout(location=2) uniform float iTimeDelta;
layout(location=3) uniform int iFrame;
layout(location=4) uniform float iFrameRate;
layout(location=5) uniform vec4 iMouse;
layout(binding=0) uniform sampler2D iChannel0;
layout(location=0) out vec4 fragColor_out;
${srcText}
void main() {
    vec4 c = vec4(0.0);
    mainImage(c, gl_FragCoord.xy);
    fragColor_out = c;
}
`;
  }

  function compileShader(filePath, label) {
    const srcText = fs.readFileSync(filePath, 'utf8');
    const tmpDir = fs.mkdtempSync(path.join(os.tmpdir(), 'shader-'));
    const tmpFile = path.join(tmpDir, `${path.basename(filePath, '.glsl')}.wrapped.frag`);
    fs.writeFileSync(tmpFile, wrapShader(srcText));
    try {
      const out = execFileSync('nix', ['run', 'nixpkgs#glslang', '--', '-S', 'frag', '--target-env', 'opengl', tmpFile], {
        encoding: 'utf8',
        stdio: ['pipe', 'pipe', 'pipe'],
        cwd: tmpDir,
      });
      ok(`${label}: glslang compile exits 0`, true);
      return { exitCode: 0, out };
    } catch (e) {
      const out = ((e.stdout || '') + (e.stderr || '')).toString();
      const err = ((e.stderr || '')).toString();
      if (e.code === 'ENOENT') {
        ok(`${label}: glslang compiler available`, false, 'nix/glslang not found (compiler unavailable)');
        return { exitCode: 127, out: out || String(e.message || e), unavailable: true };
      }
      // If nix ran but glslang was not usable, detect common "command not found" / unavailable cases.
      const combined = out + String(e.message || '');
      if (!e.status && e.status !== 0) {
        ok(`${label}: glslang compiler available`, false, `compiler unavailable: ${combined.trim().slice(0, 200)}`);
        return { exitCode: 127, out: combined, unavailable: true };
      }
      ok(`${label}: glslang compile exits 0`, false, `exit=${e.status}\n${combined.trim().slice(-800)}`);
      return { exitCode: e.status, out: combined };
    } finally {
      try { fs.rmSync(tmpDir, { recursive: true, force: true }); } catch {}
    }
  }

  // Fail loudly if compiler is unavailable.
  const probeDir = fs.mkdtempSync(path.join(os.tmpdir(), 'shader-probe-'));
  const probeFile = path.join(probeDir, 'probe.frag');
  fs.writeFileSync(probeFile, '#version 450\nlayout(location=0) out vec4 outColor;\nvoid main(){outColor=vec4(1.0);}\n');
  let compilerAvailable = false;
  try {
    execFileSync('nix', ['run', 'nixpkgs#glslang', '--', '-S', 'frag', '--target-env', 'opengl', probeFile], {
      encoding: 'utf8',
      stdio: ['pipe', 'pipe', 'pipe'],
      cwd: probeDir,
    });
    compilerAvailable = true;
  } catch (e) {
    const combined = (((e.stdout || '') + (e.stderr || ''))).toString() + String(e.message || '');
    if (e.code === 'ENOENT' || (!e.status && e.status !== 0)) {
      ok('compile check: glslang compiler available', false, `compiler unavailable: ${combined.trim().slice(0, 200)}`);
    } else {
      // Compiler ran but probe failed - that is unexpected, treat as unavailable/broken.
      ok('compile check: glslang compiler available', false, `compiler probe failed (exit=${e.status}): ${combined.trim().slice(0, 200)}`);
    }
  } finally {
    try { fs.rmSync(probeDir, { recursive: true, force: true }); } catch {}
  }

  if (compilerAvailable) {
    compileShader(H, 'compile: tokyonight-red-bloom-h.glsl');
    compileShader(V, 'compile: tokyonight-red-bloom-v.glsl');
  } else {
    ok('compile: tokyonight-red-bloom-h.glsl', false, 'skipped because compiler is unavailable');
    ok('compile: tokyonight-red-bloom-v.glsl', false, 'skipped because compiler is unavailable');
  }
}

console.log('');
console.log(`${passes} passed, ${failures} failed`);
process.exit(failures ? 1 : 0);
