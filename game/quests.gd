extends RefCounted
# Misiones del jugador: estado por misión y progreso de derrotas.
# Las definiciones viven en data.json ("quests") y en neighbors.json ("quests", casas de
# Valdoria, Fase C). En red, el anfitrión guarda una copia por cliente (quests_remote en
# preview.gd) y envía el estado con s2c_quest.
# Estados: "none" (sin aceptar), "active" (en curso), "done" (entregada).

const GameData = preload("res://game_data.gd")
const Neighbors = preload("res://neighbors.gd")
const VisitableServices = preload("res://valdoria_services.gd")

var states := {}   # quest_id -> {"status": String, "kills": int}


# Todas las definiciones (Valdoria + data.json; data.json gana si hay colisión de id).
static func all_defs() -> Dictionary:
    var out := {}
    var svc_q: Dictionary = VisitableServices.quests()
    for id in svc_q.keys():
        var ds = svc_q[id]
        if ds is Dictionary:
            out[str(id)] = ds
    var local_q: Dictionary = Neighbors.quests()
    for id in local_q.keys():
        var d = local_q[id]
        if d is Dictionary:
            out[str(id)] = d
    var base: Dictionary = GameData.quests()
    for id in base.keys():
        var d = base[id]
        if d is Dictionary:
            out[str(id)] = d
    return out


static func def_of(id: String) -> Dictionary:
    var d: Dictionary = GameData.quest(id)
    if not d.is_empty():
        return d
    d = Neighbors.quest(id)
    if not d.is_empty():
        return d
    return VisitableServices.quest(id)


func status(id: String) -> String:
    if def_of(id).is_empty():
        return ""
    return str(states.get(id, {}).get("status", "none"))


func kills(id: String) -> int:
    return int(states.get(id, {}).get("kills", 0))


func need(id: String) -> int:
    return maxi(1, int(def_of(id).get("need", 1)))


func is_ready(id: String) -> bool:
    return status(id) == "active" and kills(id) >= need(id)


func can_accept(id: String) -> bool:
    return not def_of(id).is_empty() and status(id) == "none"


func accept(id: String) -> bool:
    if not can_accept(id):
        return false
    states[id] = {"status": "active", "kills": 0}
    return true


# Suma una derrota del tipo `kind` (clave interna de criatura: lobo, goblin, orco, trol, jefe)
# a las misiones activas que la piden. Devuelve las misiones que avanzaron.
func add_kill(kind: String) -> Array:
    var advanced: Array = []
    var defs: Dictionary = all_defs()
    for id in defs.keys():
        var def: Dictionary = defs[id]
        if str(def.get("kind", "")) != kind:
            continue
        if status(str(id)) != "active":
            continue
        var st: Dictionary = states.get(id, {"status": "active", "kills": 0})
        var before := int(st.get("kills", 0))
        st["kills"] = mini(need(str(id)), before + 1)
        states[id] = st
        if int(st["kills"]) > before:
            advanced.append(str(id))
    return advanced


# Entrega la misión si está lista. Devuelve la recompensa en Aureus (0 si no).
func turn_in(id: String) -> int:
    if not is_ready(id):
        return 0
    states[id]["status"] = "done"
    return int(def_of(id).get("reward_aureus", 0))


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
        if def_of(str(id)).is_empty():
            continue
        var s: Dictionary = state[id]
        states[id] = {"status": str(s.get("status", "none")), "kills": int(s.get("kills", 0))}
