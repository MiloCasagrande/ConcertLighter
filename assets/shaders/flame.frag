#version 460 core
// SPDX-FileCopyrightText: 2026 Milo Casagrande
// SPDX-License-Identifier: MPL-2.0
#include <flutter/runtime_effect.glsl>

uniform vec2 uResolution;
uniform float uTime;
uniform vec2 uTilt;          // Normalized tilt vector (-1.0 to 1.0)
uniform vec3 uRootColor;     // Premixed combustion root base color (electric cyan/blue)
uniform vec3 uInnerColor;    // Incandescent inner core color (blazing white/pale gold)
uniform vec3 uMainColor;     // Main flame body color (radiant amber/chemical emission)
uniform vec3 uOuterColor;    // Outer mantle/halo color (rich warm rim/halo)
uniform float uIntensity;    // Flame height & intensity (0.5 to 1.4)
uniform float uBaseWidth;    // Base width scale (1.0 for Classic, 2.2 for Flip-Top, 0.9 for Wand)
uniform float uTurbulence;   // Combined swing-wind + breath puff turbulence (0.0 to 1.0)
uniform float uFlickerSpeed; // Profile-specific convective flicker speed

out vec4 fragColor;

// ---------------------------------------------------------------------------
// Fast 3D Value Noise + 3-Octave Rotational FBM (for true 3D volumetric fire)
// ---------------------------------------------------------------------------
float hash31(vec3 p) {
  p = fract(p * vec3(0.1031, 0.1030, 0.0973));
  p += dot(p, p.yxz + 33.33);
  return fract((p.x + p.y) * p.z);
}

float noise3(vec3 p) {
  vec3 i = floor(p);
  vec3 f = fract(p);
  vec3 u = f * f * (3.0 - 2.0 * f);

  float n000 = hash31(i + vec3(0.0, 0.0, 0.0));
  float n100 = hash31(i + vec3(1.0, 0.0, 0.0));
  float n010 = hash31(i + vec3(0.0, 1.0, 0.0));
  float n110 = hash31(i + vec3(1.0, 1.0, 0.0));
  float n001 = hash31(i + vec3(0.0, 0.0, 1.0));
  float n101 = hash31(i + vec3(1.0, 0.0, 1.0));
  float n011 = hash31(i + vec3(0.0, 1.0, 1.0));
  float n111 = hash31(i + vec3(1.0, 1.0, 1.0));

  float nx00 = mix(n000, n100, u.x);
  float nx10 = mix(n010, n110, u.x);
  float nx01 = mix(n001, n101, u.x);
  float nx11 = mix(n011, n111, u.x);

  float nxy0 = mix(nx00, nx10, u.y);
  float nxy1 = mix(nx01, nx11, u.y);

  return mix(nxy0, nxy1, u.z);
}

float fbm3(vec3 p) {
  float v = 0.0;
  float a = 0.52;
  for (int i = 0; i < 3; i++) {
    v += a * noise3(p);
    p = p * 2.03 + vec3(17.1, 31.7, 11.3);
    a *= 0.48;
  }
  return v;
}

// ---------------------------------------------------------------------------
// 3D Volumetric Combustion Density Field at world-space sample `q`:
//   q.x = horizontal, q.y = height above nozzle (0..flameHeight), q.z = depth
// Returns vec3(innerCore, luminousBody, premixedRootShell)
// ---------------------------------------------------------------------------
vec3 sampleFlameVolume(
  vec3 q,
  float flameHeight,
  float widthScale,
  float tConv,
  float turbBoost
) {
  float h = q.y / max(flameHeight, 0.001);
  if (h < -0.04 || h > 1.08) {
    return vec3(0.0);
  }

  // Laminar-to-turbulent Reynolds transition:
  // Silky-smooth laminar flow at the burner nozzle (h < 0.18),
  // blossoming into living 3D convective eddies and licking tongues upward.
  float turbRamp = smoothstep(0.10, 0.86, h);
  float turbAmp = (0.048 + 0.055 * turbBoost) * turbRamp * widthScale;

  // Dual-axis 3D advected convection coordinates (continuous upward rise)
  vec3 nCoord = vec3(
    q.x * (6.2 / widthScale),
    q.y * 4.4 - tConv,
    q.z * (6.2 / widthScale)
  );
  float n1 = fbm3(nCoord) - 0.5;
  float n2 = fbm3(nCoord * 1.18 + vec3(5.2, -tConv * 0.35, 8.7)) - 0.5;

  // Organic 3D fluid displacement (horizontal sway + subtle licking height modulation)
  vec2 dispXZ = vec2(n1, n2) * turbAmp;
  float hLick = h + n1 * (0.14 + 0.12 * turbBoost) * smoothstep(0.28, 0.92, h);

  vec2 radialXZ = q.xz + dispXZ;
  float r = length(radialXZ);

  // Aerodynamic burner/lighter teardrop envelope R(h):
  // Narrow focused nozzle throat -> sleek graceful waist -> tall pointed licking tip
  float throatR = 0.046 * widthScale;
  float waistR = 0.124 * widthScale;
  float expand = smoothstep(-0.02, 0.24, hLick);
  float taper = pow(clamp(1.0 - smoothstep(0.22, 1.0, hLick), 0.0, 1.0), 1.12);
  // Subtle organic waist fullness (no squared sides)
  float waistFullness = 1.0 + 0.08 * sin(clamp(hLick, 0.0, 1.0) * 3.14159);
  float radius = mix(throatR, waistR, expand) * taper * waistFullness;

  float u = r / max(radius, 0.0015);
  float radial = clamp(1.0 - u * u, 0.0, 1.0);
  // Smooth volumetric density falloff reaching high into the upper tip
  float env = pow(radial, 1.30) * smoothstep(-0.04, 0.035, h) * smoothstep(1.02, 0.86, hLick);

  // Fine rising internal plasma striations (gives video-realistic living fire texture)
  float streak = fbm3(vec3(
    radialXZ.x * (13.0 / widthScale),
    q.y * 9.5 - tConv * 1.65,
    radialXZ.y * (13.0 / widthScale)
  ));
  float streakMod = mix(1.0, 0.72 + 0.62 * streak, smoothstep(0.16, 0.75, h));

  // Realistic hollow dark unburned-gas cone inside the very bottom of the burner:
  float darkConeH = smoothstep(0.22, 0.02, h);
  float darkConeR = smoothstep(0.68, 0.18, u);
  float hollowMask = 1.0 - 0.84 * darkConeH * darkConeR;

  // 1. Premixed blue/cyan inner burner reaction shell (tightly hugs the lower cone)
  float rootH = smoothstep(0.26, 0.02, h) * smoothstep(-0.03, 0.02, h);
  float rootShell = smoothstep(0.15, 0.62, u) * smoothstep(1.02, 0.72, u);
  float rootCup = rootH * (0.45 * radial + 0.95 * rootShell) * smoothstep(-0.03, 0.03, h);

  // 2. Main luminous incandescent soot body (rises above the premixed base)
  float bodyRise = smoothstep(0.05, 0.24, h);
  float body = env * hollowMask * streakMod * mix(0.28, 1.0, bodyRise);

  // 3. Blazing white-hot incandescent core (extends tall through the central heart)
  float coreEnvelope = pow(radial, 2.1) * smoothstep(0.09, 0.30, h) * smoothstep(0.92, 0.38, hLick);
  float core = coreEnvelope * hollowMask * (0.82 + 0.36 * streak);

  return vec3(core, body, rootCup);
}

void main() {
  vec2 origin = vec2(uResolution.x * 0.5, uResolution.y * 0.86);
  vec2 p = (FlutterFragCoord().xy - origin) / uResolution.y;
  p.y = -p.y; // +Y is upward above nozzle

  // Buoyancy bending angle from accelerometer / drag tilt
  float buoyY = max(0.40, uTilt.y);
  float angle = clamp(atan(uTilt.x, buoyY), -0.56, 0.56);
  float bend = smoothstep(0.0, 0.25, max(0.0, p.y));
  float currentAngle = angle * bend;

  float cosA = cos(-currentAngle);
  float sinA = sin(-currentAngle);
  mat2 rot = mat2(cosA, sinA, -sinA, cosA);
  p = rot * p;

  // Aerodynamic shear + wind/breath sway
  float windWave = sin(uTime * 17.0 + p.y * 8.5) * 0.015 * uTurbulence * smoothstep(0.05, 0.45, p.y);
  p.x -= (uTilt.x * 0.025) * pow(max(0.0, p.y) * 1.5, 1.25) + windWave;

  // Physical dimensions driven by Intensity slider and Lighter skin (Classic / Flip-Top / Wand)
  float widthScale = mix(0.92, 1.48, clamp((uBaseWidth - 0.9) / 1.3, 0.0, 1.0));
  float flameHeight = clamp(0.68 * uIntensity + 0.12, 0.42, 0.83);
  float tConv = uTime * 3.8 * uFlickerSpeed * (1.0 + 0.65 * uTurbulence);

  // Fast bounding-box rejection for transparent background pixels
  float maxHalfWidth = 0.28 * widthScale;
  if (abs(p.x) > maxHalfWidth || p.y < -0.05 || p.y > min(0.85, flameHeight * 1.06)) {
    fragColor = vec4(0.0);
    return;
  }

  // -------------------------------------------------------------------------
  // True 3D Volumetric Raymarch along depth Z through the cylindrical flame:
  // 16 strata from z = -zMax to +zMax integrates real 3D front-to-back emission
  // -------------------------------------------------------------------------
  float zMax = 0.19 * widthScale;
  const int STEPS = 16;
  float dz = (2.0 * zMax) / float(STEPS);

  // Subtle per-pixel depth dither to eliminate any volumetric slicing bands
  float dither = hash31(vec3(FlutterFragCoord().xy, fract(uTime) * 60.0)) - 0.5;

  vec3 accumCoreBodyRoot = vec3(0.0);
  for (int i = 0; i < STEPS; i++) {
    float z = -zMax + (float(i) + 0.5 + dither * 0.45) * dz;
    vec3 sampleVal = sampleFlameVolume(
      vec3(p.x, p.y, z),
      flameHeight,
      widthScale,
      tConv,
      uTurbulence
    );
    accumCoreBodyRoot += sampleVal * dz;
  }

  // Normalize raymarched optical depth so peak brightness stays consistent across skins
  float norm = 5.4 / widthScale;
  float flicker = 0.96 + 0.055 * sin(uTime * 15.0 * uFlickerSpeed) * cos(uTime * 23.0);
  float core = accumCoreBodyRoot.x * norm * 1.65 * flicker;
  float body = accumCoreBodyRoot.y * norm * 1.40 * flicker;
  float root = accumCoreBodyRoot.z * norm * 1.35 * flicker;

  float totalOptical = body + root * 0.85;
  if (totalOptical <= 0.002) {
    fragColor = vec4(0.0);
    return;
  }

  // -------------------------------------------------------------------------
  // Physical 4-Stage Spectral Combustion + Photographic Tone Mapping:
  // Works seamlessly with all 8 chemical fuel profiles & Custom HSV color dial
  // -------------------------------------------------------------------------
  // Additive physical emission from each combustion zone:
  vec3 outerGlow = uOuterColor * (smoothstep(0.01, 0.55, body) * 0.95);
  vec3 mainPlasma = uMainColor * (smoothstep(0.10, 0.85, body) * 1.55);
  vec3 hotCore = uInnerColor * (pow(clamp(core, 0.0, 1.5), 1.35) * 1.85);
  vec3 rootEmission = uRootColor * (smoothstep(0.02, 0.75, root) * 1.45);

  vec3 hdr = outerGlow + mainPlasma + hotCore + rootEmission;

  // Filmic / AgX-inspired highlight compression so the blazing core turns
  // luminous white-hot without harsh RGB channel clipping
  vec3 color = hdr / (vec3(1.0) + hdr * 0.42);
  // Subtle incandescent desaturation at extreme core luminance
  float lum = dot(color, vec3(0.299, 0.587, 0.114));
  color = mix(color, vec3(1.0), smoothstep(0.88, 1.35, lum) * 0.55);

  // Clean premultiplied alpha on a 100% transparent background
  float baseFade = smoothstep(-0.04, 0.015, p.y);
  float alpha = clamp(1.0 - exp(-totalOptical * 2.35), 0.0, 1.0) * baseFade;
  // Soften very faint outer fringe for silky bloom over dark stages & live camera
  alpha *= smoothstep(0.004, 0.06, totalOptical);

  fragColor = vec4(color * alpha, alpha);
}
