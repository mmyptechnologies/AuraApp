#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uTime;
uniform float uAudioRms;
uniform float uBreath;
uniform vec3 uAccent;
uniform vec3 uSecondary;

out vec4 fragColor;

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 minRes = vec2(min(uSize.x, uSize.y));
  vec2 uv = (fragCoord - 0.5 * uSize) / minRes.x;

  float breathScale = 1.0 + 0.032 * uBreath + 0.045 * uAudioRms;
  float radius = 0.29 * breathScale;
  float dist = length(uv);

  // Subtle cosmic halo around the orb on true OLED black
  float outerHalo = exp(-max(dist - radius * 0.92, 0.0) * 6.5);
  vec3 col = mix(vec3(0.0), uSecondary * 0.22 + uAccent * 0.10, outerHalo * (0.55 + 0.35 * uBreath));

  // Glassy obsidian sphere interior & rim light
  float inside = smoothstep(radius + 0.004, radius - 0.004, dist);
  vec2 normUv = uv / max(radius, 0.0001);

  // Top-left rim crescent highlight matching the Λ U R Λ brand mark
  vec2 lightDir = normalize(vec2(-0.55, -0.78));
  float rimAngle = max(dot(normalize(uv + vec2(0.0001)), lightDir), 0.0);
  float ring = exp(-abs(dist - radius) * 68.0);
  float rimGlow = ring * (0.28 + 0.95 * pow(rimAngle, 1.8));
  float softRimBloom = exp(-abs(dist - radius) * 16.0) * pow(rimAngle, 1.4) * 0.36;

  // Inner sphere depth gradient
  float innerShade = smoothstep(1.0, 0.15, length(normUv));
  vec3 sphereCol = mix(uSecondary * 0.16, vec3(0.015, 0.012, 0.03), innerShade);
  sphereCol += uAccent * 0.08 * pow(max(1.0 - length(normUv - vec2(-0.2, -0.25)), 0.0), 2.5);
  col = mix(col, sphereCol, inside * 0.92);

  // Signature glowing sine-wave ribbon bisecting the orb
  float waveFreq = 5.4 + 0.8 * uAudioRms;
  float waveAmp = (0.048 + 0.028 * uAudioRms + 0.012 * uBreath);
  float phase = uTime * (1.25 + 0.5 * uAudioRms);
  float waveY = sin(uv.x * waveFreq - phase) * waveAmp * cos(uv.x * 2.2);

  float waveDist = abs(uv.y - waveY);
  // Taper cleanly outside the orb so tips feather out naturally
  float horizMask = smoothstep(radius * 1.42, radius * 0.68, abs(uv.x));
  float coreThickness = 0.0042 + 0.0022 * uAudioRms;
  float waveCore = exp(-pow(waveDist / coreThickness, 1.45)) * horizMask;
  float waveHalo = exp(-waveDist * (28.0 - 8.0 * uAudioRms)) * horizMask;

  vec3 pearlescent = vec3(0.96, 0.95, 1.0);
  col += uAccent * (rimGlow * 0.85 + softRimBloom);
  col += pearlescent * rimGlow * 0.45;
  col += uAccent * waveHalo * (0.65 + 0.45 * uAudioRms);
  col += pearlescent * waveCore * (1.05 + 0.25 * uBreath);

  // Keep deep OLED edges pure black
  float edgeFade = smoothstep(0.68, 0.34, dist);
  col *= edgeFade;

  fragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
}
