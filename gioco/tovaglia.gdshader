shader_type spatial;
// Tovaglia da osteria a quadri bianchi e rossi, con la trama del tessuto e una riga sul bordo.
varying vec3 mondo;
void vertex() { mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float riga(float x, float q) { float t = abs(fract(x / q) - 0.5), e = fwidth(x / q) + 0.004; return smoothstep(0.25 - e, 0.25 + e, t); }
void fragment() {
	vec2 p = mondo.xz + 0.355;
	float a = riga(p.x, 0.71), b = riga(p.y, 0.71);
	vec3 bianco = vec3(0.93, 0.88, 0.79), rosso = vec3(0.60, 0.035, 0.035);
	vec3 c = mix(bianco, rosso, (a + b) * 0.5);
	float bordo = max(abs(mondo.x), abs(mondo.z));
	c = mix(c, rosso, smoothstep(6.93, 6.95, bordo));
	float vicino = 1.0 - smoothstep(0.004, 0.02, fwidth(p.x));
	c *= 1.0 - 0.16 * vicino * (0.5 + 0.5 * sin(p.x * 220.0) * sin(p.y * 220.0));
	ALBEDO = c; ROUGHNESS = 0.95; SPECULAR = 0.15;
}
