extends SceneTree
## How long does a frame take, without waiting for the screen? Needs a window; run it alone.
## godot --path . --script res://tools/measure_frames.gd -- bot god seed=2 skip=520 map=0 [seconds=8]

var times := PackedFloat32Array()
var gpu := PackedFloat32Array()


func _initialize() -> void:
	await process_frame
	var seconds := 8.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("seconds="):
			seconds = float(a.trim_prefix("seconds="))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	change_scene_to_file("res://main.tscn")
	for i in 90:
		await process_frame
	var last := Time.get_ticks_usec()
	var end := last + int(seconds * 1e6)
	var most := 0
	while last < end:
		await process_frame
		var now := Time.get_ticks_usec()
		times.append((now - last) / 1000.0)
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
		most = maxi(most, int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
		last = now
	times.sort()
	gpu.sort()
	var n := times.size()
	print("frames %d  median %.1f ms  95%% %.1f ms  99%% %.1f ms  worst %.1f ms | gpu median %.1f ms  95%% %.1f ms | %.2f million triangles" % [
			n, times[n / 2], times[int(n * 0.95)], times[int(n * 0.99)], times[n - 1], gpu[n / 2], gpu[int(n * 0.95)], most / 1e6])
	quit()
