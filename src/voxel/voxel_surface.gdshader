shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx, cull_back;

// Shared surface for every voxel chunk. Vertex color carries the block albedo,
// baked per-vertex AO and per-face shade in RGB, and the emissive strength in A,
// so one material serves the whole city (windows glow via EMISSION).
// wetness darkens albedo and adds a sheen for the rain/wet-street look.
uniform float emission_boost : hint_range(0.0, 4.0) = 2.3;
uniform float wetness : hint_range(0.0, 1.0) = 0.0;

varying vec4 v_col;

void vertex() {
	v_col = COLOR;
}

void fragment() {
	vec3 albedo = v_col.rgb * mix(1.0, 0.62, wetness);
	ALBEDO = albedo;
	EMISSION = v_col.rgb * v_col.a * emission_boost;
	SPECULAR = 0.55 * wetness;
	ROUGHNESS = mix(0.95, 0.18, wetness);
}
