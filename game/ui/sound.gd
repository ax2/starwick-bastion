extends Node
var music := AudioStreamPlayer.new()
var voices: Array[AudioStreamPlayer] = []
var samples := {}
var enabled := true
var music_on := true
var cursor := 0
var times := {}
var current := ""

func _ready():
	add_child(music)
	music.volume_db = -13
	for i in range(12):
		var player := AudioStreamPlayer.new()
		add_child(player)
		voices.append(player)
	for s in ["win","defeat","merge","deploy","select","alarm","skill","impact","shot","break","dawn","siege"]:
		samples[s] = load("res://audio/%s.ogg"%s)
	for i in range(3):
		samples["ultimate"+str(i)] = load("res://audio/ultimate%d.ogg"%i)
	samples["attack0"]=samples.shot
	for i in range(1,9):
		samples["attack"+str(i)] = load("res://audio/attack%d.ogg"%i)

func score(id: String):
	if DisplayServer.get_name()=="headless":
		return
	if id != current:
		current = id
		music.stream = samples[id]
		music.stream.loop = true
		if music_on:
			music.play()
	elif music_on != music.playing:
		if music_on:
			music.play()
		else:
			music.stop()

func play(id: String):
	var now := Time.get_ticks_msec()
	var attack := id.begins_with("attack")
	var channel := "shot" if attack else id
	if DisplayServer.get_name()=="headless" or not enabled or now - times.get(channel,-500) < (100 if attack else (140 if id=="impact" else 55)):
		return
	times[channel] = now
	var v = voices[cursor]
	cursor = (cursor+1)%voices.size()
	v.stream = samples[id]
	v.volume_db = -13 if attack or id=="impact" else -5
	v.play()
