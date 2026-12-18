shader_type canvas_item;
// Animated fills for rarity names. mode: 0 shimmer, 1 gradient, 2 aurora, 3 void, 4 prism, 5 rainbow.
uniform vec4 c1 : source_color = vec4(1.0);
uniform vec4 c2 : source_color = vec4(1.0);
uniform vec4 c3 : source_color = vec4(1.0);
uniform int mode = 1;
uniform float speed = 1.0;
varying vec2 wpos;

void vertex() {
	wpos = VERTEX;
}

vec3 hsv(float h, float s, float v) {
	vec3 k = clamp(abs(mod(h * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
	return v * mix(vec3(1.0), k, s);
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float t = TIME * speed;
	float x = wpos.x * 0.006 + wpos.y * 0.004;
	vec3 col = c1.rgb;
	if (mode == 0) {
		float band = smoothstep(0.85, 1.0, sin(x * 3.0 - t * 2.4) * 0.5 + 0.5);
		col = mix(c1.rgb, vec3(1.0), band * 0.8);
	} else if (mode == 1) {
		float k = sin(x * 2.2 - t * 1.4) * 0.5 + 0.5;
		col = mix(c1.rgb, c2.rgb, k);
		col += vec3(1.0) * 0.5 * smoothstep(0.9, 1.0, sin(x * 2.0 - t * 2.0) * 0.5 + 0.5);
	} else if (mode == 2) {
		float k = fract(x * 0.7 - t * 0.35);
		vec3 a = mix(c1.rgb, c2.rgb, smoothstep(0.0, 0.33, k));
		a = mix(a, c3.rgb, smoothstep(0.33, 0.66, k));
		col = mix(a, c1.rgb, smoothstep(0.66, 1.0, k));
		col += vec3(0.6) * smoothstep(0.92, 1.0, sin(x * 4.0 - t * 3.0) * 0.5 + 0.5);
	} else if (mode == 3) {
		float n = sin(x * 9.0 + t * 3.0) * sin(wpos.y * 0.09 - t * 2.0);
		col = mix(c2.rgb, c1.rgb, 0.18 + 0.25 * smoothstep(0.6, 1.0, n));
		col += c1.rgb * 0.6 * smoothstep(0.93, 1.0, sin(x * 2.5 - t * 1.8) * 0.5 + 0.5);
	} else if (mode == 4) {
		float k = fract(x * 0.9 - t * 0.5);
		vec3 a = mix(c1.rgb, c2.rgb, smoothstep(0.0, 0.33, k));
		a = mix(a, c3.rgb, smoothstep(0.33, 0.66, k));
		a = mix(a, c1.rgb, smoothstep(0.66, 1.0, k));
		vec3 h = hsv(fract(x * 0.5 - t * 0.2), 0.35, 1.0);
		col = mix(a, a * h * 1.3, 0.35);
		col += vec3(1.0) * 0.7 * smoothstep(0.95, 1.0, sin(x * 3.0 - t * 3.5) * 0.5 + 0.5);
	} else {
		col = hsv(fract(x * 0.6 - t * 0.4), 0.75, 1.0);
		col += vec3(1.0) * 0.5 * smoothstep(0.9, 1.0, sin(x * 3.0 - t * 4.0) * 0.5 + 0.5);
	}
	COLOR = vec4(col * COLOR.rgb, tex.a * COLOR.a);
}
