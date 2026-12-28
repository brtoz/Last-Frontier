shader_type canvas_item;
render_mode blend_add, unshaded;
// Projektörün huzmesi: çizimin üstünde iki ölçekte sürüklenen sis ve ışıkta parlayan toz. Tek doku okuması x3; nokta ışık yok.
uniform sampler2D doku : repeat_enable, filter_nearest;   // kırmızı sis, yeşil toz
varying vec2 yer;

void vertex() {
	yer = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;     // dünyaya bağlı: huzme dönünce sis dönmez
}

void fragment() {
	vec2 p = floor(yer);
	float t = TIME;
	float sis = texture(doku, (p + vec2(-9.0, 1.2) * t) / vec2(256.0, 64.0)).r * 0.6
			+ texture(doku, (p * 0.5 + vec2(5.0, -0.8) * t) / vec2(256.0, 64.0)).r * 0.4;
	float toz = texture(doku, floor(p + vec2(-5.0, -3.0) * t) / vec2(256.0, 64.0)).g;
	float a = COLOR.a * mix(0.72, 1.22, smoothstep(0.3, 0.7, sis));
	// Piksel dili: ışık basamak basamak, arası 2x2 serpme
	float esik = (mod(p.x, 2.0) * 2.0 + mod(p.x + p.y, 2.0)) / 4.0 + 0.125;
	a = floor(a * 24.0 + esik) / 24.0;
	COLOR.a = a + toz * COLOR.a * 1.3;
}
