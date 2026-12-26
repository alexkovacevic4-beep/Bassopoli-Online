shader_type spatial;
// Tavolo da osteria: assi, venature, fughe e un po' di usura, tutto calcolato.
varying vec3 mondo;
varying vec3 su;
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float rumore(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { float a = 0.5, s = 0.0; for (int i = 0; i < 5; i++) { s += a * rumore(p); p = p * 2.03 + 17.1; a *= 0.5; } return s; }
// x = altezza, y = tono dell'asse, z = venatura
vec3 legno(vec2 p) {
	float asse = floor(p.y / 2.6), q = fract(p.y / 2.6), caso = h21(vec2(asse, 7.0));
	p.x += caso * 40.0;
	float onda = fbm(vec2(p.x * 0.10, p.y * 0.55) + caso * 9.0);
	float anelli = fbm(vec2(p.x * 0.12, p.y * 5.0 + onda * 9.0));
	float fibra = fbm(vec2(p.x * 1.3, p.y * 34.0)) * 0.6 + rumore(vec2(p.x * 5.0, p.y * 120.0)) * 0.4;
	float vena = mix(anelli, fibra, 0.45);
	float fuga = smoothstep(0.0, 0.022, q) * smoothstep(0.0, 0.022, 1.0 - q);
	return vec3(fuga * 0.8 + fibra * 0.10 + anelli * 0.03, caso, vena);
}
void vertex() { mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; su = NORMAL; }
void fragment() {
	vec2 p = mondo.xz;
	vec3 l = legno(p);
	float e = 0.012;
	vec3 n = normalize(vec3((l.x - legno(p + vec2(e, 0)).x) * 0.35, e * 9.0, (l.x - legno(p + vec2(0, e)).x) * 0.35));
	vec3 scuro = vec3(0.215, 0.085, 0.034), chiaro = vec3(0.60, 0.300, 0.125);
	vec3 c = mix(scuro, chiaro, smoothstep(0.22, 0.72, l.z)) * mix(0.84, 1.14, l.y);
	float usura = fbm(p * 0.35);
	// l'ombra delle foglie, che si muove appena
	vec2 f = p * 0.42 + vec2(sin(TIME * 0.23), cos(TIME * 0.19)) * 0.12;
	float foglie = smoothstep(0.40, 0.62, rumore(f) * 0.6 + rumore(f * 2.3 + 5.0) * 0.4);
	ALBEDO = c * mix(0.35, 1.0, smoothstep(0.35, 0.8, l.x)) * mix(0.85, 1.12, usura) * mix(0.74, 1.08, foglie);
	ROUGHNESS = clamp(0.30 + usura * 0.28 + (1.0 - l.z) * 0.08, 0.0, 1.0);
	SPECULAR = 0.45;
	if (su.y > 0.9) NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz); // il bordo tondo tiene la sua forma
}
