shader_type canvas_item;
uniform sampler2D scr : hint_screen_texture, filter_linear_mipmap;
uniform vec3 warm = vec3(1.09, 1.0, 0.87);
uniform float vignette = 0.46;
uniform float blur_max = 2.2;
uniform float focus_band = 0.28;
void fragment(){
  vec2 uv = SCREEN_UV;
  float d = abs(uv.y - 0.52);
  float k = smoothstep(focus_band, 0.62, d);
  vec2 px = SCREEN_PIXEL_SIZE * blur_max * k;
  vec3 c = textureLod(scr, uv, 0.0).rgb * 0.28;
  c += textureLod(scr, uv + vec2(px.x, 0.0) * 1.5, 0.0).rgb * 0.12;
  c += textureLod(scr, uv - vec2(px.x, 0.0) * 1.5, 0.0).rgb * 0.12;
  c += textureLod(scr, uv + vec2(0.0, px.y) * 1.5, 0.0).rgb * 0.12;
  c += textureLod(scr, uv - vec2(0.0, px.y) * 1.5, 0.0).rgb * 0.12;
  c += textureLod(scr, uv + px * 2.5, 0.0).rgb * 0.06;
  c += textureLod(scr, uv - px * 2.5, 0.0).rgb * 0.06;
  c += textureLod(scr, uv + vec2(px.x, -px.y) * 2.5, 0.0).rgb * 0.06;
  c += textureLod(scr, uv - vec2(px.x, -px.y) * 2.5, 0.0).rgb * 0.06;
  // saturation boost + warm grade + soft contrast
  float l = dot(c, vec3(0.299, 0.587, 0.114));
  c = mix(vec3(l), c, 1.16) * warm;
  c = mix(c * vec3(0.94, 0.93, 1.02), c * vec3(1.13, 1.0, 0.82), smoothstep(0.15, 0.7, l));
  c = mix(c, smoothstep(0.0, 1.0, c), 0.32);
  // light bloom: lift highlights
  c += max(c - 0.75, 0.0) * 0.32;
  float lg = dot(uv - vec2(0.34, 0.30), vec2(0.60, 0.80));
  c *= 1.0 - clamp(lg, -1.0, 1.0) * 0.14;
  vec2 q = uv - 0.5;
  float v = 1.0 - vignette * smoothstep(0.18, 0.78, length(q * vec2(1.0, 1.25)));
  c *= v;
  COLOR = vec4(c, 1.0);
}
