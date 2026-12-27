shader_type canvas_item;
render_mode unshaded;
// Arka plan katmanı: doku saatin ışığıyla çarpılır, pus rengine karışır. CanvasModulate'ten etkilenmez.
uniform vec4 pus_rengi : source_color = vec4(1.0);
uniform vec4 isik : source_color = vec4(1.0);
uniform float pus = 0.3;
uniform float alfa = 1.0;
uniform float dip_pus = 0.25;
uniform float boy = 170.0;
varying float yy;

void vertex() {
	yy = VERTEX.y / boy;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float h = clamp(pus + dip_pus * smoothstep(0.35, 0.95, yy) * (1.0 - pus), 0.0, 1.0);
	COLOR = vec4(mix(c.rgb * isik.rgb, pus_rengi.rgb, h), c.a * alfa);
}
