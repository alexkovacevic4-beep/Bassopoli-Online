shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// Il bagliore a stella dei faretti, come nelle foto fatte di sera.
void vertex() { MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p), a = atan(p.y, p.x);
	float raggi = pow(abs(cos(a * 3.0 + 0.45)), 90.0) + 0.6 * pow(abs(cos(a * 5.0 + 1.1)), 160.0);
	float v = exp(-r * 11.0) * 1.8 + exp(-r * 3.2) * 0.16 + raggi * exp(-r * 4.2) * 0.75;
	ALBEDO = mix(vec3(1.0, 0.66, 0.32), vec3(1.0, 0.92, 0.75), exp(-r * 6.0)); ALPHA = v * smoothstep(1.0, 0.55, r);
}
