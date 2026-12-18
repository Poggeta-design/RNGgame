extends Node
## Sound effects and music. Effects are pooled; music crossfades between tracks.

const SFX := ["hover", "click", "roll", "ping", "land1", "land2", "land3", "land4", "shimmer", "buy",
	"milestone", "deny", "open", "unlock", "boon_ready", "boon_pick", "shuffle", "omen", "star_appear",
	"star_catch", "reforge", "ascend", "feat", "riser1", "riser2", "riser3", "hit1", "hit2", "hit3",
	"capsule_shake", "capsule_open", "charm_new", "level_up", "place", "coin"]
const TRACKS := ["res://assets/music/forge_a.ogg", "res://assets/music/forge_b.ogg"]
const POOL := 18

var streams := {}
var players: Array[AudioStreamPlayer] = []
var next := 0
var last := {}
var music: Array[AudioStreamPlayer] = []
var track := 0
var ducked := false
var music_started := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in SFX:
		var path := "res://assets/sfx/%s.wav" % n
		if ResourceLoader.exists(path):
			streams[n] = load(path)
	for i in POOL:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		players.append(p)
	for i in 2:
		var m := AudioStreamPlayer.new()
		add_child(m)
		music.append(m)
		m.finished.connect(_on_track_end.bind(i))


func _vol(kind: String) -> float:
	var s: Dictionary = Game.settings
	return float(s.get("master", 0.8)) * float(s.get(kind, 0.8))


func play(name: String, pitch: float = 1.0, volume_db: float = 0.0, min_gap: float = 0.03) -> void:
	if not streams.has(name):
		return
	var vol := _vol("sfx")
	if vol <= 0.001:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(last.get(name, -10.0)) < min_gap:
		return
	last[name] = now
	var p := players[next]
	next = (next + 1) % players.size()
	p.stream = streams[name]
	p.pitch_scale = clampf(pitch, 0.25, 4.0)
	p.volume_db = volume_db + linear_to_db(vol)
	p.play()


func start_music() -> void:
	if music_started:
		return
	music_started = true
	track = 0
	_play_track(0, true)


func _play_track(slot: int, fade: bool) -> void:
	var path: String = TRACKS[track % TRACKS.size()]
	if not ResourceLoader.exists(path):
		return
	var m := music[slot]
	m.stream = load(path)
	m.volume_db = -60.0 if fade else _music_db()
	m.play()
	if fade:
		create_tween().tween_property(m, "volume_db", _music_db(), 4.0)


func _on_track_end(slot: int) -> void:
	track += 1
	_play_track(slot, false)


func _music_db() -> float:
	var v := _vol("music") * (0.35 if ducked else 1.0)
	return linear_to_db(maxf(v, 0.0001)) - 6.0


func duck(on: bool) -> void:
	ducked = on
	update_volume()


func update_volume() -> void:
	for m in music:
		if m.playing:
			m.volume_db = _music_db()
