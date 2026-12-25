shader_type canvas_item;
// Zemin ve ön plan: dünyanın ışığıyla çizilir, yalnız bölge kenarında belirir.
uniform vec3 span = vec3(-1e6, 1e6, 1.0);
varying float wx;

void vertex() {
	wx = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).x;
}

void fragment() {
	COLOR.a *= smoothstep(span.x - span.z, span.x + span.z, wx) * (1.0 - smoothstep(span.y - span.z, span.y + span.z, wx));
}
