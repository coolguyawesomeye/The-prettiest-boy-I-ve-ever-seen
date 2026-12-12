extends AudioStreamPlayer


var bpm = 120
var beat := 0.0
# Called when the node enters the scene tree for the first time.

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	if playing:
		var pos := get_playback_position() + AudioServer.get_time_since_last_mix() * pitch_scale
		beat = (maxf(pos, 0.0) -Game.offset_ms / 1000.0) * bpm / 60.0
