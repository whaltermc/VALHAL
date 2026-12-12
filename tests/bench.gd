extends SceneTree
func _init() -> void:
	var cm := ChunkManager.new()
	var tb: Object = load("res://src/world/town_builder.gd").new(cm)
	var coords: Array = []
	for cz in range(6, 9):
		for cx in range(6, 9):
			coords.append(Vector3i(cx, 0, cz))
	for c in coords:
		tb.call("_generate_chunk", c.x, c.z)
	var out := {}
	for stride in [1, 2, 4]:
		var t := 0
		for c in coords:
			var snap := cm.data.snapshot()
			var t0 := Time.get_ticks_usec()
			cm._mesher.build_arrays(snap, c, stride)
			t += Time.get_ticks_usec() - t0
		out[stride] = t / coords.size()
	print("BENCH us_per_chunk stride1=%d stride2=%d stride4=%d" % [
		out[1], out[2], out[4]])
	quit(0)
