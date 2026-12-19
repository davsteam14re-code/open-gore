shader_type canvas_item;

uniform vec4 base_color : source_color = vec4(0.020, 0.018, 0.026, 1.0);
uniform vec4 accent : source_color = vec4(0.75, 0.12, 0.08, 1.0);
uniform float speed = 0.05;
uniform float grain = 0.05;
uniform float vignette_strength = 0.8;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * vnoise(p);
		p = p * 2.02 + vec2(17.3, 9.1);
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 uv = UV;
	float aspect = 1.7;
	vec2 p = (uv - 0.5) * vec2(aspect, 1.0) * 3.0;
	float t = TIME * speed;

	float n1 = fbm(p + vec2(t, -t * 0.6));
	float n2 = fbm(p * 2.2 - vec2(t * 1.4, t * 0.4));

	vec3 col = base_color.rgb;
	col += accent.rgb * smoothstep(0.52, 1.0, n1) * 0.13;
	col += vec3(0.16, 0.10, 0.07) * n2 * 0.16;
	col += accent.rgb * 0.05 * smoothstep(0.35, 1.0, fbm(p * 0.7 + vec2(-t * 0.3, t * 0.2)));

	// faixa diagonal sutil
	float stripe = smoothstep(0.02, 0.0, abs(uv.x - uv.y * 0.6 - 0.35));
	col += accent.rgb * stripe * 0.03;

	// vinheta
	vec2 q = uv - 0.5;
	float vig = smoothstep(0.25, 0.95, length(q * vec2(1.05, 1.25)) * 1.5);
	col *= 1.0 - vig * vignette_strength;

	// grain
	float g = hash21(uv * 1000.0 + TIME) - 0.5;
	col += g * grain;

	// scanlines
	col *= 0.985 + 0.015 * sin(uv.y * 1400.0);

	COLOR = vec4(col, 1.0);
}
