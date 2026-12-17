shader_type canvas_item;
// The roll orb: a small banded planet with a lit limb, atmosphere and a corona in the tier colour.

uniform vec4 base : source_color = vec4(0.65, 0.7, 0.8, 1.0);
uniform float pulse = 0.0;
uniform float spin = 0.0;
uniform float hover = 0.0;
// radius of the planet body as a fraction of the half-size of the rect
uniform float body = 0.62;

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
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
		p = p * 2.1 + 3.7;
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = body * (1.0 + pulse * 0.05 + hover * 0.02);
	float d = length(p);
	vec3 col = vec3(0.0);
	float alpha = 0.0;

	// corona / glow, stronger on good rolls
	float g = exp(-max(d - r, 0.0) * (7.0 - pulse * 2.5)) * (0.35 + pulse * 0.6);
	col += base.rgb * g;
	alpha = clamp(g, 0.0, 1.0);

	if (d < r) {
		vec2 n2 = p / r;
		float z = sqrt(max(0.0, 1.0 - dot(n2, n2)));
		vec3 n = vec3(n2, z);
		// surface coordinates that rotate with spin
		float lon = atan(n.x, n.z) + spin;
		float lat = n.y;
		float bands = fbm(vec2(lon * 1.6, lat * 7.0)) * 0.7 + 0.3 * sin(lat * 18.0 + fbm(vec2(lon * 3.0, lat * 3.0)) * 4.0);
		vec3 dark = base.rgb * 0.18 + vec3(0.02, 0.03, 0.08);
		vec3 lightc = mix(base.rgb, vec3(1.0), 0.25);
		vec3 surf = mix(dark, lightc, clamp(bands, 0.0, 1.0) * 0.75);
		vec3 L = normalize(vec3(-0.55, -0.6, 0.6));
		float diff = clamp(dot(n, L), 0.0, 1.0);
		float rim = pow(1.0 - z, 2.5);
		vec3 lit = surf * (0.12 + diff * 1.05) + base.rgb * rim * 0.9 + base.rgb * pulse * 0.35;
		float edge = smoothstep(r, r - 0.012, d);
		col = mix(col, lit, edge);
		alpha = max(alpha, edge);
	}
	COLOR = vec4(col, alpha);
}
