shader_type canvas_item;
render_mode unshaded;
// Dokunun dolu yerlerini tek renge boyar (seçili kaynağın konturu); rengi çizim çağrısı verir, gece kararmaz.
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	COLOR = vec4(tint.rgb, step(0.5, texture(TEXTURE, UV).a) * tint.a);
}
