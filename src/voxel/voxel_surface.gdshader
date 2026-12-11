shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_back;

// Shared surface for every voxel chunk. Vertex color carries the block albedo,
// baked per-vertex AO and per-face shade in RGB, and the emissive strength in A,
// so one material serves the whole city (windows glow via EMISSION).
uniform float emission_boost : hint_range(0.0, 4.0) = 1.8;

varying vec4 v_col;

void vertex() {
	v_col = COLOR;
}

void fragment() {
	ALBEDO = v_col.rgb;
	EMISSION = v_col.rgb * v_col.a * emission_boost;
}
