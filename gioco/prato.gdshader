shader_type spatial;
// Il prato intorno al tavolo: macchie di verde, qualche ciuffo secco e fiorellini lontani.
varying vec3 mondo;
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float rumore(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
void vertex() { mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = mondo.xz;
	float grande = rumore(p * 0.13) * 0.6 + rumore(p * 0.41) * 0.4;
	float fili = rumore(p * vec2(5.0, 1.6)) * 0.5 + rumore(p * vec2(2.1, 7.0) + 40.0) * 0.5;
	vec3 c = mix(vec3(0.105, 0.25, 0.045), vec3(0.30, 0.50, 0.10), grande);
	c = mix(c, vec3(0.50, 0.52, 0.16), smoothstep(0.66, 0.9, rumore(p * 0.27 + 9.0)) * 0.5);
	ALBEDO = c * mix(0.62, 1.2, fili); ROUGHNESS = 0.95; SPECULAR = 0.1;
}
