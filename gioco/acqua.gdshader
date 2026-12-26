shader_type spatial;
// L'acqua del plastico: chiara e verde vicino a riva, blu al largo, con la schiuma che va e viene sulle sponde.
uniform sampler2D rive : filter_linear, repeat_disable; // quanto dista la riva: 0,5 è la sponda, meno è acqua
uniform vec3 fondo : source_color = vec3(0.01, 0.36, 0.58);
uniform vec3 mezzo : source_color = vec3(0.05, 0.66, 0.74);
uniform vec3 basso : source_color = vec3(0.45, 0.86, 0.78);
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float rumore(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
float onde(vec2 p) { return rumore(p * vec2(5.0, 9.0) + vec2(-TIME * 0.45, TIME * 0.12)) * 0.6 + rumore(p * vec2(11.0, 17.0) + vec2(-TIME * 0.7, -TIME * 0.25)) * 0.4; }
void fragment() {
	vec2 p = UV * 9.0;
	float lontano = (0.5 - texture(rive, UV).r) * 1.4;
	float o = onde(p), e = 0.02;
	vec2 g = vec2(onde(p + vec2(e, 0)) - o, onde(p + vec2(0, e)) - o) / e;
	float chiazze = rumore(p * 1.7 + vec2(-TIME * 0.05, 0.0)) * 0.6 + rumore(p * 4.1) * 0.4;
	vec3 c = mix(basso, mezzo, smoothstep(0.0, 0.16, lontano + (o - 0.5) * 0.05));
	c = mix(c, fondo, smoothstep(0.16, 0.75, lontano + (chiazze - 0.5) * 0.45));
	float onda = 0.045 + 0.02 * sin(TIME * 0.9 + rumore(p * 2.0) * 9.0);
	float schiuma = smoothstep(0.022, 0.004, abs(lontano - onda)) * smoothstep(0.35, 0.6, rumore(p * 9.0 + TIME * 0.15)) + smoothstep(0.018, 0.0, lontano) * 0.8;
	schiuma += smoothstep(0.80, 0.9, o) * 0.35 * smoothstep(0.1, 0.3, lontano);
	ALBEDO = mix(c, vec3(0.95, 1.0, 1.0), clamp(schiuma, 0.0, 0.85));
	ROUGHNESS = 0.16 + schiuma * 0.5; SPECULAR = 0.6;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(g.x * 0.016, 0.0, g.y * 0.016, 0.0)).xyz);
}
