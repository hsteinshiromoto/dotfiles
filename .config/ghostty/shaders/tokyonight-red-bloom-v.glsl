// GENERATED. Do not edit by hand.
// Source: blade-runner-bloom-v.glsl from alibi85/blade-runner.nvim.
// Generator: make-tokyonight-red.mjs in this folder. Re-run it after any change.
// Backgrounds are TokyoNight Night. All 17 source colours are red or orange,
// so nothing else in the palette blooms.
// Blade Runner 2019 — Ghostty Neon Bloom Shader (Pass 2 of 2: Vertical + Moat + Composite)
//
// Paired with blade-runner-bloom-h.glsl for locked 120+ FPS separable bloom:
//   custom-shader = shaders/blade-runner-bloom-h.glsl
//   custom-shader = shaders/blade-runner-bloom-v.glsl
//   custom-shader-animation = false
//
// Integrates packed 2x2 alpha tiles vertically via 4-way quad-cooperative
// textureGather(..., 3) (max 6 fetches/lane @ 2x with precomputed Gaussian
// weights and zero classifyPixel calls in the outer blur), skips the moat on
// rows with no nearby glowing strokes, applies a symmetric 8-tap inner bilinear
// moat around glowing glyphs so letterforms stay razor sharp, and restores alpha = 1.0.
//
// Requires opaque Ghostty background (background-opacity = 1) and, on macOS,
// window-colorspace = display-p3 (default srgb remaps #1a1b26 in Display P3).
//
// Tuning:
//   BLOOM_SCALE = 1.0  for 2x Retina / HiDPI displays (default)
//   BLOOM_SCALE = 0.5  for 1x standard-DPI displays (match in both -h and -v)

#define BLOOM_SCALE 1.0

const float TWO_PI = 6.28318530718;

// BEGIN GENERATED PALETTE — do not edit by hand; run scripts/build.lua
// Primary Blade Runner canvas surfaces (used for strict theme-locking)
const vec3 BG0     = vec3(0.10196, 0.10588, 0.14902); // #1a1b26 editor background
const vec3 BG1     = vec3(0.08627, 0.08627, 0.11765); // #16161e statusline / inactive pane / popup
const vec3 BG_DARK = vec3(0.08235, 0.08627, 0.11765); // #15161e dark surface anchor
const vec3 BG0_LIN = vec3(0.010330, 0.010960, 0.019382); // #1a1b26 linear editor background
const vec3 BG1_LIN = vec3(0.008023, 0.008023, 0.012983); // #16161e linear statusline / inactive pane
const vec3 BG0_SQ  = BG0 * BG0;
const vec3 BG1_SQ  = BG1 * BG1;

// Tinted Blade Runner surfaces (excluded from glyph classification)
const int NUM_TINTED_SURFS = 10;
const vec3 TINTED_SURFS[10] = vec3[10](
    vec3(0.16078, 0.18039, 0.25882), // #292e42 CursorLine
    vec3(0.15686, 0.20392, 0.34118), // #283457 Visual / Ghostty selection-background
    vec3(0.29020, 0.15294, 0.18431), // #4a272f DiffDelete
    vec3(0.14118, 0.24314, 0.29020), // #243e4a DiffAdd
    vec3(0.22353, 0.29412, 0.43922), // #394b70 DiffText
    vec3(0.17647, 0.12549, 0.16471), // #2d202a DiagnosticVirtualTextError
    vec3(0.18039, 0.16471, 0.17647), // #2e2a2d DiagnosticVirtualTextWarn
    vec3(0.23922, 0.34902, 0.63137), // #3d59a1 Search
    vec3(0.08235, 0.08627, 0.11765), // #15161e ColorColumn / ANSI black; also BG_DARK
    vec3(0.14118, 0.16078, 0.23137) // #24293b tmux status segment / lualine panel
);

// Per-token bloom params: x=tol, y=gain/(2*pi*s^2), z=-0.5/s^2, w=moatK (folded at compile time)
const vec4 TOK_PARM[17] = vec4[17](
    vec4(0.048, 1.21 / (TWO_PI * (9.18 * BLOOM_SCALE) * (9.18 * BLOOM_SCALE)), -0.5 / ((9.18 * BLOOM_SCALE) * (9.18 * BLOOM_SCALE)), 2.78), // slot 0 #f7768e
    vec4(0.048, 1.21 / (TWO_PI * (9.18 * BLOOM_SCALE) * (9.18 * BLOOM_SCALE)), -0.5 / ((9.18 * BLOOM_SCALE) * (9.18 * BLOOM_SCALE)), 2.78), // slot 1 #f7768e
    vec4(0.048, 1.21 / (TWO_PI * (9.18 * BLOOM_SCALE) * (9.18 * BLOOM_SCALE)), -0.5 / ((9.18 * BLOOM_SCALE) * (9.18 * BLOOM_SCALE)), 2.78), // slot 2 #f7768e
    vec4(0.048, 1.21 / (TWO_PI * (9.18 * BLOOM_SCALE) * (9.18 * BLOOM_SCALE)), -0.5 / ((9.18 * BLOOM_SCALE) * (9.18 * BLOOM_SCALE)), 2.78), // slot 3 #f7768e
    vec4(0.048, 1.21 / (TWO_PI * (9.18 * BLOOM_SCALE) * (9.18 * BLOOM_SCALE)), -0.5 / ((9.18 * BLOOM_SCALE) * (9.18 * BLOOM_SCALE)), 2.78), // slot 4 #f7768e
    vec4(0.048, 1.21 / (TWO_PI * (9.18 * BLOOM_SCALE) * (9.18 * BLOOM_SCALE)), -0.5 / ((9.18 * BLOOM_SCALE) * (9.18 * BLOOM_SCALE)), 2.78), // slot 5 #ff9e64
    vec4(0.048, 1.21 / (TWO_PI * (9.18 * BLOOM_SCALE) * (9.18 * BLOOM_SCALE)), -0.5 / ((9.18 * BLOOM_SCALE) * (9.18 * BLOOM_SCALE)), 2.78), // slot 6 #ff9e64
    vec4(0.048, 1.21 / (TWO_PI * (9.18 * BLOOM_SCALE) * (9.18 * BLOOM_SCALE)), -0.5 / ((9.18 * BLOOM_SCALE) * (9.18 * BLOOM_SCALE)), 2.78), // slot 7 #ff9e64
    vec4(0.048, 1.21 / (TWO_PI * (9.18 * BLOOM_SCALE) * (9.18 * BLOOM_SCALE)), -0.5 / ((9.18 * BLOOM_SCALE) * (9.18 * BLOOM_SCALE)), 2.78), // slot 8 #db4b4b
    vec4(0.048, 1.21 / (TWO_PI * (9.18 * BLOOM_SCALE) * (9.18 * BLOOM_SCALE)), -0.5 / ((9.18 * BLOOM_SCALE) * (9.18 * BLOOM_SCALE)), 2.78), // slot 9 #db4b4b
    vec4(0.048, 1.21 / (TWO_PI * (9.18 * BLOOM_SCALE) * (9.18 * BLOOM_SCALE)), -0.5 / ((9.18 * BLOOM_SCALE) * (9.18 * BLOOM_SCALE)), 2.78), // slot 10 #f7768e
    vec4(0.048, 1.21 / (TWO_PI * (9.18 * BLOOM_SCALE) * (9.18 * BLOOM_SCALE)), -0.5 / ((9.18 * BLOOM_SCALE) * (9.18 * BLOOM_SCALE)), 2.78), // slot 11 #ff899d
    vec4(0.048, 1.21 / (TWO_PI * (9.18 * BLOOM_SCALE) * (9.18 * BLOOM_SCALE)), -0.5 / ((9.18 * BLOOM_SCALE) * (9.18 * BLOOM_SCALE)), 2.78), // slot 12 #f7768e
    vec4(0.048, 1.21 / (TWO_PI * (9.18 * BLOOM_SCALE) * (9.18 * BLOOM_SCALE)), -0.5 / ((9.18 * BLOOM_SCALE) * (9.18 * BLOOM_SCALE)), 2.78), // slot 13 #ff899d
    vec4(0.048, 1.21 / (TWO_PI * (9.18 * BLOOM_SCALE) * (9.18 * BLOOM_SCALE)), -0.5 / ((9.18 * BLOOM_SCALE) * (9.18 * BLOOM_SCALE)), 2.78), // slot 14 #f7768e
    vec4(0.048, 1.21 / (TWO_PI * (9.18 * BLOOM_SCALE) * (9.18 * BLOOM_SCALE)), -0.5 / ((9.18 * BLOOM_SCALE) * (9.18 * BLOOM_SCALE)), 2.78), // slot 15 #ff899d
    vec4(0.048, 1.21 / (TWO_PI * (9.18 * BLOOM_SCALE) * (9.18 * BLOOM_SCALE)), -0.5 / ((9.18 * BLOOM_SCALE) * (9.18 * BLOOM_SCALE)), 2.78) // slot 16 #f7768e
);

// Precomputed ray vectors (tgt - bg) and inverse squared length (zero runtime divisions)
const vec4 DS0[17] = vec4[17](
    vec4(0.866667, 0.356863, 0.407843, 0.957123), // slot 0 #f7768e
    vec4(0.866667, 0.356863, 0.407843, 0.957123), // slot 1 #f7768e
    vec4(0.866667, 0.356863, 0.407843, 0.957123), // slot 2 #f7768e
    vec4(0.866667, 0.356863, 0.407843, 0.957123), // slot 3 #f7768e
    vec4(0.866667, 0.356863, 0.407843, 0.957123), // slot 4 #f7768e
    vec4(0.898039, 0.513725, 0.243137, 0.885344), // slot 5 #ff9e64
    vec4(0.898039, 0.513725, 0.243137, 0.885344), // slot 6 #ff9e64
    vec4(0.898039, 0.513725, 0.243137, 0.885344), // slot 7 #ff9e64
    vec4(0.756863, 0.188235, 0.145098, 1.588999), // slot 8 #db4b4b
    vec4(0.756863, 0.188235, 0.145098, 1.588999), // slot 9 #db4b4b
    vec4(0.866667, 0.356863, 0.407843, 0.957123), // slot 10 #f7768e
    vec4(0.898039, 0.431373, 0.466667, 0.826218), // slot 11 #ff899d
    vec4(0.866667, 0.356863, 0.407843, 0.957123), // slot 12 #f7768e
    vec4(0.898039, 0.431373, 0.466667, 0.826218), // slot 13 #ff899d
    vec4(0.866667, 0.356863, 0.407843, 0.957123), // slot 14 #f7768e
    vec4(0.898039, 0.431373, 0.466667, 0.826218), // slot 15 #ff899d
    vec4(0.866667, 0.356863, 0.407843, 0.957123) // slot 16 #f7768e
);
const vec4 DL0[17] = vec4[17](
    vec4(0.927843, 0.202922, 0.287889, 1.015280), // slot 0 #f7768e
    vec4(0.927843, 0.202922, 0.287889, 1.015280), // slot 1 #f7768e
    vec4(0.927843, 0.202922, 0.287889, 1.015280), // slot 2 #f7768e
    vec4(0.927843, 0.202922, 0.287889, 1.015280), // slot 3 #f7768e
    vec4(0.927843, 0.202922, 0.287889, 1.015280), // slot 4 #f7768e
    vec4(0.989604, 0.372703, 0.131580, 0.880641), // slot 5 #ff9e64
    vec4(0.989604, 0.372703, 0.131580, 0.880641), // slot 6 #ff9e64
    vec4(0.989604, 0.372703, 0.131580, 0.880641), // slot 7 #ff9e64
    vec4(0.727182, 0.075294, 0.064298, 1.856676), // slot 8 #db4b4b
    vec4(0.727182, 0.075294, 0.064298, 1.856676), // slot 9 #db4b4b
    vec4(0.927843, 0.202922, 0.287889, 1.015280), // slot 10 #f7768e
    vec4(0.989604, 0.277432, 0.356863, 0.844855), // slot 11 #ff899d
    vec4(0.927843, 0.202922, 0.287889, 1.015280), // slot 12 #f7768e
    vec4(0.989604, 0.277432, 0.356863, 0.844855), // slot 13 #ff899d
    vec4(0.927843, 0.202922, 0.287889, 1.015280), // slot 14 #f7768e
    vec4(0.989604, 0.277432, 0.356863, 0.844855), // slot 15 #ff899d
    vec4(0.927843, 0.202922, 0.287889, 1.015280) // slot 16 #f7768e
);
const vec4 DS1[17] = vec4[17](
    vec4(0.882353, 0.376471, 0.439216, 0.898321), // slot 0 #f7768e
    vec4(0.882353, 0.376471, 0.439216, 0.898321), // slot 1 #f7768e
    vec4(0.882353, 0.376471, 0.439216, 0.898321), // slot 2 #f7768e
    vec4(0.882353, 0.376471, 0.439216, 0.898321), // slot 3 #f7768e
    vec4(0.882353, 0.376471, 0.439216, 0.898321), // slot 4 #f7768e
    vec4(0.913725, 0.533333, 0.274510, 0.837034), // slot 5 #ff9e64
    vec4(0.913725, 0.533333, 0.274510, 0.837034), // slot 6 #ff9e64
    vec4(0.913725, 0.533333, 0.274510, 0.837034), // slot 7 #ff9e64
    vec4(0.772549, 0.207843, 0.176471, 1.489930), // slot 8 #db4b4b
    vec4(0.772549, 0.207843, 0.176471, 1.489930), // slot 9 #db4b4b
    vec4(0.882353, 0.376471, 0.439216, 0.898321), // slot 10 #f7768e
    vec4(0.913725, 0.450980, 0.498039, 0.777411), // slot 11 #ff899d
    vec4(0.882353, 0.376471, 0.439216, 0.898321), // slot 12 #f7768e
    vec4(0.913725, 0.450980, 0.498039, 0.777411), // slot 13 #ff899d
    vec4(0.882353, 0.376471, 0.439216, 0.898321), // slot 14 #f7768e
    vec4(0.913725, 0.450980, 0.498039, 0.777411), // slot 15 #ff899d
    vec4(0.882353, 0.376471, 0.439216, 0.898321) // slot 16 #f7768e
);
const vec4 DL1[17] = vec4[17](
    vec4(0.930796, 0.206690, 0.296255, 1.003141), // slot 0 #f7768e
    vec4(0.930796, 0.206690, 0.296255, 1.003141), // slot 1 #f7768e
    vec4(0.930796, 0.206690, 0.296255, 1.003141), // slot 2 #f7768e
    vec4(0.930796, 0.206690, 0.296255, 1.003141), // slot 3 #f7768e
    vec4(0.930796, 0.206690, 0.296255, 1.003141), // slot 4 #f7768e
    vec4(0.992557, 0.376471, 0.139946, 0.872232), // slot 5 #ff9e64
    vec4(0.992557, 0.376471, 0.139946, 0.872232), // slot 6 #ff9e64
    vec4(0.992557, 0.376471, 0.139946, 0.872232), // slot 7 #ff9e64
    vec4(0.730135, 0.079062, 0.072664, 1.836118), // slot 8 #db4b4b
    vec4(0.730135, 0.079062, 0.072664, 1.836118), // slot 9 #db4b4b
    vec4(0.930796, 0.206690, 0.296255, 1.003141), // slot 10 #f7768e
    vec4(0.992557, 0.281200, 0.365229, 0.834980), // slot 11 #ff899d
    vec4(0.930796, 0.206690, 0.296255, 1.003141), // slot 12 #f7768e
    vec4(0.992557, 0.281200, 0.365229, 0.834980), // slot 13 #ff899d
    vec4(0.930796, 0.206690, 0.296255, 1.003141), // slot 14 #f7768e
    vec4(0.992557, 0.281200, 0.365229, 0.834980), // slot 15 #ff899d
    vec4(0.930796, 0.206690, 0.296255, 1.003141) // slot 16 #f7768e
);
const vec4 DLIN0[17] = vec4[17](
    vec4(0.919781, 0.170204, 0.251115, 1.066069), // slot 0 #f7768e
    vec4(0.919781, 0.170204, 0.251115, 1.066069), // slot 1 #f7768e
    vec4(0.919781, 0.170204, 0.251115, 1.066069), // slot 2 #f7768e
    vec4(0.919781, 0.170204, 0.251115, 1.066069), // slot 3 #f7768e
    vec4(0.919781, 0.170204, 0.251115, 1.066069), // slot 4 #f7768e
    vec4(0.989670, 0.330954, 0.108055, 0.908551), // slot 5 #ff9e64
    vec4(0.989670, 0.330954, 0.108055, 0.908551), // slot 6 #ff9e64
    vec4(0.989670, 0.330954, 0.108055, 0.908551), // slot 7 #ff9e64
    vec4(0.698046, 0.059400, 0.050978, 2.026773), // slot 8 #db4b4b
    vec4(0.698046, 0.059400, 0.050978, 2.026773), // slot 9 #db4b4b
    vec4(0.919781, 0.170204, 0.251115, 1.066069), // slot 10 #f7768e
    vec4(0.989670, 0.239198, 0.317781, 0.879007), // slot 11 #ff899d
    vec4(0.919781, 0.170204, 0.251115, 1.066069), // slot 12 #f7768e
    vec4(0.989670, 0.239198, 0.317781, 0.879007), // slot 13 #ff899d
    vec4(0.919781, 0.170204, 0.251115, 1.066069), // slot 14 #f7768e
    vec4(0.989670, 0.239198, 0.317781, 0.879007), // slot 15 #ff899d
    vec4(0.919781, 0.170204, 0.251115, 1.066069) // slot 16 #f7768e
);
const vec4 DLIN1[17] = vec4[17](
    vec4(0.922088, 0.173141, 0.257515, 1.056482), // slot 0 #f7768e
    vec4(0.922088, 0.173141, 0.257515, 1.056482), // slot 1 #f7768e
    vec4(0.922088, 0.173141, 0.257515, 1.056482), // slot 2 #f7768e
    vec4(0.922088, 0.173141, 0.257515, 1.056482), // slot 3 #f7768e
    vec4(0.922088, 0.173141, 0.257515, 1.056482), // slot 4 #f7768e
    vec4(0.991977, 0.333891, 0.114455, 0.902038), // slot 5 #ff9e64
    vec4(0.991977, 0.333891, 0.114455, 0.902038), // slot 6 #ff9e64
    vec4(0.991977, 0.333891, 0.114455, 0.902038), // slot 7 #ff9e64
    vec4(0.700353, 0.062337, 0.057377, 2.009357), // slot 8 #db4b4b
    vec4(0.700353, 0.062337, 0.057377, 2.009357), // slot 9 #db4b4b
    vec4(0.922088, 0.173141, 0.257515, 1.056482), // slot 10 #f7768e
    vec4(0.991977, 0.242135, 0.324181, 0.871277), // slot 11 #ff899d
    vec4(0.922088, 0.173141, 0.257515, 1.056482), // slot 12 #f7768e
    vec4(0.991977, 0.242135, 0.324181, 0.871277), // slot 13 #ff899d
    vec4(0.922088, 0.173141, 0.257515, 1.056482), // slot 14 #f7768e
    vec4(0.991977, 0.242135, 0.324181, 0.871277), // slot 15 #ff899d
    vec4(0.922088, 0.173141, 0.257515, 1.056482) // slot 16 #f7768e
);
// END GENERATED PALETTE

bool nearColor(vec3 a, vec3 b, float tol) {
    vec3 d = abs(a - b);
    return max(d.r, max(d.g, d.b)) < tol;
}

// Zero-pow IEC 61966-2-1 sRGB <-> linear (0/255 quantized byte error across all 256 levels)
vec3 linearToSrgb(vec3 c) {
    vec3 cl = clamp(c, 0.0, 1.0);
    vec3 s1 = sqrt(cl);
    vec3 s2 = sqrt(s1);
    vec3 s3 = sqrt(s2);
    vec3 hi = -0.0012559 + 0.6480199 * s1 + 0.7027361 * s2 - 0.3303434 * s3 - 0.0191994 * cl;
    return mix(cl * 12.92, hi, step(vec3(0.0031308), cl));
}

vec3 srgbToLinear(vec3 c) {
    vec3 cs = clamp(c, 0.0, 1.0);
    vec3 c2 = cs * cs;
    vec3 hi = 0.0007323 + 0.0411910 * cs + 0.3112810 * c2 + 0.6576056 * c2 * sqrt(cs) - 0.0107855 * c2 * cs;
    return mix(cs / 12.92, hi, step(vec3(0.04045), cs));
}

bool isBladeRunnerCanvas(vec3 c) {
    if (nearColor(c, BG0, 0.00025)) return true;
    return nearColor(c, BG1, 0.00025) || nearColor(c, BG_DARK, 0.00025);
}

bool isBladeRunnerCanvasLin(vec3 c) {
    if (max(c.r, max(c.g, c.b)) > 0.04) return false;
    vec3 s = linearToSrgb(c);
    if (nearColor(s, BG0, 0.0018)) return true;
    return nearColor(s, BG1, 0.0018) || nearColor(s, BG_DARK, 0.0018);
}

bool isBladeRunnerBg(vec3 c) {
    if (nearColor(c, BG0, 0.012)) return true;
    if (nearColor(c, BG1, 0.014)) return true;
    if (nearColor(c, BG_DARK, 0.012)) return true;
    if (max(c.r, max(c.g, c.b)) > 0.60) return false;
    for (int i = 0; i < NUM_TINTED_SURFS; i++) {
        if (nearColor(c, TINTED_SURFS[i], 0.020)) return true;
    }
    return false;
}

// Fast algebraic dual-ray match against sRGB and gamma-2.0 linear blends (zero runtime divisions).
float matchRayAlg(vec3 dCol, float dLen2, vec3 dColSq, float dSqLen2, vec4 ds, vec4 dl, float tol, bool useLinRay) {
    float tol2 = tol * tol;
    float best2 = tol2;
    float bestCov = 0.0;

    float dps = dot(dCol, ds.xyz);
    float ts = dps * ds.w;
    if (ts > 0.03 && ts < 1.05) {
        float tc = min(ts, 1.0);
        float vv = (ts <= 1.0) ? max(dLen2 - ts * dps, 0.0) : dot(dCol - ds.xyz, dCol - ds.xyz);
        float dm = max(ts, 0.12);
        float dm2 = dm * dm;
        if (vv < best2 * dm2) {
            best2 = vv / dm2;
            bestCov = tc;
            if (best2 <= tol2 * 0.3025) return bestCov;
        }
    }

    if (useLinRay) {
        float dpl = dot(dColSq, dl.xyz);
        float tl = dpl * dl.w;
        if (tl > 0.02 && tl < 1.05) {
            float tc = min(tl, 1.0);
            float vv = (tl <= 1.0) ? max(dSqLen2 - tl * dpl, 0.0) : dot(dColSq - dl.xyz, dColSq - dl.xyz);
            float dm = max(tl, 0.10);
            float dm2 = dm * dm;
            if (vv < best2 * dm2) {
                best2 = vv / dm2;
                bestCov = sqrt(tc);
            }
        }
    }

    if (best2 >= tol2) return 0.0;
    return (1.0 - smoothstep(tol * 0.55, tol, sqrt(best2))) * bestCov;
}

int classifyPixel(vec3 col, bool useLinRay, out float outCov, out bool outBg1) {
    outCov = 0.0;
    outBg1 = false;

    vec3 d0 = col - BG0;
    float mx = max(d0.r, max(d0.g, d0.b));
    if (mx < 0.025) return -1;
    float mn = min(d0.r, min(d0.g, d0.b));
    if ((mx - mn) < 0.18 * mx) return -1;

    if (nearColor(col, BG1, 0.014)) return -1;
    if (max(col.r, max(col.g, col.b)) <= 0.60) {
        for (int i = 0; i < NUM_TINTED_SURFS; i++) {
            if (nearColor(col, TINTED_SURFS[i], 0.014)) return -1;
        }
    }

    int k0, k1;
    if (d0.b > d0.r && d0.b > d0.g) {
        k0 = (d0.b > d0.g + 0.018 && d0.b > 0.08) ? 3 : 2;
        k1 = 5;
    } else if (d0.g >= d0.r - 0.015) {
        bool pureTeal = (d0.g > d0.r + 0.015 && d0.r < 0.65 * d0.g);
        k0 = 0;
        k1 = pureTeal ? 3 : 6;
    } else if (d0.g > d0.b + 0.01) {
        if (d0.r > 0.18 && d0.g > 0.56 * d0.r)      { k0 = 5; k1 = 8; }
        else if (d0.r > 0.18 && d0.g < 0.50 * d0.r) { k0 = 8; k1 = 10; }
        else                                         { k0 = 5; k1 = 10; }
    } else {
        k0 = (d0.g < d0.b - 0.010 && d0.r > 0.12) ? 10 : 8;
        k1 = 17;
    }

    vec3 colSq = useLinRay ? (col * col) : vec3(0.0);
    vec3 d0Sq = useLinRay ? (colSq - BG0_SQ) : vec3(0.0);
    float d0Len2 = dot(d0, d0);
    float d0SqLen2 = useLinRay ? dot(d0Sq, d0Sq) : 0.0;

    int bestIdx = -1;
    float bestCov = 0.0;
    for (int k = k0; k < k1; k++) {
        float m = matchRayAlg(d0, d0Len2, d0Sq, d0SqLen2, DS0[k], DL0[k], TOK_PARM[k].x, useLinRay);
        if (m > bestCov) {
            bestCov = m;
            bestIdx = k;
            if (m > 0.40) { outCov = bestCov; return bestIdx; }
        }
    }
    vec3 d1 = col - BG1;
    if (max(d1.r, max(d1.g, d1.b)) >= 0.020) {
        vec3 d1Sq = useLinRay ? (colSq - BG1_SQ) : vec3(0.0);
        float d1Len2 = dot(d1, d1);
        float d1SqLen2 = useLinRay ? dot(d1Sq, d1Sq) : 0.0;
        for (int k = k0; k < k1; k++) {
            float m = matchRayAlg(d1, d1Len2, d1Sq, d1SqLen2, DS1[k], DL1[k], TOK_PARM[k].x, useLinRay);
            if (m > bestCov) {
                bestCov = m;
                bestIdx = k;
                outBg1 = true;
                if (m > 0.40) break;
            }
        }
    }
    outCov = bestCov;
    return bestIdx;
}

int classifyMoat(vec3 sRaw, vec3 sSrgb, bool isLinear, out float cov) {
    bool isBg1;
    int idx = classifyPixel(sSrgb, isLinear, cov, isBg1);
    if (isLinear && idx >= 0 && cov > 0.001) {
        vec4 dlin = isBg1 ? DLIN1[idx] : DLIN0[idx];
        float linCov = clamp(dot(sRaw - (isBg1 ? BG1_LIN : BG0_LIN), dlin.xyz) * dlin.w, 0.0, 1.0);
        cov = min(cov, linCov);
    }
    return idx;
}

float ign(vec2 p) {
    return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715))));
}

const float PACK_SCALE = 10.0;
const float INV_PACK   = 1.0 / PACK_SCALE;
const float SIGMA_V    = 8.85 * BLOOM_SCALE;
const float V_INV2S    = -0.5 / (SIGMA_V * SIGMA_V);

// Compile-time folded vertical Gaussian weights: 2 * INV_PACK * exp((2*m)^2 * V_INV2S)
const float VW_TAB[19] = float[19](
    2.0 * INV_PACK,
    2.0 * INV_PACK * exp(   4.0 * V_INV2S),
    2.0 * INV_PACK * exp(  16.0 * V_INV2S),
    2.0 * INV_PACK * exp(  36.0 * V_INV2S),
    2.0 * INV_PACK * exp(  64.0 * V_INV2S),
    2.0 * INV_PACK * exp( 100.0 * V_INV2S),
    2.0 * INV_PACK * exp( 144.0 * V_INV2S),
    2.0 * INV_PACK * exp( 196.0 * V_INV2S),
    2.0 * INV_PACK * exp( 256.0 * V_INV2S),
    2.0 * INV_PACK * exp( 324.0 * V_INV2S),
    2.0 * INV_PACK * exp( 400.0 * V_INV2S),
    2.0 * INV_PACK * exp( 484.0 * V_INV2S),
    2.0 * INV_PACK * exp( 576.0 * V_INV2S),
    2.0 * INV_PACK * exp( 676.0 * V_INV2S),
    2.0 * INV_PACK * exp( 784.0 * V_INV2S),
    2.0 * INV_PACK * exp( 900.0 * V_INV2S),
    2.0 * INV_PACK * exp(1024.0 * V_INV2S),
    2.0 * INV_PACK * exp(1156.0 * V_INV2S),
    2.0 * INV_PACK * exp(1296.0 * V_INV2S)
);

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec2 uv = fragCoord / iResolution.xy;
    vec2 px = 1.0 / iResolution.xy;
    vec4 base = textureLod(iChannel0, uv, 0.0);
    if (min(iResolution.x, iResolution.y) < 2.0) {
        fragColor = base;
        return;
    }

    vec2 maxOrg = max(floor((iResolution.xy - 2.0) * 0.5) * 2.0, vec2(0.0));
    vec2 blockOrg = min(floor(fragCoord * 0.5) * 2.0, maxOrg);
    vec2 blockCenter = blockOrg + vec2(1.0, 1.0);

    // Detect fine quad derivatives & Y-derivative sign (uniform across all pixels)
    ivec2 sub = ivec2(mod(floor(fragCoord), 2.0));
    float dySign = dFdy(dFdx(float(sub.x * sub.y)));
    bool fineQuad = (abs(dySign) > 0.5) && (abs(dFdy(blockOrg.y)) < 0.5);

    // Strictly screen-uniform theme-lock & color-space check on texel-centered anchors.
    // Supports both sRGB (alpha-blending = native) and linear RGB (alpha-blending = linear /
    // linear-corrected on Linux OpenGL GL_SRGB8_ALPHA8 and macOS Metal bgra8unorm_srgb).
    // isBladeRunnerCanvas (tol 0.00025) and isBladeRunnerCanvasLin (sRGB-domain tol 0.0018)
    // are strictly disjoint across all 16.7M 24-bit colors, so a single fast-path fetch
    // at (4.5, 4.5) resolves 99.9% of frames in 1 texture tap on both pipelines.
    vec3 a0 = textureLod(iChannel0, vec2(4.5, 4.5) * px, 0.0).rgb;
    bool isLinear = isBladeRunnerCanvasLin(a0);
    bool isSrgb = !isLinear && isBladeRunnerCanvas(a0);
    if (!isLinear && !isSrgb) {
        vec2 p25 = floor(iResolution.xy * 0.25) + 0.5;
        vec2 p50 = floor(iResolution.xy * 0.50) + 0.5;
        vec2 p75 = floor(iResolution.xy * 0.75) + 0.5;
        vec3 a1 = textureLod(iChannel0, vec2(iResolution.x - 4.5, 4.5) * px, 0.0).rgb;
        vec3 a2 = textureLod(iChannel0, vec2(4.5, iResolution.y - 4.5) * px, 0.0).rgb;
        vec3 a3 = textureLod(iChannel0, vec2(iResolution.x - 4.5, iResolution.y - 4.5) * px, 0.0).rgb;
        vec3 a4 = textureLod(iChannel0, p50 * px, 0.0).rgb;
        vec3 a5 = textureLod(iChannel0, p25 * px, 0.0).rgb;
        vec3 a6 = textureLod(iChannel0, vec2(p75.x, p25.y) * px, 0.0).rgb;
        vec3 a7 = textureLod(iChannel0, vec2(p25.x, p75.y) * px, 0.0).rgb;
        vec3 a8 = textureLod(iChannel0, p75 * px, 0.0).rgb;
        isLinear = isBladeRunnerCanvasLin(a1) || isBladeRunnerCanvasLin(a2)
            || isBladeRunnerCanvasLin(a3) || isBladeRunnerCanvasLin(a4) || isBladeRunnerCanvasLin(a5)
            || isBladeRunnerCanvasLin(a6) || isBladeRunnerCanvasLin(a7) || isBladeRunnerCanvasLin(a8);
        isSrgb = !isLinear && (isBladeRunnerCanvas(a1) || isBladeRunnerCanvas(a2)
            || isBladeRunnerCanvas(a3) || isBladeRunnerCanvas(a4) || isBladeRunnerCanvas(a5)
            || isBladeRunnerCanvas(a6) || isBladeRunnerCanvas(a7) || isBladeRunnerCanvas(a8));
        if (!isLinear && !isSrgb) {
            fragColor = base;
            return;
        }
    }

    // 4-way quad-cooperative vertical Gaussian via textureGather(..., 3) (max 6 fetches/lane @ 2x!)
    // textureGather at blockCenter returns: .w=(0,0)=rq, .z=(1,0)=gq, .x=(0,1)=bq, .y=(1,1)=wq
    const int HALF_TAPS = (BLOOM_SCALE <= 0.55) ? 7 : ((BLOOM_SCALE <= 1.05) ? 11 : 17);
    int q = sub.y * 2 + sub.x;
    int lane = fineQuad ? q : sub.x;
    int stride = fineQuad ? 4 : 2;

    vec4 part = vec4(0.0);
    float nearPart = 0.0;
    float bxU = (blockOrg.x + 1.0) * px.x;

    for (int m = -HALF_TAPS + lane; m <= HALF_TAPS; m += stride) {
        float by = clamp(blockOrg.y + float(m) * 2.0, 0.0, maxOrg.y);
        vec4 g = textureGather(iChannel0, vec2(bxU, (by + 1.0) * px.y), 3);
        if (g.y > 0.0) {
            float vw = VW_TAB[abs(m)];
            vec4 sq = g * g;
            part += vec4(sq.w, sq.z, sq.x, sq.y) * vw;
            if (abs(m) <= 2) nearPart += g.y;
        }
    }

    vec4 total = -dFdx((sub.x == 0) ? part : -part);
    float nearTotal = -dFdx((sub.x == 0) ? nearPart : -nearPart);
    if (fineQuad) {
        total = (-dySign) * dFdy((sub.y == 0) ? total : -total);
        nearTotal = (-dySign) * dFdy((sub.y == 0) ? nearTotal : -nearTotal);
    }

    vec3 colAccum = total.rgb;
    float gainAccum = total.a;
    if (gainAccum <= 0.0005) {
        fragColor = vec4(base.rgb, 1.0);
        return;
    }

    vec3 baseSrgb = isLinear ? linearToSrgb(base.rgb) : base.rgb;
    bool baseIsBg = isBladeRunnerBg(baseSrgb);
    bool onSurface = baseIsBg;
    if (!onSurface) {
        vec3 s0 = textureLod(iChannel0, uv + vec2( 6.0,  6.0) * px, 0.0).rgb;
        vec3 s1 = textureLod(iChannel0, uv + vec2(-6.0,  6.0) * px, 0.0).rgb;
        vec3 s2 = textureLod(iChannel0, uv + vec2( 6.0, -6.0) * px, 0.0).rgb;
        vec3 s3 = textureLod(iChannel0, uv + vec2(-6.0, -6.0) * px, 0.0).rgb;
        if (isLinear) {
            s0 = linearToSrgb(s0); s1 = linearToSrgb(s1);
            s2 = linearToSrgb(s2); s3 = linearToSrgb(s3);
        }
        onSurface = isBladeRunnerBg(s0) || isBladeRunnerBg(s1) || isBladeRunnerBg(s2) || isBladeRunnerBg(s3);
    }
    if (!onSurface) {
        fragColor = vec4(base.rgb, 1.0);
        return;
    }

    // Exact foreground core coverage at current pixel so crisp glyph cores never wash out
    float baseCore = 0.0;
    if (!baseIsBg) {
        vec3 d1b = baseSrgb - BG1;
        vec3 d0b = baseSrgb - BG0;
        vec3 bgRef = (dot(d1b, d1b) < dot(d0b, d0b)) ? BG1 : BG0;
        vec3 baseDelta = max(baseSrgb - bgRef, vec3(0.0));
        baseCore = clamp(max(baseDelta.r, max(baseDelta.g, baseDelta.b)) / 0.85, 0.0, 1.0);
        if (baseCore >= 0.98) {
            fragColor = vec4(base.rgb, 1.0);
            return;
        }
    }

    // Exact-coverage inner moat (skipped mathematically when no glowing stroke is within +/-4px vertically)
    float moatSuppress = 1.0;
    float paintedMoat = 0.0;
    if (nearTotal > 0.0) {
        const float MOAT_SIGMA = 1.63 * BLOOM_SCALE;
        const float MOAT_INV2S = 1.0 / (2.0 * MOAT_SIGMA * MOAT_SIGMA);
        float moatSum = 0.0, moatNorm = 0.0, moatKAcc = 0.0;

        if (BLOOM_SCALE <= 0.55) {
            for (int my = -2; my <= 2; my++) {
                for (int mx = -2; mx <= 2; mx++) {
                    float r2 = float(mx * mx + my * my);
                    if (r2 > 4.5) continue;
                    float mw = exp(-r2 * MOAT_INV2S);
                    moatNorm += mw;
                    vec3 sRaw, sSrgb;
                    if (mx == 0 && my == 0) {
                        if (baseIsBg) continue;
                        sRaw = base.rgb;
                        sSrgb = baseSrgb;
                    } else {
                        sRaw = textureLod(iChannel0, uv + vec2(float(mx), float(my)) * px, 0.0).rgb;
                        if (isLinear) {
                            vec3 dl0 = sRaw - BG0_LIN;
                            if (max(dl0.r, max(dl0.g, dl0.b)) < 0.0025) continue;
                        }
                        sSrgb = isLinear ? linearToSrgb(sRaw) : sRaw;
                    }
                    float cov;
                    int idx = classifyMoat(sRaw, sSrgb, isLinear, cov);
                    if (idx >= 0 && cov > 0.001) {
                        float wc = cov * mw;
                        moatSum += wc;
                        moatKAcc += wc * TOK_PARM[idx].w;
                    }
                }
            }
        } else {
            // Exact 7x7 [-3,+3] Gaussian moat via 16 hardware bilinear taps (zero overlap, matches dense ref)
            const float MW0 = 0.5;
            const float MW1 = exp(-1.0 * MOAT_INV2S);
            const float MW2 = exp(-4.0 * MOAT_INV2S);
            const float MW3 = exp(-9.0 * MOAT_INV2S);
            const float WS1 = MW0 + MW1;
            const float WS2 = MW2 + MW3;
            const float OX1 = MW1 / WS1;
            const float OX2 = 2.0 + MW3 / WS2;
            const float W11 = WS1 * WS1;
            const float W12 = WS1 * WS2;
            const float W22 = WS2 * WS2;
            moatNorm = 4.0 * (W11 + 2.0 * W12 + W22);
            const vec3 MOAT_16[16] = vec3[16](
                vec3(-OX1, -OX1, W11), vec3( OX1, -OX1, W11), vec3(-OX1,  OX1, W11), vec3( OX1,  OX1, W11),
                vec3(-OX2, -OX1, W12), vec3( OX2, -OX1, W12), vec3(-OX2,  OX1, W12), vec3( OX2,  OX1, W12),
                vec3(-OX1, -OX2, W12), vec3( OX1, -OX2, W12), vec3(-OX1,  OX2, W12), vec3( OX1,  OX2, W12),
                vec3(-OX2, -OX2, W22), vec3( OX2, -OX2, W22), vec3(-OX2,  OX2, W22), vec3( OX2,  OX2, W22)
            );
            for (int i = 0; i < 16; i++) {
                vec3 mt = MOAT_16[i];
                vec3 sRaw = textureLod(iChannel0, uv + mt.xy * px, 0.0).rgb;
                if (isLinear) {
                    vec3 dl0 = sRaw - BG0_LIN;
                    if (max(dl0.r, max(dl0.g, dl0.b)) < 0.0025) continue;
                }
                vec3 sSrgb = isLinear ? linearToSrgb(sRaw) : sRaw;
                float cov;
                int idx = classifyMoat(sRaw, sSrgb, isLinear, cov);
                if (idx >= 0 && cov > 0.001) {
                    float wc = cov * mt.z;
                    moatSum += wc;
                    moatKAcc += wc * TOK_PARM[idx].w;
                }
            }
        }

        float moatDensity = moatSum / moatNorm;
        float avgMoatK = (moatSum > 0.001) ? (moatKAcc / moatSum) : 2.01;
        moatSuppress = 1.0 - clamp(moatDensity * avgMoatK, 0.0, 1.0);
        if (baseIsBg && !nearColor(baseSrgb, BG0, 0.012) && !nearColor(baseSrgb, BG1, 0.014)) {
            paintedMoat = clamp(moatDensity * 2.25, 0.0, 1.0) * 0.90;
        }
    }

    vec3 haloColor = colAccum / max(gainAccum, 1e-5);
    float haloAlpha = clamp(gainAccum * moatSuppress, 0.0, 0.72);

    // Subtle IGN dither (+/- 0.5/255) in sRGB space eliminates 8-bit banding in the dark glow tail
    float dither = (ign(fragCoord) - 0.5) / 255.0;
    vec3 surfaceRgb = (paintedMoat > 0.0) ? mix(baseSrgb, BG0, paintedMoat) : baseSrgb;
    vec3 outRgb = mix(surfaceRgb, haloColor, haloAlpha * (1.0 - baseCore));
    outRgb += vec3(dither) * step(0.003, haloAlpha);
    outRgb = clamp(outRgb, 0.0, 1.0);
    fragColor = vec4(isLinear ? srgbToLinear(outRgb) : outRgb, 1.0);
}
