#version 440
// Everything behind the wordmark: storm clouds lit by lightning, mist along the
// ground, and the light that comes down to rebuild it.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
  mat4 qt_Matrix;
  float qt_Opacity;
  float time;
  float clouds;   // how heavy the storm is, 0 to 1
  float flash;    // lightning, 0 to 1
  float flashX;   // where across the sky
  float divine;   // the light, 0 to 1
  float crown;    // the ring around the wordmark, 0 to 1
  float burst;    // the shockwave's way out, 0 to 1; 0 is none
  float impact;   // light where lightning hit, 1 fading to 0
  vec2 size;
  vec2 hit;
  vec4 base;
  vec4 ink;
  vec4 gold;
};

float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) {
  vec2 i = floor(p), f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
  float sum = 0.0, part = 0.5;
  for (int i = 0; i < 4; i++) { sum += part * noise(p); p = p * 2.03 + 17.7; part *= 0.5; }
  return sum;
}

void main() {
  vec2 uv = qt_TexCoord0;
  float wide = size.x / size.y;
  vec2 p = vec2((uv.x - 0.5) * wide, uv.y - 0.5);
  vec3 light = base.rgb;

  if (uv.y < 0.5 && clouds > 0.0) {
    vec2 q = vec2(uv.x * wide * 1.6 + time * 0.035, uv.y * 4.2 - time * 0.01);
    float body = fbm(q + 0.9 * fbm(q * 1.4 - time * 0.02));
    float cover = smoothstep(0.5, 0.0, uv.y) * smoothstep(0.28, 0.75, body) * clouds;
    float near = exp(-3.0 * abs(uv.x - flashX) * wide);
    // Darker behind the clock, so that it stays readable in a flash.
    vec2 c = vec2(p.x / 0.2, (uv.y - 0.14) / 0.13);
    float shade = 1.0 - 0.75 * exp(-dot(c, c));
    light += ink.rgb * cover * (0.13 + flash * (0.25 + 1.1 * near) * shade);
    // Where the light comes through, the clouds take its colour.
    light += gold.rgb * cover * divine * 0.45 * exp(-5.0 * p.x * p.x);
  }
  light += ink.rgb * flash * 0.05;

  if (impact > 0.0) {
    float r = length(uv * size - hit) / size.y;
    light += ink.rgb * impact * impact * (0.42 * exp(-r * 9.0) + 0.1 * exp(-r * 3.0));
    float out_ = (1.0 - impact) * 0.5;
    light += ink.rgb * impact * 0.22 * exp(-pow((r - out_) / 0.008, 2.0));
  }

  if (uv.y > 0.72) {
    float mist = fbm(vec2(uv.x * wide * 2.2 - time * 0.06, uv.y * 7.0 + time * 0.03));
    float low = smoothstep(0.72, 1.0, uv.y) * smoothstep(0.25, 0.8, mist);
    light += (ink.rgb * 0.1 * (0.4 + 0.6 * clouds) + gold.rgb * 0.22 * divine) * low;
  }

  if (divine > 0.0) {
    // Rays from a point above the screen, swaying a little.
    vec2 d = vec2(p.x, uv.y + 0.28);
    float a = atan(d.x, d.y);
    float rays = 0.35 + 0.9 * noise(vec2(a * 15.0 + time * 0.22, time * 0.12)) * noise(vec2(a * 34.0 - time * 0.3, 4.0));
    float cone = exp(-pow(a / (0.12 + 0.34 * divine), 2.0));
    // They reach further down as the light grows.
    float reach = smoothstep(divine * 1.7, divine * 1.7 - 0.7, uv.y);
    light += gold.rgb * rays * cone * reach * divine * (0.62 - 0.28 * uv.y);

    // Glory: rays and a soft glow outward from the wordmark itself.
    float r = length(p * vec2(0.62, 1.0));
    float b = atan(p.y, p.x * 0.62);
    float glory = noise(vec2(b * 9.0 + time * 0.16, 1.0)) * noise(vec2(b * 21.0 - time * 0.22, 8.0));
    float seam = smoothstep(0.0, 0.25, 3.14159 - abs(b));
    light += gold.rgb * crown * (0.95 * glory * seam * exp(-3.6 * r) * smoothstep(0.02, 0.16, r) + 0.42 * exp(-26.0 * r * r));
  }

  if (crown > 0.0) {
    float r = length(p * vec2(0.6, 1.0));
    float ring = abs(r - (0.2 + 0.05 * crown));
    light += gold.rgb * crown * (0.55 * exp(-pow(ring / 0.0022, 2.0)) + 0.2 * exp(-ring * 42.0));
  }

  if (burst > 0.0 && burst < 1.0) {
    float r = length(p);
    float fade = (1.0 - burst) * (1.0 - burst);
    float way = burst * 1.35;
    light += mix(gold.rgb, vec3(1.0), 0.5) * fade * (0.9 * exp(-pow((r - way) / 0.012, 2.0)) + 0.35 * exp(-abs(r - way) * 14.0) * step(r, way));
  }

  // Grain hides the banding of slow dark gradients.
  light += (hash(uv * size + fract(time)) - 0.5) / 160.0;
  fragColor = vec4(clamp(light, 0.0, 1.0), 1.0) * qt_Opacity;
}
