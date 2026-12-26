extends RefCounted
# Punto 7 (26/12/2026): contenido local de las casas de servicio visitables de Valdoria.
# - Tiendas propias para tres casas de servicio (ids de tienda "vis_<casa>"): catálogo de
#   objetos de Combat.ITEMS; los precios y la venta salen de data.json (economy.prices).
# - Cuatro misiones de servicio (una por casa) con derrotas de criaturas, recompensa en
#   Aureus y textos propios; se integran en Quests, el guardado y el diario sin tocar
#   data.json ni neighbors.json.
# Las vende el NPC local "vis_<casa>" que ya crea preview.gd dentro de cada casa.

const SHOP_PREFIX := "vis_"

const SHOPS := {
    "tienda_general": {
        "name": "Tienda general de Lía",
        "items": ["hierba_silvestre", "hueso", "piel_lobo", "colmillo", "botas_cuero"],
    },
    "herreria": {
        "name": "Herrería de Dorn",
        "items": ["daga", "espada_hierro", "espada_acero", "lanza", "escudo_madera", "armadura_cuero"],
    },
    "botica": {
        "name": "Botica de Mirna",
        "items": ["hierba_silvestre", "colmillo", "hueso"],
    },
}

const QUESTS := {
    "servicio_tienda": {
        "npc": "vis_tienda_general",
        "npc_name": "Lía",
        "npc_title": "Tendera",
        "house": "tienda_general",
        "title": "Provisión para la tienda",
        "kind": "lobo",
        "need": 2,
        "reward_aureus": 35,
        "offer": "Lía suspira: «Los lobos del camino espantan a mis proveedores. Si ahuyentas a dos, te pagaré 35 Aureus.»",
        "active": "Lía espera que ahuyentes a los lobos del camino.",
        "ready": "Lía sonríe: «¡Qué alivio! Toma tus 35 Aureus, te los has ganado.»",
        "claimed": "Lía: «La tienda vuelve a estar tranquila gracias a ti.»",
    },
    "servicio_herreria": {
        "npc": "vis_herreria",
        "npc_name": "Dorn",
        "npc_title": "Herrero",
        "house": "herreria",
        "title": "Acero para la fragua",
        "kind": "goblin",
        "need": 2,
        "reward_aureus": 45,
        "offer": "Dorn golpea el yunque: «Los goblins roban el carbón de mi fragua. Acaba con dos y te daré 45 Aureus.»",
        "active": "Dorn necesita que derrotes a dos goblins ladrones de carbón.",
        "ready": "Dorn asiente: «Buen trabajo. La fragua volverá a arder; toma tus 45 Aureus.»",
        "claimed": "Dorn: «El acero de Valdoria te lo debe a ti.»",
    },
    "servicio_botica": {
        "npc": "vis_botica",
        "npc_name": "Mirna",
        "npc_title": "Boticaria",
        "house": "botica",
        "title": "Remedio contra la plaga",
        "kind": "orco",
        "need": 1,
        "reward_aureus": 60,
        "offer": "Mirna baja la voz: «Un orco pisotea las hierbas del claro. Si lo detienes, tendré remedios para todos y te daré 60 Aureus.»",
        "active": "Mirna necesita que detengas al orco que pisotea las hierbas.",
        "ready": "Mirna prepara un ungüento: «Respiraré tranquila. Toma tus 60 Aureus.»",
        "claimed": "Mirna: «Las hierbas vuelven a crecer; gracias a ti habrá remedios.»",
    },
    "servicio_gremio": {
        "npc": "vis_gremio",
        "npc_name": "Herta",
        "npc_title": "Maestra del Gremio",
        "house": "gremio",
        "title": "Prueba del Gremio",
        "kind": "trol",
        "need": 1,
        "reward_aureus": 80,
        "offer": "Herta te mira fijamente: «Si buscas trabajo en el Gremio, empieza por el trol de los caminos. Derrótalo y te pagaré 80 Aureus.»",
        "active": "Herta espera que derrotes al trol de los caminos.",
        "ready": "Herta sella tu nombre en el libro: «Prueba superada. Toma tus 80 Aureus.»",
        "claimed": "Herta: «El Gremio te tendrá en cuenta para nuevos encargos.»",
    },
}


static func shop_id_for_house(house_id: String) -> String:
    if not SHOPS.has(house_id):
        return ""
    return SHOP_PREFIX + house_id


static func has_shop(house_id: String) -> bool:
    return SHOPS.has(house_id)


static func shop_def(shop_id: String) -> Dictionary:
    var sid := str(shop_id)
    if not sid.begins_with(SHOP_PREFIX):
        return {}
    var d = SHOPS.get(sid.substr(SHOP_PREFIX.length()), {})
    return d if d is Dictionary else {}


static func npc_shop_id(npc_id: String) -> String:
    var nid := str(npc_id)
    if not nid.begins_with("vis_"):
        return ""
    return shop_id_for_house(nid.substr(4))


static func quests() -> Dictionary:
    return QUESTS


static func quest(id: String) -> Dictionary:
    var d = QUESTS.get(str(id), {})
    return d if d is Dictionary else {}


static func quest_id_for_npc(npc_id: String) -> String:
    for id in QUESTS.keys():
        if str(QUESTS[id].get("npc", "")) == npc_id:
            return str(id)
    return ""


static func quest_id_for_house(house_id: String) -> String:
    return quest_id_for_npc("vis_" + house_id)
