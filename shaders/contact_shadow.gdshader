shader_type spatial;
// ظل تلامس ناعم: بيقرا ألفا shadow_soft.png ويضاعفها عشان يوصل ~45٪ سواد.
// مستقل عن أي مادة جاهزة عشان مفيش clamp على ألفا albedo_color.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D tex : filter_linear_mipmap, repeat_disable;
uniform float strength = 2.3;
uniform float max_alpha = 0.55;
void fragment() {
	float a = texture(tex, UV).a * strength;
	ALBEDO = vec3(0.0);
	ALPHA = clamp(a, 0.0, max_alpha);
}
