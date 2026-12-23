extends Node
# Efectos de sonido del juego: WAV cortos generados por tools/make_sounds.py en assets/sfx/.
# Pool de AudioStreamPlayer para solapar varios sonidos; ignora nombres sin recurso.
# Los sonidos de menú usan el pool UI (bus UI, hijo de SFX); el juego usa el pool SFX.

const SFX_DIR := "res://assets/sfx/"
const VOICES := 10
const UI_VOICES := 4
const MIN_GAP := 0.035

var streams := {}
var players: Array = []
var ui_players: Array = []
var next := 0
var ui_next := 0
var muted := false
var _last_played := {}
# Ultimo sonido reproducido (para pruebas y diagnostico del catalogo de efectos).
var last_played_name := ""
var last_was_ui := false
var play_calls := 0


func _ready() -> void:
    var sfx_bus := AudioServer.get_bus_index("SFX")
    for i in VOICES:
        var p := AudioStreamPlayer.new()
        if sfx_bus >= 0:
            p.bus = "SFX"
        add_child(p)
        players.append(p)
    var ui_bus := AudioServer.get_bus_index("UI")
    for i in UI_VOICES:
        var p := AudioStreamPlayer.new()
        if ui_bus >= 0:
            p.bus = "UI"
        add_child(p)
        ui_players.append(p)


func _exit_tree() -> void:
    for p in players:
        p.stop()
        p.stream = null
    for p in ui_players:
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


func play(sfx_name: String, volume_db: float = 0.0, pitch_var: float = 0.06, min_gap: float = MIN_GAP, pitch_scale: float = 1.0) -> void:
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
    p.pitch_scale = pitch_scale + randf_range(-pitch_var, pitch_var)
    p.play()
    last_played_name = sfx_name
    last_was_ui = false
    play_calls += 1


func play_ui(sfx_name: String, volume_db: float = 0.0, pitch_var: float = 0.06, min_gap: float = MIN_GAP, pitch_scale: float = 1.0) -> void:
    if muted or ui_players.is_empty():
        return
    var s := stream(sfx_name)
    if s == null:
        return
    var key := "ui:" + sfx_name
    var now := Time.get_ticks_msec() / 1000.0
    if now - float(_last_played.get(key, -10.0)) < min_gap:
        return
    _last_played[key] = now
    var p: AudioStreamPlayer = ui_players[ui_next]
    ui_next = (ui_next + 1) % ui_players.size()
    p.stream = s
    p.volume_db = volume_db
    p.pitch_scale = pitch_scale + randf_range(-pitch_var, pitch_var)
    p.play()
    last_played_name = sfx_name
    last_was_ui = true
    play_calls += 1
