extends SceneTree
## Cost of one shared flow field: breadth-first distances from the player over the whole arena grid.
func _initialize() -> void:
	const W := 64
	var walls := PackedByteArray()
	walls.resize(W * W)
	seed(1)
	for i in W * W:
		var edge := i % W == 0 or i % W == W - 1 or i < W or i >= W * (W - 1)
		walls[i] = 1 if edge or randf() < 0.15 else 0
	var times: Array[float] = []
	for run in 60:
		var t0 := Time.get_ticks_usec()
		var dist := PackedInt32Array()
		dist.resize(W * W)
		dist.fill(-1)
		var queue := PackedInt32Array()
		queue.resize(W * W)
		var start := 32 * W + 32 + run % 5
		dist[start] = 0
		queue[0] = start
		var a := 0
		var b := 1
		while a < b:
			var c := queue[a]
			a += 1
			var d := dist[c] + 1
			for o: int in [1, -1, W, -W]:
				var n := c + o
				if dist[n] < 0 and walls[n] == 0:
					dist[n] = d
					queue[b] = n
					b += 1
		times.append((Time.get_ticks_usec() - t0) / 1000.0)
	times.sort()
	print("flow field %dx%d: median %.2f ms, worst %.2f ms" % [W, W, times[30], times[59]])
	quit()
