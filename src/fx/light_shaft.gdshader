shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never;
// Additive light shafts: a soft vertical gradient quad placed in front of
// falls and church windows. Cheap and toggleable via the quality preset.

uniform vec4 shaft_color : source_color = vec4(1.0, 0.85, 0.6, 1.0);
uniform float strength : hint_range(0.0, 1.0) = 0.35;

void fragment() {
	float fade = smoothstep(0.0, 0.55, UV.y) * smoothstep(1.05, 0.5, UV.y);
	ALBEDO = shaft_color.rgb * strength * fade;
	ALPHA = clamp(strength * fade, 0.0, 1.0);
}
