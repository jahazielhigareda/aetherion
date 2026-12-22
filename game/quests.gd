extends RefCounted
# Misiones del jugador (Fase 3): estado por misión y progreso de derrotas.
# Las definiciones están en data.json ("quests"). En red, el anfitrión guarda una copia
# por cliente (quests_remote en preview.gd) y envía el estado con s2c_quest.
# Estados: "none" (sin aceptar), "active" (en curso), "done" (entregada).

const GameData = preload("res://game_data.gd")

var states := {}   # quest_id -> {"status": String, "kills": int}


func status(id: String) -> String:
    if not GameData.quests().has(id):
        return ""
    return str(states.get(id, {}).get("status", "none"))


func kills(id: String) -> int:
    return int(states.get(id, {}).get("kills", 0))


func need(id: String) -> int:
    return maxi(1, int(GameData.quest(id).get("need", 1)))


func is_ready(id: String) -> bool:
    return status(id) == "active" and kills(id) >= need(id)


func can_accept(id: String) -> bool:
    return GameData.quests().has(id) and status(id) == "none"


func accept(id: String) -> bool:
    if not can_accept(id):
        return false
    states[id] = {"status": "active", "kills": 0}
    return true


# Suma una derrota del tipo `kind` (clave interna de criatura: lobo, goblin, orco, trol, jefe)
# a las misiones activas que la piden. Devuelve las misiones que avanzaron.
func add_kill(kind: String) -> Array:
    var advanced: Array = []
    for id in GameData.quests().keys():
        var def: Dictionary = GameData.quest(id)
        if str(def.get("kind", "")) != kind:
            continue
        if status(id) != "active":
            continue
        var st: Dictionary = states.get(id, {"status": "active", "kills": 0})
        var before := int(st.get("kills", 0))
        st["kills"] = mini(need(id), before + 1)
        states[id] = st
        if int(st["kills"]) > before:
            advanced.append(id)
    return advanced


# Entrega la misión si está lista. Devuelve la recompensa en Aureus (0 si no).
func turn_in(id: String) -> int:
    if not is_ready(id):
        return 0
    states[id]["status"] = "done"
    return int(GameData.quest(id).get("reward_aureus", 0))


# Estado serializable (para el anfitrión y s2c_quest).
func export_state() -> Dictionary:
    var out := {}
    for id in states.keys():
        out[id] = {"status": str(states[id].get("status", "none")), "kills": int(states[id].get("kills", 0))}
    return out


# Aplica el estado validado por el anfitrión. Lo que no venga en `state` vuelve a "none".
func apply_state(state: Dictionary) -> void:
    states.clear()
    if not (state is Dictionary):
        return
    for id in state.keys():
        if not GameData.quests().has(id):
            continue
        var s: Dictionary = state[id]
        states[id] = {"status": str(s.get("status", "none")), "kills": int(s.get("kills", 0))}
