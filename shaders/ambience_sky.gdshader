shader_type canvas_item;
render_mode unshaded;
// Dereceli gökyüzü: tepe, orta, ufuk; 4x4 düzenli geçiş. Ufukta güneş ışıması, gece yıldız ve ay.
uniform vec4 top : source_color = vec4(0.5, 0.6, 0.7, 1.0);
uniform vec4 mid : source_color = vec4(0.7, 0.7, 0.7, 1.0);
uniform vec4 horizon : source_color = vec4(0.9, 0.8, 0.7, 1.0);
uniform vec4 sun_color : source_color = vec4(1.0, 0.82, 0.5, 1.0);
uniform float sun = 0.0;
uniform float stars = 0.0;
// 0: güneş, ay ve yıldız yok (kapalı mekân).
uniform float celestial = 1.0;
uniform vec2 size = vec2(640.0, 300.0);
uniform vec3 span = vec3(-1e6, 1e6, 1.0);
varying float wx;

void vertex() {
	wx = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).x;
}

float bayer2(vec2 a) {
	a = floor(a);
	return fract(a.x * 0.5 + a.y * a.y * 0.75);
}

float bayer(vec2 p) {
	return bayer2(p * 0.5) * 0.25 + bayer2(p);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 p = floor(UV * size);
	float f = p.y / size.y;
	// 40 basamak: yumuşak ama piksel; sınırlar düzenli noktalarla kırılır.
	f = floor(f * 40.0 + bayer(p)) / 40.0;
	vec3 c = mix(mix(top.rgb, mid.rgb, smoothstep(0.0, 0.55, f)), horizon.rgb, smoothstep(0.45, 0.92, f));
	vec2 s = (p - vec2(size.x * 0.70, size.y * 0.80)) / vec2(size.x * 0.42, size.y * 0.55);
	float g = floor((1.0 - clamp(length(s), 0.0, 1.0)) * 12.0 + bayer(p)) / 12.0;
	c = mix(c, sun_color.rgb, g * g * 0.75 * sun * celestial);
	if (stars * celestial > 0.01) {
		float r = hash(p);
		if (r > 0.9982 && f < 0.75) {
			c = mix(c, vec3(0.80, 0.86, 0.95), stars * (0.35 + 0.65 * hash(p + 7.0)) * (1.0 - f));
		}
		vec2 m = p - vec2(size.x * 0.70, size.y * 0.24);
		float d = length(m);
		if (d < 10.5) {
			float crater = length(m - vec2(-3.0, -2.0)) < 2.6 || length(m - vec2(3.0, 4.0)) < 2.1 ? 0.88 : 1.0;
			c = mix(c, vec3(0.90, 0.91, 0.86) * crater, stars);
		} else {
			float h = floor((1.0 - clamp((d - 10.0) / 60.0, 0.0, 1.0)) * 7.0 + bayer(p)) / 7.0;
			c += vec3(0.16, 0.19, 0.24) * h * h * stars;
		}
	}
	COLOR = vec4(c, smoothstep(span.x - span.z, span.x + span.z, wx) * (1.0 - smoothstep(span.y - span.z, span.y + span.z, wx)));
}
