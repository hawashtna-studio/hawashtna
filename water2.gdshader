shader_type spatial;
render_mode unshaded;
varying vec3 wp;
float h21(vec2 p){ p = fract(p*vec2(123.34, 456.21)); p += dot(p, p+45.32); return fract(p.x*p.y); }
float vn(vec2 p){ vec2 i=floor(p); vec2 f=fract(p); f=f*f*(3.0-2.0*f);
  return mix(mix(h21(i),h21(i+vec2(1,0)),f.x), mix(h21(i+vec2(0,1)),h21(i+vec2(1,1)),f.x), f.y); }
void vertex(){ wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
  vec2 p = wp.xz;
  float t = TIME * 0.35;
  float r = vn(p*vec2(1.3,1.3) + vec2(t, t*0.6)) * 0.55 + vn(p*vec2(3.1,3.1) + vec2(-t*1.3, t)) * 0.45;
  vec3 col = mix(vec3(0.19,0.55,0.62), vec3(0.24,0.62,0.68), vn(p*0.25));
  col += smoothstep(0.72, 0.90, r) * 0.12;
  col -= smoothstep(0.30, 0.10, r) * 0.05;
  ALBEDO = pow(col, vec3(2.2));
}
