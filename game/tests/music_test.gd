extends SceneTree
## Exercise the actual bundled files, including the decoder crossing each loop boundary.
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	AudioServer.set_bus_mute(0,true)
	var state = ValleyState.new()
	state.music_enabled = true
	var music = FarmMusic.new()
	root.add_child(music)
	music.setup(state,false)
	for context in ["day","night","pond","bakery"]:
		music.step(2.0,context)
		var player = music.players[music.active]
		if music.current_path != "res://assets/audio/music/"+context+".mp3": failures.append(context+" resolves bundled track")
		if not player.stream is AudioStreamMP3 or not player.stream.loop: failures.append(context+" MP3 looping enabled")
		if player.stream.get_length() < 90: failures.append(context+" full track duration")
		player.seek(player.stream.get_length()-0.15)
		await create_timer(0.65).timeout
		if not player.playing or player.get_playback_position() > 2.0: failures.append(context+" playback wraps at actual track end")
		print("MUSIC LOOP: ",context," ",snappedf(player.stream.get_length(),0.01),"s; wrapped position ",snappedf(player.get_playback_position(),0.01))
	music.step(2.0,"missing-a")
	var fallback_voice = music.active
	music.step(0.1,"missing-b")
	if music.active != fallback_voice or not music.current_path.ends_with("farm-theme.mp3"): failures.append("shared fallback stays playing")
	state.music_enabled = false
	music.step(2.0,"missing-b")
	if music.players[0].playing or music.players[1].playing: failures.append("mute stops both voices")
	music.shutdown()
	music.queue_free()
	await create_timer(0.25).timeout
	for failure in failures: push_error(failure)
	print("MUSIC TESTS: ",failures.size()," failures")
	quit(0 if failures.is_empty() else 1)
