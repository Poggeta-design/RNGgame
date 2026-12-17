extends Node
## Small pooled sound player for the synth effects in assets/sfx.

const NAMES := ["roll", "coin", "rare", "epic", "legend", "combo", "buy", "deny", "prestige",
	"card", "hand", "reel", "jackpot", "tick", "unlock", "charge", "nova", "constellation", "event", "warp", "bad"]
const POOL := 14

var streams := {}
var players: Array[AudioStreamPlayer] = []
var next := 0
var last_played := {}


func _ready() -> void:
	for n in NAMES:
		var path := "res://assets/sfx/%s.wav" % n
		if ResourceLoader.exists(path):
			streams[n] = load(path)
	for i in POOL:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)


## min_gap stops the same sound from stacking up during fast auto-rolls.
func play(name: String, pitch: float = 1.0, volume_db: float = 0.0, min_gap: float = 0.03) -> void:
	if not streams.has(name):
		return
	var vol: float = Game.settings.get("sfx", 0.7)
	if vol <= 0.001:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - last_played.get(name, -10.0) < min_gap:
		return
	last_played[name] = now
	var p := players[next]
	next = (next + 1) % players.size()
	p.stream = streams[name]
	p.pitch_scale = pitch
	p.volume_db = volume_db + linear_to_db(vol)
	p.play()
