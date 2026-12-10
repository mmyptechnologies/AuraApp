#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uTime;
uniform float uAudioRms;
uniform vec3 uAccent;

out vec4 fragColor;

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 uv = fragCoord / uSize;

  // Focus mesh along bottom 38% of screen
  float region = smoothstep(0.55, 0.96, uv.y);
  if (region <= 0.001) {
    fragColor = vec4(0.0);
    return;
  }

  float cols = 58.0;
  float rows = 14.0;

  float gx = uv.x * cols;
  float colId = floor(gx);
  float localX = fract(gx) - 0.5;

  // Flowing multi-sine wave field across columns
  float wave1 = sin(colId * 0.19 + uTime * 0.65) * 0.055;
  float wave2 = cos(colId * 0.11 - uTime * 0.42) * 0.035;
  float amp = 1.0 + uAudioRms * 0.65;

  float bandCenter = 0.78 + (wave1 + wave2) * amp;
  float normY = (uv.y - (bandCenter - 0.18)) / 0.36;

  float gy = normY * rows;
  float rowId = floor(gy);
  float localY = fract(gy) - 0.5;

  float rowEnvelope = smoothstep(0.0, 4.0, rowId) * smoothstep(rows, rows - 4.5, rowId);
  float dotDist = length(vec2(localX, localY * 1.15));
  float dotSize = 0.20 + 0.08 * sin(colId * 0.3 + rowId * 0.5 + uTime);
  float dotMask = smoothstep(dotSize, dotSize - 0.11, dotDist);

  float shimmer = 0.45 + 0.55 * sin(colId * 0.23 - uTime * 0.9 + rowId * 0.4);
  float alpha = dotMask * rowEnvelope * region * shimmer * (0.28 + 0.32 * uAudioRms);

  fragColor = vec4(uAccent * alpha, alpha);
}
