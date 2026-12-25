shader_type canvas_item;
// Zemin ve ön plan: dünyanın ışığıyla çizilir, yalnız bölge kenarında belirir.
uniform vec3 span = vec3(-1e6, 1e6, 1.0);
varying vec2 wp;

float bayer2(vec2 a) {
	a = floor(a);
	return fract(a.x * 0.5 + a.y * a.y * 0.75);
}

// Kenarda saydamlık yerine düzenli nokta: iki bölgenin çizimi birbirinin içinden görünmez.
float edge_at(vec2 p) {
	float e = smoothstep(span.x - span.z, span.x + span.z, p.x) * (1.0 - smoothstep(span.y - span.z, span.y + span.z, p.x));
	p = floor(p);
	return step(bayer2(p * 0.5) * 0.25 + bayer2(p) + 0.03, e);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	COLOR.a *= edge_at(wp);
}
