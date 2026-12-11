extends Node
## Headless CI smoke test: builds the world, meshes every chunk, then instances
## the real main scene and lets it run for a few seconds. Exits 0 on success,
## 1 on failure. Stage timings are printed so CI logs pinpoint any stall.

var _chunks: ChunkManager
var _builder: WorldBuilder
var _main: Node3D
var _phase := "build"
var _t0 := 0

func _ready() -> void:
	_t0 = Time.get_ticks_msec()
	print("SMOKE: begin")
	_chunks = ChunkManager.new()
	add_child(_chunks)
	_builder = WorldBuilder.new(_chunks)
	add_child(_builder)
	_builder.build()
	print("SMOKE: world built in %d ms (%d chunks)" % [
		Time.get_ticks_msec() - _t0, _chunks.data.chunk_coords().size()])
	_phase = "mesh"

func _process(_delta: float) -> void:
	var elapsed := Time.get_ticks_msec() - _t0
	match _phase:
		"mesh":
			var total := _chunks.data.chunk_coords().size()
			if total > 0 and _chunks.stats_chunks >= total:
				print("SMOKE: meshed %d chunks (%d verts) in %d ms total" % [
					_chunks.stats_chunks, _chunks.stats_vertices, elapsed])
				_builder.queue_free()
				_chunks.queue_free()
				print("SMOKE: instancing main scene")
				_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
				add_child(_main)
				_t0 = Time.get_ticks_msec()
				_phase = "main"
			elif elapsed > 90000:
				print("SMOKE: FAIL - meshing timeout, %d/%d chunks done" % [
					_chunks.stats_chunks, total])
				get_tree().quit(1)
		"main":
			if elapsed > 8000:
				print("SMOKE: PASS - main scene ran for 8s")
				get_tree().quit(0)
