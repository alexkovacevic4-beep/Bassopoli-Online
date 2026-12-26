shader_type sky;
// L'osteria intorno al tavolo: pareti scure, due faretti grandi e qualche lampada. Serve soprattutto ai riflessi.
float finestra(vec3 d, vec3 verso, vec2 mezza) {
	vec3 lato = normalize(cross(vec3(0, 1, 0), verso)), su = cross(verso, lato);
	float t = dot(d, verso); if (t < 0.05) return 0.0;
	vec2 p = vec2(dot(d, lato), dot(d, su)) / t;
	vec2 q = smoothstep(mezza, mezza * 0.94, abs(p));
	float croce = smoothstep(0.012, 0.022, abs(p.x)) * smoothstep(0.012, 0.022, abs(p.y));
	return q.x * q.y * croce;
}
void sky() {
	vec3 d = EYEDIR;
	vec3 c = mix(vec3(0.050, 0.030, 0.020), vec3(0.11, 0.075, 0.05), smoothstep(-0.2, 0.7, d.y));
	if (!AT_CUBEMAP_PASS) c = vec3(0.012, 0.010, 0.014); // fuori dalla veranda è notte; il resto serve ai riflessi
	else {
	c += vec3(1.0, 0.88, 0.72) * 5.0 * finestra(d, normalize(vec3(-1.0, 0.42, -0.45)), vec2(0.34, 0.42));
	c += vec3(1.0, 0.88, 0.72) * 3.5 * finestra(d, normalize(vec3(-0.35, 0.40, -1.0)), vec2(0.22, 0.34));
	vec3 lampade[5] = vec3[](vec3(0.9, 0.35, -0.7), vec3(0.55, 0.42, -1.0), vec3(1.0, 0.30, 0.15), vec3(0.15, 1.0, 0.25), vec3(0.8, 0.4, 0.8));
	for (int i = 0; i < 5; i++) c += vec3(1.0, 0.62, 0.28) * (i == 3 ? 7.0 : 5.0) * smoothstep(i == 3 ? 0.965 : 0.9955, i == 3 ? 0.985 : 0.9985, dot(d, normalize(lampade[i])));
	}
	COLOR = c;
}
