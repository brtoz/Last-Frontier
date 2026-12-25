shader_type canvas_item;
// Gece kenar ışığı (RimLight): ay sağ üsttedir; karakterin sağ ve üst dış kenarındaki 1 px açık renge döner, sol kenar
// soluk kalır. `power` 0 iken (gündüz) çizim değişmez. Dünyanın ışığını alır (unshaded değil).
uniform vec3 rim = vec3(1.0);
uniform float power = 0.0;
// Kenar pikselinin payı: fener onu ayrıca parlatmaz, yoksa kontur sarı çizgiye döner.
varying float edge;

void fragment() {
	edge = 0.0;
	if (power > 0.01 && COLOR.a > 0.5) {
		vec2 px = TEXTURE_PIXEL_SIZE;
		px.x *= dFdx(UV.x) < 0.0 ? -1.0 : 1.0; // aynalanmış çizimde de ekranın sağı
		float bright = step(min(texture(TEXTURE, UV + vec2(px.x, 0.0)).a, texture(TEXTURE, UV - vec2(0.0, px.y)).a), 0.5);
		float dim = step(texture(TEXTURE, UV - vec2(px.x, 0.0)).a, 0.5) * 0.35;
		edge = max(bright, dim) * power;
		COLOR.rgb = mix(COLOR.rgb, rim, edge);
	}
}

void light() {
	// Yakın lambada yüz beyaza yanmasın diye gövde de lambayı biraz kısık alır.
	LIGHT = vec4(LIGHT_COLOR.rgb * COLOR.rgb * LIGHT_ENERGY * mix(mix(1.0, 0.7, power), 0.3, edge), LIGHT_COLOR.a);
}
