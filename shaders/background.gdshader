shader_type canvas_item;
// Deep-space backdrop: drifting parallax stars, soft nebula, a distant ringed planet.

uniform vec4 tint : source_color = vec4(0.45, 0.32, 1.0, 1.0);
uniform vec4 tint2 : source_color = vec4(0.2, 0.55, 1.0, 1.0);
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
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * noise(p);
		p = p * 2.02 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v;
}

vec3 stars(vec2 p, float density, float size, float bright) {
	vec2 cell = floor(p);
	vec2 f = fract(p) - 0.5;
	float h = hash(cell);
	if (h < 1.0 - density) {
		return vec3(0.0);
	}
	vec2 off = vec2(hash(cell + 3.1), hash(cell + 7.7)) - 0.5;
	float d = length(f - off * 0.6);
	float tw = 0.65 + 0.35 * sin(TIME * (0.8 + h * 3.0) + h * 60.0);
	float s = smoothstep(size, 0.0, d) * tw * bright;
	// warm / cool star colours
	vec3 c = mix(vec3(0.75, 0.85, 1.0), vec3(1.0, 0.9, 0.75), hash(cell + 1.3));
	return c * s;
}

void fragment() {
	vec2 uv = UV;
	float aspect = res.x / res.y;
	vec2 p = vec2(uv.x * aspect, uv.y);
	float t = TIME * speed;

	vec3 col = mix(vec3(0.012, 0.02, 0.05), vec3(0.025, 0.035, 0.08), uv.y);

	// nebula: two soft clouds drifting slowly
	vec2 drift = vec2(t * 0.004, 0.0);
	vec2 q = vec2(fbm(p * 1.3 + drift), fbm(p * 1.3 - drift + 4.2));
	float n = fbm(p * 1.1 + q * 1.6 + drift * 2.0);
	float n2 = fbm(p * 1.8 - q * 1.1 + vec2(3.0, t * 0.003));
	float band = smoothstep(0.9, 0.0, abs(uv.y - 0.35 - 0.25 * (uv.x - 0.5)));
	col += tint.rgb * pow(n, 2.6) * 0.32 * (0.4 + band);
	col += tint2.rgb * pow(n2, 3.2) * 0.26 * (0.3 + band);
	// faint dust lanes darken the nebula
	col *= 1.0 - 0.35 * smoothstep(0.55, 0.75, fbm(p * 3.0 + q));

	// parallax stars (far, mid, near)
	col += stars((p + vec2(t * 0.002, 0.0)) * 140.0, 0.06, 0.16, 0.55);
	col += stars((p + vec2(t * 0.005, 0.0)) * 70.0, 0.035, 0.12, 0.9);
	col += stars((p + vec2(t * 0.011, 0.0)) * 32.0, 0.02, 0.07, 1.4);

	// distant planet peeking in from the bottom right
	vec2 pc = vec2(aspect * 0.96, 1.42);
	float pr = 0.62;
	float pd = length(p - pc);
	if (pd < pr) {
		vec2 np = (p - pc) / pr;
		float light = clamp(dot(normalize(vec3(np, sqrt(max(0.0, 1.0 - dot(np, np))))), normalize(vec3(-0.6, -0.7, 0.4))), 0.0, 1.0);
		float bands = 0.5 + 0.5 * sin(np.y * 22.0 + fbm(np * 4.0) * 3.0);
		vec3 pcol = mix(vec3(0.08, 0.1, 0.25), vec3(0.3, 0.25, 0.55), bands * 0.5) * (0.15 + light * 0.9);
		col = mix(col, pcol, smoothstep(pr, pr - 0.004, pd));
	}
	// atmosphere rim
	float rim = smoothstep(0.05, 0.0, abs(pd - pr)) * smoothstep(pr + 0.05, pr, pd);
	col += vec3(0.35, 0.55, 1.0) * rim * 0.35 * clamp(dot(normalize(p - pc), vec2(-0.6, -0.8)) + 0.3, 0.0, 1.0);

	// vignette
	vec2 d = (uv - 0.5) * vec2(aspect, 1.0);
	col *= 1.0 - 0.28 * dot(d, d);

	col += flash_color.rgb * flash * 0.18;
	COLOR = vec4(col, 1.0);
}
