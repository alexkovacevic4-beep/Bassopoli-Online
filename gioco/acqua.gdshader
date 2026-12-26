shader_type spatial;
render_mode cull_disabled;
// L'Adige come resina colata: UV.x attraversa il fiume, UV.y segue la corrente.
uniform vec3 fondo : source_color = vec3(0.10, 0.33, 0.44);
uniform vec3 riva : source_color = vec3(0.42, 0.70, 0.80);
uniform float veloce = 0.35;
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float rumore(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
float onde(vec2 p) { return rumore(p * vec2(4.0, 11.0) - vec2(0, TIME * veloce * 11.0)) * 0.6 + rumore(p * vec2(7.0, 19.0) - vec2(TIME * 0.5, TIME * veloce * 15.0)) * 0.4; }
void fragment() {
	float o = onde(UV), e = 0.02;
	vec2 g = vec2(onde(UV + vec2(e, 0)) - o, onde(UV + vec2(0, e)) - o) / e;
	float lato = abs(UV.x - 0.5) * 2.0;
	vec3 schiuma = vec3(smoothstep(0.70, 0.88, o)) * 0.35;
	ALBEDO = mix(fondo, riva, pow(lato, 3.0)) + schiuma * 0.6;
	ROUGHNESS = 0.14; SPECULAR = 0.7;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(g.x * 0.014, 0.0, g.y * 0.010, 0.0)).xyz);
}
