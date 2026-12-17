shader_type canvas_item;
// Plain backdrop: a quiet vertical gradient with a soft vignette.
// Uniform names are kept so the game can still flash it on big rolls.

uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 tint2 : source_color = vec4(1.0);
uniform float flash = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0);
uniform float speed = 1.0;
uniform vec2 res = vec2(1600.0, 900.0);

void fragment() {
	vec2 uv = UV;
	vec3 col = mix(vec3(0.078, 0.086, 0.106), vec3(0.055, 0.059, 0.075), uv.y);
	vec2 d = (uv - 0.5) * vec2(res.x / res.y, 1.0);
	col *= 1.0 - 0.35 * dot(d, d);
	// fine film grain so the gradient doesn't band
	float g = fract(sin(dot(uv * res, vec2(12.9898, 78.233))) * 43758.5453);
	col += (g - 0.5) * 0.012;
	col = mix(col, flash_color.rgb * 0.25 + col, clamp(flash, 0.0, 1.0) * 0.25);
	COLOR = vec4(col, 1.0);
}
