shader_type canvas_item;
render_mode unshaded;
// Arka plan katmanı: doku, saatin ışığıyla çarpılır ve pus rengine karışır. CanvasModulate'ten etkilenmez.
uniform vec4 haze_color : source_color = vec4(1.0);
uniform vec4 light_color : source_color = vec4(1.0);
uniform float haze = 0.3;
uniform float alpha = 1.0;
// Dikey pus: katmanın dibine doğru artar (yerden yükselen sis), doku yüksekliği px.
uniform float low_haze = 0.25;
// Bölgenin dünya x aralığı ve kenarda belirme genişliği.
uniform vec3 span = vec3(-1e6, 1e6, 1.0);
varying float wx;

void vertex() {
	wx = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).x;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float edge = smoothstep(span.x - span.z, span.x + span.z, wx) * (1.0 - smoothstep(span.y - span.z, span.y + span.z, wx));
	float h = clamp(haze + low_haze * smoothstep(0.35, 0.95, UV.y) * (1.0 - haze), 0.0, 1.0);
	COLOR = vec4(mix(c.rgb * light_color.rgb, haze_color.rgb, h), c.a * alpha * edge);
}
