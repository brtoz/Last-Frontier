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
// Yalnız bulut ve sis yumuşak söner.
uniform bool soft = false;
varying vec2 wp;

// Bölge sınırında katman zaten nesne aralarında biter (RegionAmbienceView); burada yalnız düz kesik ya da yumuşak sönme.
float edge_at(vec2 p) {
	if (soft) {
		return smoothstep(span.x - span.z, span.x + span.z, p.x) * (1.0 - smoothstep(span.y - span.z, span.y + span.z, p.x));
	}
	return step(span.x, p.x) * step(p.x, span.y);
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
