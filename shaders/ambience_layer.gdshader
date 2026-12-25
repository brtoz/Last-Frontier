shader_type canvas_item;
render_mode unshaded;
// Arka plan katmanı: doku, saatin ışığıyla çarpılır ve pus rengine karışır. CanvasModulate'ten etkilenmez.
uniform vec4 haze_color : source_color = vec4(1.0);
uniform vec4 light_color : source_color = vec4(1.0);
uniform float haze = 0.3;
uniform float alpha = 1.0;
// Lamba pikselleri (açık ve doygun sıcak renk) saatin ışığından ve pustan bu kadar korunur.
uniform float glow = 0.0;
// Dikey pus: katmanın dibine doğru artar (yerden yükselen sis), doku yüksekliği px.
uniform float low_haze = 0.25;
// Bölgenin dünya x aralığı ve kenarda belirme genişliği.
uniform vec3 span = vec3(-1e6, 1e6, 1.0);
// Bulut gibi yarı saydam katman kenarda noktalanmaz, yumuşak söner.
uniform bool soft = false;
varying vec2 wp;

float bayer2(vec2 a) {
	a = floor(a);
	return fract(a.x * 0.5 + a.y * a.y * 0.75);
}

// Kenarda saydamlık yerine düzenli nokta: iki bölgenin çizimi birbirinin içinden görünmez.
float edge_at(vec2 p) {
	float e = smoothstep(span.x - span.z, span.x + span.z, p.x) * (1.0 - smoothstep(span.y - span.z, span.y + span.z, p.x));
	if (soft) {
		return e;
	}
	p = floor(p);
	return step(bayer2(p * 0.5) * 0.25 + bayer2(p) + 0.03, e);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float h = clamp(haze + low_haze * smoothstep(0.35, 0.95, UV.y) * (1.0 - haze), 0.0, 1.0);
	float lamp = glow * step(0.84, c.r) * step(0.34, c.r - c.b);
	COLOR = vec4(mix(mix(c.rgb * light_color.rgb, haze_color.rgb, h), c.rgb, lamp), c.a * alpha * edge_at(wp));
}
