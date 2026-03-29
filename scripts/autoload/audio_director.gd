extends Node

signal music_state_changed(state_id: String)
signal sfx_played(sfx_id: String)

const SFX_PLAYER_COUNT := 10

var _music_lookup: Dictionary = {}
var _sfx_lookup: Dictionary = {}
var _current_state := "exploration"
var _music_player: AudioStreamPlayer
var _registered_music_streams: Dictionary = {}
var _registered_sfx_streams: Dictionary = {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _rng := RandomNumberGenerator.new()
var _next_sfx_player_index: int = 0
var _music_tween: Tween
var _base_music_volume_db: float = -12.0

func _ready() -> void:
	_rng.randomize()
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Master"
	_music_player.finished.connect(_on_music_finished)
	add_child(_music_player)
	for _index in range(SFX_PLAYER_COUNT):
		var sfx_player := AudioStreamPlayer.new()
		sfx_player.bus = "Master"
		add_child(sfx_player)
		_sfx_players.append(sfx_player)
	refresh_config()
	set_music_state(_current_state)

func refresh_config() -> void:
	_music_lookup = ContentRegistry.get_music_states_by_id()
	_sfx_lookup = ContentRegistry.get_sfx_by_id()
	_registered_music_streams.clear()
	for state_id in _music_lookup.keys():
		var state_data: Dictionary = _music_lookup[state_id]
		var stream: AudioStream = _load_audio_stream(str(state_data.get("stream_path", "")))
		if stream != null:
			_registered_music_streams[state_id] = stream
	_registered_sfx_streams.clear()
	for sfx_id in _sfx_lookup.keys():
		var sfx_data: Dictionary = _sfx_lookup[sfx_id]
		var stream: AudioStream = _load_audio_stream(str(sfx_data.get("stream_path", "")))
		if stream != null:
			_registered_sfx_streams[sfx_id] = stream

func register_music_stream(state_id: String, stream: AudioStream) -> void:
	_registered_music_streams[state_id] = stream
	if state_id == _current_state:
		_apply_stream(stream)

func set_music_state(state_id: String) -> void:
	if state_id == "":
		return
	if _music_lookup.is_empty() or not _registered_music_streams.has(state_id):
		refresh_config()
	_current_state = state_id
	var state_data: Dictionary = _music_lookup.get(state_id, {})
	_base_music_volume_db = float(state_data.get("volume_db", -12.0))
	if _music_tween != null:
		_music_tween.kill()
		_music_tween = null
	_music_player.volume_db = _base_music_volume_db
	if _registered_music_streams.has(state_id):
		_apply_stream(_registered_music_streams[state_id])
	music_state_changed.emit(state_id)

func get_current_state() -> String:
	return _current_state

func play_sfx(sfx_id: String, pitch_scale: float = 1.0, volume_offset_db: float = 0.0) -> void:
	if sfx_id == "":
		return
	if _sfx_lookup.is_empty():
		refresh_config()
	if not _registered_sfx_streams.has(sfx_id):
		refresh_config()
		if not _registered_sfx_streams.has(sfx_id):
			return
	var sfx_data: Dictionary = _sfx_lookup.get(sfx_id, {})
	var player: AudioStreamPlayer = _get_next_sfx_player()
	player.stop()
	player.stream = _registered_sfx_streams[sfx_id]
	var final_pitch: float = float(sfx_data.get("pitch_scale", 1.0)) * pitch_scale
	var pitch_jitter: float = float(sfx_data.get("pitch_jitter", 0.0))
	if pitch_jitter > 0.0:
		final_pitch *= _rng.randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	player.pitch_scale = clampf(final_pitch, 0.5, 2.0)
	player.volume_db = float(sfx_data.get("volume_db", -8.0)) + volume_offset_db
	player.play()
	var music_duck_db: float = float(sfx_data.get("music_duck_db", 0.0))
	var music_duck_duration: float = float(sfx_data.get("music_duck_duration", 0.0))
	if music_duck_db < 0.0 and music_duck_duration > 0.0:
		_duck_music(music_duck_db, music_duck_duration)
	sfx_played.emit(sfx_id)

func _apply_stream(stream: AudioStream) -> void:
	if _music_player.stream == stream and _music_player.playing:
		return
	_music_player.stop()
	_music_player.stream = stream
	_music_player.play()

func _load_audio_stream(path: String) -> AudioStream:
	if path == "":
		return null
	if ResourceLoader.exists(path):
		var resource = load(path)
		if resource is AudioStream:
			return resource
	var extension: String = path.get_extension().to_lower()
	if extension == "wav":
		var absolute_path: String = ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(absolute_path):
			var wav_stream: AudioStreamWAV = AudioStreamWAV.load_from_file(absolute_path)
			if wav_stream != null:
				return wav_stream
	return null

func _get_next_sfx_player() -> AudioStreamPlayer:
	for player in _sfx_players:
		if not player.playing:
			return player
	if _sfx_players.is_empty():
		return _music_player
	var player: AudioStreamPlayer = _sfx_players[_next_sfx_player_index % _sfx_players.size()]
	_next_sfx_player_index = (_next_sfx_player_index + 1) % _sfx_players.size()
	return player

func _duck_music(duck_db: float, hold_duration: float) -> void:
	if _music_player == null or _music_player.get_tree() == null:
		return
	if _music_tween != null:
		_music_tween.kill()
	var duck_target: float = _base_music_volume_db + duck_db
	_music_tween = _music_player.create_tween()
	_music_tween.set_trans(Tween.TRANS_SINE)
	_music_tween.set_ease(Tween.EASE_OUT)
	_music_tween.tween_property(_music_player, "volume_db", duck_target, 0.04)
	_music_tween.tween_interval(hold_duration)
	_music_tween.tween_property(_music_player, "volume_db", _base_music_volume_db, 0.18)
	_music_tween.finished.connect(func() -> void:
		_music_tween = null
	)

func _on_music_finished() -> void:
	var state_data: Dictionary = _music_lookup.get(_current_state, {})
	if bool(state_data.get("loop", false)) and _music_player.stream != null:
		_music_player.play()
