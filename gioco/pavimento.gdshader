shader_type spatial;
// Il pavimento della veranda: battuto bruno-rossiccio, un po' macchiato, con le fughe larghe.
varying vec3 mondo;
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float rumore(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
void vertex() { mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = mondo.xz, q = p / 4.0;
	float macchie = rumore(p * 0.22) * 0.6 + rumore(p * 0.9) * 0.4;
	vec2 b = abs(fract(q) - 0.5);
	float fuga = 1.0 - smoothstep(0.47, 0.485, max(b.x, b.y));
	vec3 c = mix(vec3(0.175, 0.095, 0.064), vec3(0.300, 0.175, 0.118), macchie) * mix(0.88, 1.1, h21(floor(q)));
	ALBEDO = c * mix(0.6, 1.0, fuga) * mix(0.9, 1.08, rumore(p * 9.0)); ROUGHNESS = 0.55 + 0.3 * macchie; SPECULAR = 0.35;
}
