shader_type canvas_item;
// Luckforge 2.0 backdrop: deep violet space, drifting nebula, aurora ribbons and twinkling stars.
uniform vec4 tint : source_color = vec4(0.48, 0.3, 1.0, 1.0);
uniform vec4 tint2 : source_color = vec4(1.0, 0.55, 0.3, 1.0);
uniform vec4 omen : source_color = vec4(0.0);
uniform float omen_amt = 0.0;
uniform float flash = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0);
uniform float pulse = 0.0;
uniform vec2 res = vec2(1600.0, 900.0);
uniform float speed = 1.0;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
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

vec3 stars(vec2 p, float density, float size, float bright, float t) {
	vec2 cell = floor(p);
	vec2 f = fract(p) - 0.5;
	float h = hash(cell);
	if (h < 1.0 - density) {
		return vec3(0.0);
	}
	vec2 off = vec2(hash(cell + 3.1), hash(cell + 7.7)) - 0.5;
	float d = length(f - off * 0.6);
	float tw = 0.55 + 0.45 * sin(t * (0.7 + h * 3.0) + h * 60.0);
	float s = smoothstep(size, 0.0, d) * tw * bright;
	vec3 c = mix(vec3(0.8, 0.82, 1.0), vec3(1.0, 0.85, 0.7), hash(cell + 1.3));
	return c * s;
}

void fragment() {
	vec2 uv = UV;
	float aspect = res.x / res.y;
	vec2 p = vec2(uv.x * aspect, uv.y);
	float t = TIME * speed;
	vec3 col = mix(vec3(0.03, 0.018, 0.07), vec3(0.012, 0.01, 0.03), uv.y);
	// nebula
	vec2 drift = vec2(t * 0.004, t * 0.001);
	vec2 q = vec2(fbm(p * 1.2 + drift), fbm(p * 1.2 - drift + 4.2));
	float n = fbm(p * 1.0 + q * 1.8 + drift * 2.0);
	float n2 = fbm(p * 1.7 - q * 1.2 + vec2(3.0, t * 0.003));
	col += tint.rgb * pow(n, 2.4) * 0.38;
	col += tint2.rgb * pow(n2, 3.4) * 0.22 * smoothstep(1.0, 0.2, uv.y);
	col *= 1.0 - 0.35 * smoothstep(0.55, 0.78, fbm(p * 3.0 + q));
	// aurora ribbons along the top
	float ax = p.x * 1.3 + t * 0.02;
	float wave = 0.22 + 0.06 * sin(ax * 2.0 + t * 0.15) + 0.04 * sin(ax * 5.3 - t * 0.2);
	float ribbon = exp(-pow((uv.y - wave) * 9.0, 2.0)) * (0.5 + 0.5 * fbm(vec2(ax * 3.0, t * 0.05)));
	vec3 acol = mix(vec3(0.3, 1.0, 0.75), vec3(0.6, 0.4, 1.0), 0.5 + 0.5 * sin(ax * 1.5 + t * 0.1));
	col += acol * ribbon * 0.13;
	float streak = pow(fbm(vec2(ax * 8.0, uv.y * 2.0 + t * 0.05)), 3.0);
	col += acol * ribbon * streak * 0.35;
	// omen tint
	col = mix(col, col + omen.rgb * (0.12 + 0.18 * n), omen_amt);
	// stars
	col += stars(p * 150.0 + vec2(t * 0.15, 0.0), 0.06, 0.16, 0.5, t);
	col += stars(p * 75.0 + vec2(t * 0.35, 0.0), 0.035, 0.12, 0.85, t);
	col += stars(p * 30.0 + vec2(t * 0.8, 0.0), 0.02, 0.08, 1.3, t);
	// center glow from the forge
	float cg = exp(-length((uv - vec2(0.5, 0.52)) * vec2(aspect, 1.0)) * 3.2);
	col += tint2.rgb * cg * (0.05 + 0.25 * pulse);
	// vignette
	float v = smoothstep(1.25, 0.35, length((uv - 0.5) * vec2(aspect * 0.8, 1.1)));
	col *= mix(0.55, 1.0, v);
	col = mix(col, flash_color.rgb, flash);
	COLOR = vec4(col, 1.0);
}
