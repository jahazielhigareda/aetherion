extends RefCounted
# Combate, inventario, economía y progresión del jugador.
# - Inventario único de 35 espacios: los objetos de equipo ocupan 1 y los materiales se apilan.
# - Monedero de Aureus separado del inventario (no ocupa espacios).
# - Estados de muerte del jugador: ALIVE, DYING, DEAD, RESPAWNING.
# - Progresión (Fase 4): nivel, XP y bonificaciones de PV/ataque/defensa en recalc().
# El botín y las tiendas futuras usan receive_item()/spend_aureus() como funciones centralizadas.

signal wallet_changed(balance: int, delta: int, reason: String)
signal inventory_changed
signal state_changed(old_state: int, new_state: int)
signal leveled_up(old_level: int, new_level: int)

enum State { ALIVE, DYING, DEAD, RESPAWNING }
const STATE_NAMES := ["ALIVE", "DYING", "DEAD", "RESPAWNING"]

const GameData = preload("res://game_data.gd")

# 8 ranuras al estilo Tibia / Ragnarok / Elden Ring:
# cabeza, amuleto, armadura, mano derecha, mano izquierda, anillo 1, anillo 2, botas.
const SLOTS := ["cabeza", "amuleto", "armadura", "mano_derecha", "mano_izquierda", "anillo_1", "anillo_2", "botas"]
const SLOT_NAMES := {
    "cabeza": "Cabeza", "amuleto": "Amuleto", "armadura": "Armadura",
    "mano_derecha": "Mano derecha", "mano_izquierda": "Mano izquierda",
    "anillo_1": "Anillo 1", "anillo_2": "Anillo 2", "botas": "Botas",
}
# tipo de objeto que acepta cada ranura
const SLOT_ACCEPTS := {
    "cabeza": "cabeza", "amuleto": "amuleto", "armadura": "armadura",
    "mano_derecha": "arma", "mano_izquierda": "escudo",
    "anillo_1": "anillo", "anillo_2": "anillo", "botas": "botas",
}
const KEY_SLOTS := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8]
const INVENTORY_CAPACITY := 35
const START_ITEMS := [["espada_hierro", 1], ["ropa_viaje", 1], ["botas_viaje", 1]]
const BASE_HP := 100.0
const BASE_ATK := 10.0
const BASE_DEF := 0.0
const BASE_CD := 0.55
const BASE_REACH := 2.2
const ATK_COOLDOWN := 0.55
const HURT_COOLDOWN := 0.45
const REGEN_DELAY := 4.0
const REGEN_RATE := 3.0

const ITEMS := {
    # armas (mano derecha): cd = espera entre golpes (s), reach = alcance (m)
    "daga": {"name": "Daga de cazador", "slot": "arma", "atk": 6, "def": 0, "hp": 0, "cd": 0.30, "reach": 1.8,
        "desc": "Ligera y rápida; ideal para golpes seguidos."},
    "espada_hierro": {"name": "Espada de hierro", "slot": "arma", "atk": 8, "def": 0, "hp": 0, "cd": 0.55, "reach": 2.2,
        "desc": "Arma sencilla y fiable de hoja recta."},
    "lanza": {"name": "Lanza de cazador", "slot": "arma", "atk": 13, "def": 0, "hp": 0, "cd": 0.62, "reach": 3.0,
        "desc": "Alcanza a distancia sin acercarse al enemigo."},
    "espada_acero": {"name": "Espada de acero", "slot": "arma", "atk": 16, "def": 0, "hp": 0, "cd": 0.50, "reach": 2.3,
        "desc": "Hoja templada con gema azul en la guarda."},
    "baston_arcano": {"name": "Bastón arcano", "slot": "arma", "atk": 15, "def": 0, "hp": 10, "cd": 0.55, "reach": 2.4,
        "desc": "Canaliza energía antigua y refuerza la vitalidad."},
    "mazo": {"name": "Mazo de piedra", "slot": "arma", "atk": 20, "def": 0, "hp": 0, "cd": 0.70, "reach": 2.2,
        "desc": "Pesado y lento; rompe armaduras."},
    "hacha_guerra": {"name": "Hacha de guerra", "slot": "arma", "atk": 24, "def": 0, "hp": 0, "cd": 0.72, "reach": 2.2,
        "desc": "Golpe devastador con filo de acero."},
    # escudos (mano izquierda)
    "escudo_madera": {"name": "Escudo de madera", "slot": "escudo", "atk": 0, "def": 3, "hp": 0,
        "desc": "Refuerzo ligero con aros de hierro."},
    "escudo_acero": {"name": "Escudo de acero", "slot": "escudo", "atk": 0, "def": 5, "hp": 0,
        "desc": "Escudo robusto con borde dorado."},
    "escudo_torre": {"name": "Escudo de torre", "slot": "escudo", "atk": 0, "def": 8, "hp": 0,
        "desc": "Gran escudo para contener embestidas."},
    # cabezas
    "casco_cuero": {"name": "Casco de cuero", "slot": "cabeza", "atk": 0, "def": 2, "hp": 0,
        "desc": "Protección sencilla para explorar."},
    "yelmo_hierro": {"name": "Yelmo de hierro", "slot": "cabeza", "atk": 0, "def": 5, "hp": 0,
        "desc": "Yelmo cerrado de placas de hierro."},
    "yelmo_alba": {"name": "Yelmo del alba", "slot": "cabeza", "atk": 0, "def": 3, "hp": 10,
        "desc": "Yelmo ceremonial con gema turquesa."},
    # armaduras
    "ropa_viaje": {"name": "Ropa de viaje", "slot": "armadura", "atk": 0, "def": 0, "hp": 0,
        "desc": "Ropa cómoda de aventurero."},
    "armadura_cuero": {"name": "Armadura de cuero", "slot": "armadura", "atk": 0, "def": 4, "hp": 0,
        "desc": "Cuero curtido con hombreras y correas."},
    "coraza_placas": {"name": "Coraza de placas", "slot": "armadura", "atk": 0, "def": 12, "hp": 0,
        "desc": "Acero pulido con detalles dorados."},
    # amuletos
    "amuleto_fuerza": {"name": "Amuleto de fuerza", "slot": "amuleto", "atk": 6, "def": 0, "hp": 0,
        "desc": "Gema roja que aumenta el ataque."},
    "amuleto_bosque": {"name": "Amuleto del bosque", "slot": "amuleto", "atk": 0, "def": 0, "hp": 25,
        "desc": "Gema verde que aumenta los PV máximos."},
    "talisman_hierro": {"name": "Talismán de hierro", "slot": "amuleto", "atk": 0, "def": 5, "hp": 0,
        "desc": "Placa de metal que refuerza la defensa."},
    # anillos
    "anillo_fuerza": {"name": "Anillo de fuerza", "slot": "anillo", "atk": 3, "def": 0, "hp": 0,
        "desc": "Anillo dorado con gema carmesí."},
    "anillo_vida": {"name": "Anillo de vida", "slot": "anillo", "atk": 0, "def": 0, "hp": 15,
        "desc": "Anillo verde que infunde vitalidad."},
    "anillo_acero": {"name": "Anillo de acero", "slot": "anillo", "atk": 0, "def": 3, "hp": 0,
        "desc": "Aro de acero templado."},
    # botas
    "botas_viaje": {"name": "Botas de viaje", "slot": "botas", "atk": 0, "def": 0, "hp": 0,
        "desc": "Botas ligeras para caminar."},
    "botas_cuero": {"name": "Botas de cuero", "slot": "botas", "atk": 0, "def": 2, "hp": 0,
        "desc": "Botas reforzadas para el combate."},
    "grebas_placas": {"name": "Grebas de placas", "slot": "botas", "atk": 0, "def": 4, "hp": 0,
        "desc": "Grebas de acero con ribete dorado."},
    # materiales (se apilan hasta 99; no se equipan)
    "piel_lobo": {"name": "Piel de lobo", "slot": "material", "atk": 0, "def": 0, "hp": 0, "stack": 99,
        "desc": "Pelaje espeso apreciado por los curtidores."},
    "colmillo": {"name": "Colmillo", "slot": "material", "atk": 0, "def": 0, "hp": 0, "stack": 99,
        "desc": "Colmillo afilado de una bestia."},
    "hierba_silvestre": {"name": "Hierba silvestre", "slot": "material", "atk": 0, "def": 0, "hp": 0, "stack": 99,
        "desc": "Hierba común usada en remedios y tinturas."},
    "hueso": {"name": "Hueso", "slot": "material", "atk": 0, "def": 0, "hp": 0, "stack": 99,
        "desc": "Hueso resistente; útil para artesanos."},
    # tesoro de jefes
    "reliquia_alba": {"name": "Reliquia del alba", "slot": "tesoro", "atk": 0, "def": 0, "hp": 0, "stack": 10,
        "desc": "Tesoro sagrado que solo sueltan los jefes."},
}

# inventario: [{id: String, qty: int}], maximo INVENTORY_CAPACITY espacios
var inventory: Array = []
var equipped := {
    "cabeza": "", "amuleto": "", "armadura": "ropa_viaje",
    "mano_derecha": "espada_hierro", "mano_izquierda": "",
    "anillo_1": "", "anillo_2": "", "botas": "botas_viaje",
}
var hp := BASE_HP
var hp_max := BASE_HP
var atk := BASE_ATK
var def := BASE_DEF
var atk_cd := 0.0
var atk_cd_max := BASE_CD
var reach := BASE_REACH
var hurt_cd := 0.0
var regen_wait := 0.0
var message := ""
var message_time := 0.0
var message_color := Color("f2e6c8")
var hits_taken := 0
var kills := 0

# progresión (Fase 4): experiencia y nivel
var level := 1
var xp := 0

# monedero Aureus (separado del inventario)
var aureus := 0
var aureus_earned := 0
var aureus_spent := 0

# muerte del jugador
var state: int = State.ALIVE
var state_t := 0.0
var protect_t := 0.0


func _init() -> void:
    reset_inventory()
    aureus = maxi(0, int(GameData.economy().get("starting_aureus", 0)))


func reset_inventory() -> void:
    inventory.clear()
    for entry in START_ITEMS:
        inventory.append({"id": String(entry[0]), "qty": int(entry[1])})
    inventory_changed.emit()


# ---------- consultas de objetos ----------

func item_name(id: String) -> String:
    if id == "" or not ITEMS.has(id):
        return "Ninguno"
    return String(ITEMS[id]["name"])


func item_slot(id: String) -> String:
    # tipo de objeto: arma, escudo, cabeza, amuleto, armadura, anillo, botas, material, tesoro
    if id == "" or not ITEMS.has(id):
        return ""
    return String(ITEMS[id]["slot"])


func item_desc(id: String) -> String:
    if id == "" or not ITEMS.has(id):
        return ""
    return String(ITEMS[id].get("desc", ""))


func item_bonus(id: String) -> String:
    if id == "" or not ITEMS.has(id):
        return ""
    var it: Dictionary = ITEMS[id]
    var parts: Array = []
    if int(it.get("atk", 0)) != 0:
        parts.append("+%d ataque" % int(it["atk"]))
    if int(it.get("def", 0)) != 0:
        parts.append("+%d defensa" % int(it["def"]))
    if int(it.get("hp", 0)) != 0:
        parts.append("+%d PV" % int(it["hp"]))
    if it.has("cd"):
        parts.append("%.2f s" % float(it["cd"]))
    if it.has("reach"):
        parts.append("alcance %.1f m" % float(it["reach"]))
    return "  ·  ".join(parts)


func stack_max(id: String) -> int:
    if not ITEMS.has(id):
        return 0
    return maxi(1, int(ITEMS[id].get("stack", 1)))


func stack_count(id: String) -> int:
    var n := 0
    for e in inventory:
        if e["id"] == id:
            n += int(e["qty"])
    return n


func has_item(id: String) -> bool:
    return stack_count(id) > 0


func free_slots() -> int:
    return maxi(0, INVENTORY_CAPACITY - inventory.size())


# Cuantos unidades de `id` caben ahora mismo en el inventario.
func can_receive_amount(id: String, qty: int = 1) -> int:
    if not ITEMS.has(id) or qty <= 0:
        return 0
    var smax := stack_max(id)
    var room := 0
    if smax > 1:
        for e in inventory:
            if e["id"] == id:
                room += maxi(0, smax - int(e["qty"]))
                if room >= qty:
                    return qty
    room += free_slots() * smax
    return mini(qty, room)


# Transferencia centralizada y segura: devuelve la cantidad realmente transferida.
# Si el inventario esta lleno devuelve 0 (o menos de `qty`); nunca crea objetos invalidos.
func receive_item(id: String, qty: int = 1) -> int:
    if not ITEMS.has(id) or qty <= 0:
        return 0
    var smax := stack_max(id)
    var moved := 0
    if smax > 1:
        for e in inventory:
            if e["id"] == id and int(e["qty"]) < smax:
                var add := mini(smax - int(e["qty"]), qty - moved)
                e["qty"] = int(e["qty"]) + add
                moved += add
                if moved >= qty:
                    break
    while moved < qty and free_slots() > 0:
        var add2 := mini(smax, qty - moved)
        inventory.append({"id": id, "qty": add2})
        moved += add2
    if moved > 0:
        inventory_changed.emit()
    return moved


func add_item(id: String, qty: int = 1) -> bool:
    return receive_item(id, qty) == qty


# Quita objetos del inventario (para venta/comercio). No quita objetos equipados.
func remove_item(id: String, qty: int = 1) -> bool:
    if qty <= 0 or stack_count(id) < qty:
        return false
    if equipped_slot(id) != "" and stack_max(id) == 1:
        return false
    var left := qty
    var i := inventory.size() - 1
    while i >= 0 and left > 0:
        var e: Dictionary = inventory[i]
        if e["id"] == id:
            var take := mini(int(e["qty"]), left)
            e["qty"] = int(e["qty"]) - take
            left -= take
            if int(e["qty"]) <= 0:
                inventory.remove_at(i)
        i -= 1
    inventory_changed.emit()
    return true


# ---------- monedero Aureus ----------

func add_aureus(amount: int, reason: String = "") -> int:
    if amount <= 0:
        return 0
    aureus += amount
    aureus_earned += amount
    wallet_changed.emit(aureus, amount, reason)
    return amount


func spend_aureus(amount: int, reason: String = "") -> bool:
    if amount <= 0 or aureus < amount:
        return false
    aureus -= amount
    aureus_spent += amount
    wallet_changed.emit(aureus, -amount, reason)
    return true


func can_afford(amount: int) -> bool:
    return amount >= 0 and aureus >= amount


# Fija el monedero con el saldo validado por el servidor (clientes en red).
func set_wallet(balance: int, earned: int, spent: int) -> void:
    var d := balance - aureus
    aureus = maxi(0, balance)
    aureus_earned = maxi(0, earned)
    aureus_spent = maxi(0, spent)
    if d != 0:
        wallet_changed.emit(aureus, d, "sync")


func price_of(id: String) -> int:
    return GameData.price(id)


func sell_price(id: String) -> int:
    return int(floor(float(price_of(id)) * float(GameData.economy().get("sell_ratio", 0.4))))


# Compra preparada para tiendas NPC (precio configurable en data.json; validar en servidor).
func buy_item(id: String, qty: int = 1) -> bool:
    if qty <= 0 or not ITEMS.has(id):
        return false
    var cost := price_of(id) * qty
    if cost <= 0 or can_receive_amount(id, qty) < qty or not can_afford(cost):
        return false
    if not spend_aureus(cost, "compra:" + id):
        return false
    if receive_item(id, qty) < qty:
        aureus += cost
        aureus_spent = maxi(0, aureus_spent - cost)
        wallet_changed.emit(aureus, cost, "reembolso")
        return false
    return true


# Venta preparada para tiendas NPC.
func sell_item(id: String, qty: int = 1) -> bool:
    if qty <= 0 or not ITEMS.has(id):
        return false
    var gain := sell_price(id) * qty
    if gain <= 0 or not remove_item(id, qty):
        return false
    add_aureus(gain, "venta:" + id)
    return true


# ---------- inventario y equipo ----------

func equipped_slot(id: String) -> String:
    for s in SLOTS:
        if equipped.get(s, "") == id:
            return s
    return ""


func default_slot(id: String) -> String:
    var kind: String = item_slot(id)
    if kind == "anillo":
        if equipped.get("anillo_1", "") == "":
            return "anillo_1"
        if equipped.get("anillo_2", "") == "":
            return "anillo_2"
        return "anillo_1"
    for s in SLOTS:
        if SLOT_ACCEPTS[s] == kind:
            return s
    return ""


func slot_options(slot: String) -> Array:
    var out: Array = [""]
    var kind: String = SLOT_ACCEPTS.get(slot, "")
    for e in inventory:
        var id: String = e["id"]
        if ITEMS[id]["slot"] == kind and not out.has(id):
            out.append(id)
    return out


func can_equip(id: String, slot: String) -> bool:
    if id == "" or not ITEMS.has(id):
        return false
    if not SLOT_ACCEPTS.has(slot):
        return false
    return ITEMS[id]["slot"] == SLOT_ACCEPTS[slot] and has_item(id)


func equip(id: String, slot: String) -> bool:
    if not can_equip(id, slot):
        return false
    for s in SLOTS:
        if s != slot and equipped.get(s, "") == id:
            equipped[s] = ""
    equipped[slot] = id
    recalc()
    return true


func unequip(slot: String) -> String:
    var old: String = equipped.get(slot, "")
    if old == "":
        return ""
    equipped[slot] = ""
    recalc()
    return old


# Objetos de la mochila (sin los equipados), como ids.
func bag_items() -> Array:
    var out: Array = []
    for e in bag_entries():
        out.append(e["id"])
    return out


# Objetos de la mochila con su cantidad: [{id: String, qty: int}].
func bag_entries() -> Array:
    var out: Array = []
    for e in inventory:
        if not equipped.values().has(e["id"]):
            out.append({"id": e["id"], "qty": int(e["qty"])})
    return out


func cycle_slot(slot: String) -> String:
    var opts := slot_options(slot)
    if opts.is_empty():
        return ""
    var i := opts.find(equipped.get(slot, ""))
    equipped[slot] = opts[(i + 1) % opts.size()]
    recalc()
    return equipped[slot]


# ---------- progresión: experiencia y niveles (Fase 4) ----------

func max_level() -> int:
    return GameData.max_level()


func xp_to_next() -> int:
    return GameData.xp_to_next(level)


func level_bonus_hp() -> int:
    return int(round(GameData.progression_value("hp_per_level", 10.0))) * (level - 1)


func level_bonus_atk() -> int:
    return int(round(GameData.progression_value("atk_per_level", 1.0))) * (level - 1)


func level_bonus_def() -> int:
    return int(round(GameData.progression_value("def_per_level", 1.0))) * (level - 1)


# Texto de lo que se gana al subir `levels` niveles: "+10 PV, +1 ataque, +1 defensa".
func level_gain_text(levels: int) -> String:
    var n := maxi(1, levels)
    return "+%d PV, +%d ataque, +%d defensa" % [
        int(round(GameData.progression_value("hp_per_level", 10.0))) * n,
        int(round(GameData.progression_value("atk_per_level", 1.0))) * n,
        int(round(GameData.progression_value("def_per_level", 1.0))) * n,
    ]


# Suma experiencia y sube de nivel mientras alcance. Devuelve
# {"gained", "levels", "old_level", "new_level", "xp"}. En el nivel máximo la XP queda en 0.
func add_xp(amount: int) -> Dictionary:
    var out := {"gained": 0, "levels": 0, "old_level": level, "new_level": level, "xp": xp}
    if amount <= 0 or level >= max_level():
        return out
    xp += amount
    out["gained"] = amount
    while level < max_level() and xp >= xp_to_next():
        xp -= xp_to_next()
        level += 1
        out["levels"] = int(out["levels"]) + 1
    if level >= max_level():
        xp = 0
    out["xp"] = xp
    out["new_level"] = level
    if int(out["levels"]) > 0:
        recalc()
        leveled_up.emit(int(out["old_level"]), level)
    return out


# Aplica el nivel y la XP validados por el anfitrión (clientes en red).
func set_progress(p_level: int, p_xp: int) -> void:
    level = clampi(p_level, 1, max_level())
    var nx := xp_to_next()
    xp = 0 if nx <= 0 else clampi(p_xp, 0, nx - 1)
    recalc()


func progress_text() -> String:
    var nx := xp_to_next()
    if nx <= 0:
        return "Nivel %d (máximo)" % level
    return "Nivel %d · XP %d/%d" % [level, xp, nx]


func recalc() -> void:
    var new_max := BASE_HP + float(level_bonus_hp())
    var new_atk := BASE_ATK + float(level_bonus_atk())
    var new_def := BASE_DEF + float(level_bonus_def())
    var new_cd := BASE_CD
    var new_reach := BASE_REACH
    for slot in SLOTS:
        var id: String = equipped.get(slot, "")
        if id != "" and ITEMS.has(id):
            new_max += int(ITEMS[id].get("hp", 0))
            new_atk += int(ITEMS[id].get("atk", 0))
            new_def += int(ITEMS[id].get("def", 0))
            if slot == "mano_derecha":
                if ITEMS[id].has("cd"):
                    new_cd = float(ITEMS[id]["cd"])
                if ITEMS[id].has("reach"):
                    new_reach = float(ITEMS[id]["reach"])
    var ratio := hp / maxf(hp_max, 1.0)
    hp_max = new_max
    atk = new_atk
    def = new_def
    atk_cd_max = new_cd
    reach = new_reach
    if state == State.ALIVE:
        hp = clampf(ratio * hp_max, 1.0, hp_max)
    else:
        hp = minf(hp, hp_max)


# ---------- vida y muerte ----------

func take_damage(amount: float) -> bool:
    if state != State.ALIVE or protect_t > 0.0 or hurt_cd > 0.0:
        return false
    var dmg := maxf(1.0, amount - def)
    hp = maxf(0.0, hp - dmg)
    hits_taken += 1
    hurt_cd = HURT_COOLDOWN
    regen_wait = REGEN_DELAY
    message = "Recibes %d de daño" % int(round(dmg))
    message_color = Color("ff9a7a")
    message_time = 2.0
    return hp <= 0.0


func revive() -> void:
    hp = hp_max
    hurt_cd = 1.0
    regen_wait = 0.0
    state = State.ALIVE
    state_t = 0.0


func is_alive() -> bool:
    return state == State.ALIVE


func is_protected() -> bool:
    return protect_t > 0.0


func state_code() -> String:
    return STATE_NAMES[clampi(state, 0, STATE_NAMES.size() - 1)]


func state_from_code(code: String) -> int:
    var i := STATE_NAMES.find(code)
    return i if i >= 0 else State.ALIVE


func set_state(new_state: int, duration: float = 0.0) -> void:
    var old := state
    state = new_state
    state_t = duration
    if old != new_state:
        state_changed.emit(old, new_state)


# Inicia la secuencia de muerte. Devuelve false si ya esta en curso (evita secuencias dobles).
func begin_death(dying_time: float) -> bool:
    if state != State.ALIVE:
        return false
    hp = 0.0
    atk_cd = 0.0
    hurt_cd = 0.0
    regen_wait = 0.0
    protect_t = 0.0
    set_state(State.DYING, dying_time)
    return true


func start_protection(seconds: float) -> void:
    protect_t = maxf(protect_t, seconds)


func tick(delta: float) -> void:
    atk_cd = maxf(0.0, atk_cd - delta)
    hurt_cd = maxf(0.0, hurt_cd - delta)
    message_time = maxf(0.0, message_time - delta)
    protect_t = maxf(0.0, protect_t - delta)
    if state == State.ALIVE:
        if regen_wait > 0.0:
            regen_wait = maxf(0.0, regen_wait - delta)
        elif hp > 0.0 and hp < hp_max:
            hp = minf(hp_max, hp + REGEN_RATE * delta)


func stats_text() -> String:
    return "PV %d/%d   ·   Ataque %d   ·   Defensa %d" % [int(ceil(hp)), int(hp_max), int(atk), int(def)]


func equip_text() -> String:
    var parts: Array = []
    for s in SLOTS:
        var id: String = equipped.get(s, "")
        if id != "":
            parts.append("%s: %s" % [SLOT_NAMES[s], item_name(id)])
    return "   ·   ".join(parts)
