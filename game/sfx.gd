extends Node
# Efectos de sonido del juego: WAV cortos generados por tools/make_sounds.py en assets/sfx/.
# Pool de AudioStreamPlayer para solapar varios sonidos; ignora nombres sin recurso.

const SFX_DIR := "res://assets/sfx/"
const VOICES := 10
const MIN_GAP := 0.035

var streams := {}
var players: Array = []
var next := 0
var muted := false
var _last_played := {}


func _ready() -> void:
    var sfx_bus := AudioServer.get_bus_index("SFX")
    for i in VOICES:
        var p := AudioStreamPlayer.new()
        if sfx_bus >= 0:
            p.bus = "SFX"
        add_child(p)
        players.append(p)


func _exit_tree() -> void:
    for p in players:
        p.stop()
        p.stream = null
    streams.clear()


func stream(sfx_name: String) -> AudioStream:
    if not streams.has(sfx_name):
        var path := SFX_DIR + sfx_name + ".wav"
        streams[sfx_name] = load(path) if ResourceLoader.exists(path) else null
    return streams[sfx_name]


func has(sfx_name: String) -> bool:
    return stream(sfx_name) != null


func play(sfx_name: String, volume_db: float = 0.0, pitch_var: float = 0.06, min_gap: float = MIN_GAP) -> void:
    if muted or players.is_empty():
        return
    var s := stream(sfx_name)
    if s == null:
        return
    var now := Time.get_ticks_msec() / 1000.0
    if now - float(_last_played.get(sfx_name, -10.0)) < min_gap:
        return
    _last_played[sfx_name] = now
    var p: AudioStreamPlayer = players[next]
    next = (next + 1) % players.size()
    p.stream = s
    p.volume_db = volume_db
    p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
    p.play()
