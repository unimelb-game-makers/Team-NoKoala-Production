class_name FpsGraph
extends Control

@export var max_samples: int = 120
@export var sample_interval: float = 0.05
@export var min_top_fps: float = 60.0
@export var max_top_fps: float = 240.0

var _samples: PackedFloat32Array = PackedFloat32Array()
var _elapsed: float = 0.0
var _max_frame_delta: float = 0.0


func _ready() -> void:
	if custom_minimum_size.y <= 0.0:
		custom_minimum_size.y = 64.0


func _process(delta: float) -> void:
	if not is_visible_in_tree() or delta <= 0.0:
		return

	# Track the worst (longest) frame inside each time bucket so brief hitches
	# and full freezes are never smoothed over by Engine.get_frames_per_second().
	_max_frame_delta = maxf(_max_frame_delta, delta)
	_elapsed += delta
	if _elapsed < sample_interval:
		return

	var bucket_fps := minf(1.0 / _max_frame_delta, max_top_fps)
	var steps := mini(int(_elapsed / sample_interval), max_samples)
	_elapsed = fmod(_elapsed, sample_interval)

	for _i in steps:
		_samples.append(bucket_fps)

	if _samples.size() > max_samples:
		_samples = _samples.slice(_samples.size() - max_samples)

	_max_frame_delta = 0.0
	queue_redraw()


func record_sample(fps: float = -1.0) -> void:
	var value := fps if fps >= 0.0 else Engine.get_frames_per_second()
	_samples.append(minf(value, max_top_fps))
	if _samples.size() > max_samples:
		_samples = _samples.slice(_samples.size() - max_samples)
	queue_redraw()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	if rect.size.x <= 2.0 or rect.size.y <= 2.0:
		return

	draw_rect(rect, Color(0.08, 0.09, 0.11, 0.85), true)
	draw_rect(rect, Color(1.0, 1.0, 1.0, 0.18), false, 1.0)

	var pad := 4.0
	var plot_h := maxf(1.0, rect.size.y - pad * 2.0)
	var top_fps := _compute_top_fps()

	for ref_fps: float in [30.0, 60.0]:
		if ref_fps <= top_fps:
			var ref_y: float = rect.size.y - pad - (ref_fps / top_fps) * plot_h
			draw_line(
				Vector2(1.0, ref_y),
				Vector2(rect.size.x - 1.0, ref_y),
				Color(1.0, 1.0, 1.0, 0.16),
				1.0
			)

	var count := _samples.size()
	if count < 2:
		return

	var step_x := (rect.size.x - pad * 2.0) / float(maxi(1, max_samples - 1))
	var points := PackedVector2Array()
	points.resize(count)

	for i in count:
		var x := rect.size.x - pad - float(count - 1 - i) * step_x
		var normalized := clampf(_samples[i] / top_fps, 0.0, 1.0)
		var y := rect.size.y - pad - normalized * plot_h
		points[i] = Vector2(x, y)

	draw_polyline(points, Color(0.35, 0.9, 0.55, 1.0), 1.5, true)


func _compute_top_fps() -> float:
	var peak := min_top_fps
	for sample in _samples:
		if sample > peak:
			peak = sample
	return clampf(ceilf(peak / 30.0) * 30.0, min_top_fps, max_top_fps)
