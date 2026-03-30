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
var _current_music_stream: AudioStream
var _current_music_variant_index: int = -1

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
		var streams: Array[AudioStream] = []
		for path in _extract_music_paths(state_data):
			var stream: AudioStream = _load_audio_stream(path)
			if stream != null:
				streams.append(stream)
		if not streams.is_empty():
			_registered_music_streams[state_id] = streams
	_registered_sfx_streams.clear()
	for sfx_id in _sfx_lookup.keys():
		var sfx_data: Dictionary = _sfx_lookup[sfx_id]
		var stream: AudioStream = _load_audio_stream(str(sfx_data.get("stream_path", "")))
		if stream != null:
			_registered_sfx_streams[sfx_id] = stream

func register_music_stream(state_id: String, stream: AudioStream) -> void:
	if stream == null:
		return
	var streams: Array[AudioStream] = _registered_music_streams.get(state_id, [])
	streams.append(stream)
	_registered_music_streams[state_id] = streams
	if state_id == _current_state:
		_apply_music_state_stream(state_id)

func set_music_state(state_id: String) -> void:
	if state_id == "":
		return
	if _music_lookup.is_empty() or not _registered_music_streams.has(state_id):
		refresh_config()
	var state_changed: bool = state_id != _current_state
	_current_state = state_id
	var state_data: Dictionary = _music_lookup.get(state_id, {})
	_base_music_volume_db = float(state_data.get("volume_db", -12.0))
	if _music_tween != null:
		_music_tween.kill()
		_music_tween = null
	_music_player.volume_db = _base_music_volume_db
	if state_changed:
		_current_music_stream = null
		_current_music_variant_index = -1
	if _registered_music_streams.has(state_id):
		_apply_music_state_stream(state_id)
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

func _apply_stream(stream: AudioStream, force_restart: bool = false) -> void:
	if not force_restart and _music_player.stream == stream and _music_player.playing:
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
	var absolute_path: String = ProjectSettings.globalize_path(path)
	if extension == "ogg":
		if FileAccess.file_exists(absolute_path):
			var ogg_stream: AudioStreamOggVorbis = AudioStreamOggVorbis.load_from_file(absolute_path)
			if ogg_stream != null:
				return ogg_stream
	if extension == "mp3":
		if FileAccess.file_exists(absolute_path):
			var mp3_stream: AudioStreamMP3 = AudioStreamMP3.load_from_file(absolute_path)
			if mp3_stream != null:
				return mp3_stream
	if extension == "wav":
		if FileAccess.file_exists(absolute_path):
			var wav_stream: AudioStreamWAV = AudioStreamWAV.load_from_file(absolute_path)
			if wav_stream != null:
				return wav_stream
	return null

func _extract_music_paths(state_data: Dictionary) -> Array[String]:
	var paths: Array[String] = []
	var seen: Dictionary = {}
	for value in state_data.get("stream_paths", []):
		var path: String = str(value)
		if path == "" or seen.has(path):
			continue
		seen[path] = true
		paths.append(path)
	var single_path: String = str(state_data.get("stream_path", ""))
	if single_path != "" and not seen.has(single_path):
		paths.append(single_path)
	return paths

func _apply_music_state_stream(state_id: String, avoid_current_variant: bool = false) -> void:
	var stream: AudioStream = _pick_music_stream(state_id, avoid_current_variant)
	if stream == null:
		return
	var force_restart: bool = avoid_current_variant or _music_player.stream != stream or not _music_player.playing
	_apply_stream(stream, force_restart)

func _pick_music_stream(state_id: String, avoid_current_variant: bool) -> AudioStream:
	var streams: Array[AudioStream] = _registered_music_streams.get(state_id, [])
	if streams.is_empty():
		return null
	if (
		state_id == _current_state
		and not avoid_current_variant
		and _current_music_stream != null
		and _music_player.playing
		and _music_player.stream == _current_music_stream
	):
		return _current_music_stream
	var candidate_indexes: Array[int] = []
	for index in range(streams.size()):
		if state_id == _current_state and avoid_current_variant and index == _current_music_variant_index and streams.size() > 1:
			continue
		candidate_indexes.append(index)
	if candidate_indexes.is_empty():
		candidate_indexes.append(0)
	var next_index: int = candidate_indexes[_rng.randi_range(0, candidate_indexes.size() - 1)]
	_current_music_variant_index = next_index
	_current_music_stream = streams[next_index]
	return _current_music_stream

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
		_apply_music_state_stream(_current_state, true)
