shader_type canvas_item;
// Animated neon backdrop: nebula clouds, twinkling stars and a synthwave grid.

uniform vec4 tint : source_color = vec4(1.0, 0.24, 0.95, 1.0);
uniform vec4 tint2 : source_color = vec4(0.25, 0.85, 1.0, 1.0);
uniform float flash = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0);
uniform float speed = 1.0;
uniform vec2 res = vec2(1600.0, 900.0);

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(a, b, u.x) + (c - a) * u.y * (1.0 - u.x) + (d - b) * u.x * u.y;
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * noise(p);
		p = p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 uv = UV;
	float aspect = res.x / res.y;
	vec2 p = vec2(uv.x * aspect, uv.y);
	float t = TIME * 0.03 * speed;

	// base gradient
	vec3 col = mix(vec3(0.035, 0.008, 0.07), vec3(0.01, 0.005, 0.03), uv.y);

	// nebula
	vec2 q = vec2(fbm(p * 1.6 + vec2(t, -t)), fbm(p * 1.6 + vec2(-t * 0.7, t * 1.3) + 3.1));
	float n = fbm(p * 1.4 + q * 1.8 + vec2(t * 0.5, 0.0));
	float n2 = fbm(p * 2.2 - q * 1.2 + vec2(0.0, t));
	col += tint.rgb * pow(n, 3.0) * 0.55;
	col += tint2.rgb * pow(n2, 4.0) * 0.45;

	// stars
	vec2 sp = p * 90.0;
	vec2 cell = floor(sp);
	float h = hash(cell);
	if (h > 0.985) {
		vec2 c = fract(sp) - 0.5;
		float tw = 0.5 + 0.5 * sin(TIME * (1.0 + h * 4.0) + h * 40.0);
		float s = smoothstep(0.12, 0.0, length(c)) * tw;
		col += vec3(0.85, 0.85, 1.0) * s * 0.9;
	}

	// synthwave grid on the lower part
	float horizon = 0.66;
	if (uv.y > horizon) {
		float d = (uv.y - horizon) / (1.0 - horizon);
		float z = 1.0 / max(d, 0.001);
		float gx = (uv.x - 0.5) * z * 2.2;
		float gz = z + TIME * 0.6 * speed;
		float lx = abs(fract(gx) - 0.5);
		float lz = abs(fract(gz * 0.5) - 0.5);
		float w = 0.02 * z;
		float line = smoothstep(w, 0.0, lx) + smoothstep(w * 0.8, 0.0, lz);
		float fade = smoothstep(0.0, 0.35, d) * (1.0 - smoothstep(0.85, 1.0, d) * 0.3);
		col += mix(tint.rgb, tint2.rgb, 0.35) * line * fade * 0.28;
	}
	// horizon glow
	col += tint.rgb * exp(-abs(uv.y - horizon) * 28.0) * 0.22;

	// vignette
	vec2 v = uv - 0.5;
	col *= 1.0 - dot(v, v) * 1.1;

	col = mix(col, flash_color.rgb, flash * 0.35);
	COLOR = vec4(col, 1.0);
}
