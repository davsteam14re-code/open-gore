shader_type canvas_item;
// Escurece a esquerda (onde fica a navegacao) e aplica vinheta suave sobre o fundo 3D.

uniform vec4 left_color : source_color = vec4(0.015, 0.013, 0.02, 0.94);
uniform vec4 right_color : source_color = vec4(0.0, 0.0, 0.0, 0.1);
uniform float vignette_strength = 0.55;

void fragment() {
	float t = smoothstep(0.0, 0.72, UV.x);
	vec4 c = mix(left_color, right_color, t);
	vec2 q = UV - 0.5;
	float vig = smoothstep(0.32, 1.05, length(q * vec2(1.1, 1.35)) * 1.4);
	c.rgb *= 1.0 - vig * vignette_strength;
	// granulado sutil
	float g = fract(sin(dot(UV * 913.0 + TIME * 0.05, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
	c.rgb += g * 0.018;
	COLOR = c;
}
