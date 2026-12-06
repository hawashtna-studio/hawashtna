shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, blend_mix, shadows_disabled;

// قناع الماء: أبيض = ماء، أسود = أرض. متولّد من World.terrain ومنعّم.
uniform sampler2D mask_tex : filter_linear, repeat_disable;
uniform float area_min = -26.0;
uniform float area_size = 72.0;

uniform vec3 shallow_col : source_color = vec3(0.30, 0.74, 0.72);
uniform vec3 deep_col : source_color = vec3(0.07, 0.32, 0.50);
uniform vec3 foam_col : source_color = vec3(0.97, 0.95, 0.87);
uniform vec3 wet_col : source_color = vec3(0.60, 0.43, 0.26);
uniform float wave_speed = 0.55;

varying vec3 wpos;

float h21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), u.x),
	           mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), u.x), u.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = (wpos.xz - vec2(area_min)) / area_size;
	float m = texture(mask_tex, uv).r;

	// ضجيج بيكسر انتظام الحافة (ثلاث طبقات)
	float n = vnoise(wpos.xz * 1.7) * 0.55 + vnoise(wpos.xz * 5.3) * 0.30 + vnoise(wpos.xz * 11.0) * 0.15;
	float mn = clamp(m + (n - 0.5) * 0.16, 0.0, 1.0);

	// حد الماء نفسه بيتحرك (موجة داخلة وخارجة) — الفاز من الضجيج فمش متزامن
	float edge = 0.5 + 0.035 * sin(TIME * wave_speed + n * 9.0);
	float water = smoothstep(edge - 0.015, edge + 0.015, mn);
	float depth = smoothstep(edge, 0.74, mn);

	vec3 wcol = mix(shallow_col, deep_col, pow(depth, 0.55));

	// رمل مبلول: من نفس القناع، تحت الحافة، بيتحرك معاها
	float wet = smoothstep(0.34, 0.50, mn) * (1.0 - water) * 0.42;

	// رغوة: خط عند الحافة + ذيل متقطّع وراه
	float foamline = 1.0 - smoothstep(0.0, 0.032, abs(mn - edge));
	float brk = smoothstep(0.42, 0.58, vnoise(wpos.xz * 6.0 + vec2(TIME * 0.12, 0.0)));
	float foam = foamline * (0.20 + 0.80 * brk);
	float trail = smoothstep(0.045, 0.085, mn - edge) * (1.0 - smoothstep(0.085, 0.17, mn - edge)) * brk * 0.28;

	vec3 col = mix(wet_col, wcol, water);
	col = mix(col, foam_col, clamp(foam * 0.90 + trail, 0.0, 1.0));

	float a = max(max(water * 0.94, wet), foam * 0.82);
	ALBEDO = col;
	ALPHA = a;
}
