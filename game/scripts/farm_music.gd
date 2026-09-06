class_name FarmMusic
extends Node
## User-supplied scene music plays locally; the original theme remains a missing-track fallback.
const TRACKS = {"day":"溪谷的呼吸","night":"窗畔谷风","pond":"粼粼日光","bakery":"麦田上的阳光"}
var players: Array[AudioStreamPlayer] = []
var gains: Array[float] = [0.0,0.0]
var active: int = 0
var current_path: String = ""
var resolved: Dictionary = {}
var title: String = ""
var model: ValleyState
var silent: bool = false
var closing: bool = false

func setup(state: ValleyState, quiet: bool) -> void:
	model = state
	silent = quiet
	for i in range(2):
		var voice = AudioStreamPlayer.new()
		voice.volume_db = -70
		add_child(voice)
		players.append(voice)

func track_for(scene: String) -> String:
	if resolved.has(scene): return resolved[scene]
	for extension in ["ogg","mp3","wav"]:
		var path = "res://assets/audio/music/"+scene+"."+extension
		if ResourceLoader.exists(path):
			resolved[scene] = path
			return path
	resolved[scene] = "res://assets/audio/music/farm-theme.mp3"
	return resolved[scene]

func step(delta: float, scene: String) -> void:
	if closing: return
	var desired: String = track_for(scene)
	if desired != current_path:
		current_path = desired
		title = "原有农场主题" if desired.ends_with("farm-theme.mp3") else str(TRACKS.get(scene,"溪谷音乐"))
		active = 1-active
		players[active].stop()
		var music = load(desired).duplicate()
		if music is AudioStreamMP3 or music is AudioStreamOggVorbis: music.loop = true
		elif music is AudioStreamWAV:
			music.loop_mode = AudioStreamWAV.LOOP_FORWARD
			music.loop_begin = 0
			music.loop_end = int(music.get_length()*music.mix_rate)
		players[active].stream = music
		gains[active] = 0
		players[active].volume_db = -70
		if not silent and model.music_enabled: players[active].play()
	for i in range(2):
		var target: float = 1.0 if i == active and model.music_enabled and not silent else 0.0
		gains[i] = move_toward(gains[i],target,delta/1.5)
		if gains[i] > 0 and not players[i].playing: players[i].play()
		players[i].volume_db = linear_to_db(maxf(0.0001,gains[i]*model.music_volume))
		if gains[i] == 0 and players[i].playing: players[i].stop()

func shutdown() -> void:
	closing = true
	for player in players:
		player.stop()
		player.stream = null
	gains = [0.0,0.0]

func _exit_tree() -> void:
	shutdown()
