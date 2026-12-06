shader_type spatial;
render_mode unshaded;
varying vec3 wp;
float h21(vec2 p){ p = fract(p*vec2(123.34, 456.21)); p += dot(p, p+45.32); return fract(p.x*p.y); }
float vn(vec2 p){ vec2 i=floor(p); vec2 f=fract(p); f=f*f*(3.0-2.0*f);
  return mix(mix(h21(i),h21(i+vec2(1,0)),f.x), mix(h21(i+vec2(0,1)),h21(i+vec2(1,1)),f.x), f.y); }
void vertex(){ wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
  float d = (wp.x+wp.z)*0.70710678;
  float a = (wp.x-wp.z)*0.70710678;
  float e = 7.2 + 0.5*sin(a*0.4) + 0.25*sin(a*1.1+1.0);
  if (d > e + 0.8) discard;
  vec3 col;
  if (d > e) {
    col = mix(vec3(0.85,0.71,0.46), vec3(0.74,0.58,0.36), vn(wp.xz*4.0));
    col = mix(col, vec3(0.45,0.36,0.24), smoothstep(e+0.5, e+0.0, d)*0.0);
  } else {
    float depth = clamp((e-d)/5.0,0.0,1.0);
    col = mix(vec3(0.33,0.65,0.84), vec3(0.20,0.50,0.76), depth);
    float r = vn(vec2(a*1.4, d*4.0))*0.5 + vn(vec2(a*3.0, d*8.0+3.0))*0.5;
    col += smoothstep(0.7,0.9,r)*0.22;
    col = mix(col, vec3(0.7,0.88,0.95), smoothstep(0.35,0.0,e-d)*0.6);
  }
  ALBEDO = col;
}
