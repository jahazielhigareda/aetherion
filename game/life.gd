extends Node3D
## Vida del mundo: decoracion (flores, hierba, arbustos, setas, props),
## criaturas (gestion de monstruos: estados, muerte, cadaver, respawn y botin temporal)
## y sistema de tiempo/clima (dia, noche, sol, nubes, lluvia).

const GameData = preload("res://game_data.gd")
const Combat = preload("res://combat.gd")
signal loot_created(bag)
signal loot_changed
signal loot_removed(bag_id, reason)
signal loot_expired(bag)
signal creature_attacked_peer(pid, raw_atk, creature_name)
signal creature_dust(pos, height)
signal lightning_struck

const TIME_SPEEDS := [1.0, 8.0, 40.0]
const TIME_LABELS := ["normal", "rapido", "muy rapido"]
const DAY_SECONDS := 3600.0         # segundos reales de un dia a velocidad normal (1 hora)
const WEATHER_CYCLE := ["auto", "soleado", "nublado", "neblina", "lluvia", "tormenta", "nieve"]
const WEATHER_NAMES := {"soleado": "Soleado", "nublado": "Nublado", "neblina": "Neblina", "lluvia": "Lluvia", "tormenta": "Tormenta", "nieve": "Nieve"}
const WEATHER_WEIGHTS := [["soleado", 0.28], ["nublado", 0.22], ["neblina", 0.12], ["lluvia", 0.16], ["tormenta", 0.06], ["nieve", 0.16]]
const WEATHER_MIN_SECONDS := 480.0  # duracion minima de un clima en modo auto (8 min)
const WEATHER_MAX_SECONDS := 1200.0 # duracion maxima (20 min)
const FLOWER_COLORS := [Color("e8607a"), Color("f2c14e"), Color("f5f1e6"), Color("a678de"), Color("e85a3c"), Color("7ec8f0")]
const GRASS_COLORS := [Color("5f8f45"), Color("6fa04c"), Color("7aad55"), Color("568440"), Color("86b35c")]
const BUSH_COLORS := [Color("35603a"), Color("3f6f42"), Color("2f5634"), Color("4a7a48")]

var world: Dictionary
var rig
var sfx = null   # reproductor de efectos (game/sfx.gd); preview.gd lo asigna
var sfx_cues = null   # catalogo de efectos (game/sfx_cues.gd); preview.gd lo asigna
var hero_frames: SpriteFrames
var orc_frames: SpriteFrames
var troll_frames: SpriteFrames
var focus_point := Vector3.ZERO

# tiempo
var hour := 8.0
var day := 1
var speed_index := 0
var _fired_time_env := false
var remote := false   # true en clientes: el tiempo y el clima los manda el anfitrion

# clima
var weather_mode := "auto"
var weather_now := "soleado"
var weather_timer := 600.0
var rain_amount := 0.0
var cloud_amount := 0.0
var snow_amount := 0.0
var fog_amount := 0.0
var storm_amount := 0.0
var _weather_env_done := false
var _lightning_timer := 4.0
var _flash := 0.0

# particulas
var rain: GPUParticles3D
var snow: GPUParticles3D
var fireflies: GPUParticles3D

# criaturas y botin (variables ampliadas, ver bloque de criaturas)
var creatures: Array = []
var player_active := false
var attacks: Array = []
var floaters: Array = []
var rng := RandomNumberGenerator.new()

func setup(p_world: Dictionary, p_rig) -> void:
    world = p_world
    rig = p_rig
    rng.seed = 20261221
    build_decor()
    build_creatures()
    build_weather_fx()
    var env_time := OS.get_environment("SHOT_TIME")
    if env_time != "":
        hour = fposmod(float(env_time), 24.0)
    var env_weather := OS.get_environment("SHOT_WEATHER")
    if env_weather != "" and WEATHER_NAMES.has(env_weather):
        weather_mode = env_weather
        weather_now = env_weather
    if weather_mode == "auto":
        weather_timer = rng.randf_range(WEATHER_MIN_SECONDS, WEATHER_MAX_SECONDS)
    # coloca el clima en su estado inicial sin transicion
    weather_now = weather_mode if WEATHER_NAMES.has(weather_mode) else weather_now
    var t0 := weather_targets(weather_now)
    cloud_amount = t0["cloud"]
    rain_amount = t0["rain"]
    snow_amount = t0["snow"]
    fog_amount = t0["fog"]
    storm_amount = t0["storm"]
    apply_lighting(0.0)
    apply_particles()

# ---------- utilidades de terreno ----------

func floor_at(x: float, z: float) -> float:
    for f in world.floors:
        if f.get("type", "land") == "stairs":
            continue
        if x >= f.x and x <= f.X and z >= f.z and z <= f.Z:
            return float(f.y)
    return NAN

func blocked(x: float, z: float, pad: float) -> bool:
    for b in world.solids:
        if bool(b.get("disabled", false)):
            continue
        if x >= b.x - pad and x <= b.X + pad and z >= b.z - pad and z <= b.Z + pad:
            return true
    return false

func mat(color: Color, rough := 0.9, vcol := false) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = rough
    if vcol:
        m.vertex_color_use_as_albedo = true
        m.vertex_color_is_srgb = true
    return m

func add_multimesh(mesh: Mesh, material: Material, items: Array, cast := true) -> MultiMeshInstance3D:
    var mm := MultiMesh.new()
    mm.transform_format = MultiMesh.TRANSFORM_3D
    mm.use_colors = true
    mm.mesh = mesh
    mm.instance_count = items.size()
    for i in items.size():
        mm.set_instance_transform(i, items[i]["t"])
        mm.set_instance_color(i, items[i]["c"])
    var node := MultiMeshInstance3D.new()
    node.multimesh = mm
    node.material_override = material
    node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(node)
    return node

func add_box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, rot_y := 0.0, rough := 0.9) -> MeshInstance3D:
    var mesh := BoxMesh.new()
    mesh.size = size
    var m := MeshInstance3D.new()
    m.mesh = mesh
    m.material_override = mat(color, rough)
    m.position = pos
    m.rotation.y = rot_y
    parent.add_child(m)
    return m

func add_cyl(parent: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, color: Color, rot := Vector3.ZERO, rough := 0.9) -> MeshInstance3D:
    var mesh := CylinderMesh.new()
    mesh.top_radius = r_top
    mesh.bottom_radius = r_bot
    mesh.height = h
    mesh.radial_segments = 10
    mesh.rings = 2
    var m := MeshInstance3D.new()
    m.mesh = mesh
    m.material_override = mat(color, rough)
    m.position = pos
    m.rotation = rot
    parent.add_child(m)
    return m

func add_sphere(parent: Node3D, radius: float, height: float, pos: Vector3, color: Color, rough := 0.9) -> MeshInstance3D:
    var mesh := SphereMesh.new()
    mesh.radius = radius
    mesh.height = height
    mesh.radial_segments = 10
    mesh.rings = 5
    var m := MeshInstance3D.new()
    m.mesh = mesh
    m.material_override = mat(color, rough)
    m.position = pos
    parent.add_child(m)
    return m

# ---------- decoracion ----------

func build_decor() -> void:
    var decor := Node3D.new()
    decor.name = "Decoracion"
    add_child(decor)
    scatter_grass(decor)
    scatter_flowers(decor)
    scatter_bushes(decor)
    scatter_mushrooms(decor)
    build_props(decor)
    build_crops(decor)

func scatter_grass(decor: Node3D) -> void:
    var blade := CylinderMesh.new()
    blade.top_radius = 0.0
    blade.bottom_radius = 0.045
    blade.height = 0.34
    blade.radial_segments = 3
    blade.rings = 1
    var items := []
    var floors := [world.floors[0], world.floors[2], world.floors[4]]
    for i in 1500:
        var f: Dictionary = floors[rng.randi() % floors.size()]
        var x := rng.randf_range(f.x + 0.4, f.X - 0.4)
        var z := rng.randf_range(f.z + 0.4, f.Z - 0.4)
        if blocked(x, z, 0.15):
            continue
        var y := floor_at(x, z)
        if is_nan(y):
            continue
        var s := rng.randf_range(0.6, 1.45)
        var tilt_x := rng.randf_range(-0.18, 0.18)
        var tilt_z := rng.randf_range(-0.18, 0.18)
        var b := Basis(Vector3.UP, rng.randf() * TAU)
        b = b.rotated(Vector3.RIGHT, tilt_x).rotated(Vector3.FORWARD, tilt_z).scaled(Vector3(s, s, s))
        items.append({"t": Transform3D(b, Vector3(x, y + 0.15 * s, z)), "c": GRASS_COLORS[rng.randi() % GRASS_COLORS.size()]})
    add_multimesh(blade, mat(Color.WHITE, 1.0, true), items, false)

func scatter_flowers(decor: Node3D) -> void:
    var stem_mesh := CylinderMesh.new()
    stem_mesh.top_radius = 0.012
    stem_mesh.bottom_radius = 0.016
    stem_mesh.height = 0.24
    stem_mesh.radial_segments = 4
    stem_mesh.rings = 1
    var head_mesh := SphereMesh.new()
    head_mesh.radius = 0.07
    head_mesh.height = 0.09
    head_mesh.radial_segments = 6
    head_mesh.rings = 3
    var stems := []
    var heads := []
    var floors := [world.floors[0], world.floors[2], world.floors[4]]
    var clusters := 0
    var tries := 0
    while clusters < 150 and tries < 4000:
        tries += 1
        var f: Dictionary = floors[rng.randi() % floors.size()]
        var cx := rng.randf_range(f.x + 0.6, f.X - 0.6)
        var cz := rng.randf_range(f.z + 0.6, f.Z - 0.6)
        if blocked(cx, cz, 0.35):
            continue
        var y := floor_at(cx, cz)
        if is_nan(y):
            continue
        clusters += 1
        var color: Color = FLOWER_COLORS[rng.randi() % FLOWER_COLORS.size()]
        var count := rng.randi_range(3, 7)
        for k in count:
            var x := cx + rng.randf_range(-0.55, 0.55)
            var z := cz + rng.randf_range(-0.55, 0.55)
            if blocked(x, z, 0.12):
                continue
            var fy := floor_at(x, z)
            if is_nan(fy):
                continue
            var s := rng.randf_range(0.7, 1.25)
            var c := color.lerp(Color.WHITE, rng.randf_range(0.0, 0.18))
            stems.append({"t": Transform3D(Basis().scaled(Vector3(s, s, s)), Vector3(x, fy + 0.12 * s, z)), "c": Color("4e7d3a")})
            var hb := Basis().scaled(Vector3(s, s, s))
            heads.append({"t": Transform3D(hb, Vector3(x, fy + (0.24 + 0.02) * s, z)), "c": c})
    add_multimesh(stem_mesh, mat(Color.WHITE, 0.95, true), stems, false)
    add_multimesh(head_mesh, mat(Color.WHITE, 0.7, true), heads, false)

func scatter_bushes(decor: Node3D) -> void:
    var mesh := SphereMesh.new()
    mesh.radius = 0.55
    mesh.height = 0.82
    mesh.radial_segments = 8
    mesh.rings = 4
    var items := []
    for i in 130:
        var f: Dictionary = world.floors[4] if rng.randf() < 0.75 else world.floors[0]
        var x := rng.randf_range(f.x + 1.0, f.X - 1.0)
        var z := rng.randf_range(f.z + 1.0, f.Z - 1.0)
        if blocked(x, z, 0.9):
            continue
        var y := floor_at(x, z)
        if is_nan(y):
            continue
        var s := rng.randf_range(0.55, 1.2)
        var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s * rng.randf_range(0.85, 1.25), s, s * rng.randf_range(0.85, 1.25)))
        items.append({"t": Transform3D(b, Vector3(x, y + 0.3 * s, z)), "c": BUSH_COLORS[rng.randi() % BUSH_COLORS.size()]})
    add_multimesh(mesh, mat(Color.WHITE, 1.0, true), items, true)

func scatter_mushrooms(decor: Node3D) -> void:
    var stem_mesh := CylinderMesh.new()
    stem_mesh.top_radius = 0.035
    stem_mesh.bottom_radius = 0.045
    stem_mesh.height = 0.16
    stem_mesh.radial_segments = 6
    stem_mesh.rings = 1
    var cap_mesh := SphereMesh.new()
    cap_mesh.radius = 0.095
    cap_mesh.height = 0.11
    cap_mesh.radial_segments = 8
    cap_mesh.rings = 3
    var stems := []
    var caps := []
    var f: Dictionary = world.floors[4]
    for i in 60:
        var x := rng.randf_range(f.x + 1.0, f.X - 1.0)
        var z := rng.randf_range(f.z + 1.0, f.Z - 1.0)
        if blocked(x, z, 0.2):
            continue
        var y := floor_at(x, z)
        if is_nan(y):
            continue
        var s := rng.randf_range(0.7, 1.5)
        var cap_col := Color("c8402e") if rng.randf() < 0.65 else Color("d9b072")
        stems.append({"t": Transform3D(Basis().scaled(Vector3(s, s, s)), Vector3(x, y + 0.08 * s, z)), "c": Color("e8dfcb")})
        caps.append({"t": Transform3D(Basis().scaled(Vector3(s, s * 0.85, s)), Vector3(x, y + 0.17 * s, z)), "c": cap_col})
    add_multimesh(stem_mesh, mat(Color.WHITE, 0.9, true), stems, false)
    add_multimesh(cap_mesh, mat(Color.WHITE, 0.6, true), caps, false)

# ---------- props individuales ----------

func add_barrel(parent: Node3D, x: float, z: float, rot_y := 0.0) -> void:
    var y := floor_at(x, z)
    if is_nan(y):
        return
    var n := Node3D.new()
    n.position = Vector3(x, y, z)
    n.rotation.y = rot_y
    parent.add_child(n)
    add_cyl(n, 0.26, 0.29, 0.72, Vector3(0, 0.36, 0), Color("8a5a32"), Vector3.ZERO, 0.85)
    add_cyl(n, 0.31, 0.32, 0.07, Vector3(0, 0.14, 0), Color("4a3a2e"), Vector3.ZERO, 0.6)
    add_cyl(n, 0.30, 0.31, 0.07, Vector3(0, 0.58, 0), Color("4a3a2e"), Vector3.ZERO, 0.6)
    add_cyl(n, 0.24, 0.24, 0.03, Vector3(0, 0.725, 0), Color("6e4526"), Vector3.ZERO, 0.85)

func add_crate(parent: Node3D, x: float, z: float, rot_y := 0.0, size := 0.56, lift := 0.0) -> void:
    var y := floor_at(x, z)
    if is_nan(y):
        return
    var n := Node3D.new()
    n.position = Vector3(x, y, z)
    n.rotation.y = rot_y
    parent.add_child(n)
    var h := size
    add_box(n, Vector3(h, h, h), Vector3(0, h * 0.5 + lift, 0), Color("a9793f"), 0.0, 0.9)
    add_box(n, Vector3(h + 0.02, 0.06, h + 0.02), Vector3(0, h * 0.22 + lift, 0), Color("6b4a26"))
    add_box(n, Vector3(h + 0.02, 0.06, h + 0.02), Vector3(0, h * 0.78 + lift, 0), Color("6b4a26"))
    add_box(n, Vector3(0.07, h + 0.02, h + 0.02), Vector3(0, h * 0.5 + lift, 0), Color("6b4a26"))
    add_box(n, Vector3(h + 0.02, 0.07, h + 0.02), Vector3(0, h * 0.5 + lift, 0), Color("8c6232"))

func add_bench(parent: Node3D, x: float, z: float, rot_y := 0.0) -> void:
    var y := floor_at(x, z)
    if is_nan(y):
        return
    var n := Node3D.new()
    n.position = Vector3(x, y, z)
    n.rotation.y = rot_y
    parent.add_child(n)
    add_box(n, Vector3(1.5, 0.09, 0.46), Vector3(0, 0.44, 0), Color("9a6b3a"))
    add_box(n, Vector3(1.5, 0.3, 0.08), Vector3(0, 0.72, -0.22), Color("9a6b3a"))
    add_box(n, Vector3(0.09, 0.44, 0.4), Vector3(-0.62, 0.22, 0), Color("5a3c22"))
    add_box(n, Vector3(0.09, 0.44, 0.4), Vector3(0.62, 0.22, 0), Color("5a3c22"))

func add_hay(parent: Node3D, x: float, z: float, rot_y := 0.0, lying := true) -> void:
    var y := floor_at(x, z)
    if is_nan(y):
        return
    var n := Node3D.new()
    n.position = Vector3(x, y, z)
    n.rotation.y = rot_y
    parent.add_child(n)
    if lying:
        add_cyl(n, 0.42, 0.42, 1.0, Vector3(0, 0.42, 0), Color("d8b45a"), Vector3(0, 0, PI * 0.5), 0.95)
        for dx in [-0.3, 0.3]:
            add_cyl(n, 0.44, 0.44, 0.06, Vector3(dx, 0.42, 0), Color("a9843a"), Vector3(0, 0, PI * 0.5), 0.95)
    else:
        add_box(n, Vector3(0.9, 0.65, 0.7), Vector3(0, 0.325, 0), Color("d8b45a"), 0.0, 0.95)
        add_box(n, Vector3(0.92, 0.07, 0.72), Vector3(0, 0.33, 0), Color("a9843a"))

func add_fence(parent: Node3D, x: float, z: float) -> void:
    var y := floor_at(x, z)
    if is_nan(y):
        return
    add_box(parent, Vector3(0.12, 0.86, 0.12), Vector3(x, y + 0.43, z), Color("7a5632"))
    add_box(parent, Vector3(0.07, 0.09, 1.7), Vector3(x, y + 0.62, z + 0.85), Color("8f663a"))
    add_box(parent, Vector3(0.07, 0.09, 1.7), Vector3(x, y + 0.32, z + 0.85), Color("8f663a"))

func add_scarecrow(parent: Node3D, x: float, z: float, rot_y := 0.0) -> void:
    var y := floor_at(x, z)
    if is_nan(y):
        return
    var n := Node3D.new()
    n.position = Vector3(x, y, z)
    n.rotation.y = rot_y
    parent.add_child(n)
    add_box(n, Vector3(0.09, 1.9, 0.09), Vector3(0, 0.95, 0), Color("7a5632"))
    add_box(n, Vector3(1.5, 0.08, 0.08), Vector3(0, 1.35, 0), Color("7a5632"))
    add_box(n, Vector3(0.62, 0.52, 0.36), Vector3(0, 1.2, 0), Color("a34636"))
    add_sphere(n, 0.2, 0.32, Vector3(0, 1.68, 0), Color("d9c08a"))
    add_cyl(n, 0.0, 0.34, 0.3, Vector3(0, 1.94, 0), Color("8c6a3a"))
    add_cyl(n, 0.5, 0.5, 0.03, Vector3(0, 1.84, 0), Color("8c6a3a"))
    add_box(n, Vector3(0.08, 0.34, 0.4), Vector3(-0.78, 1.22, 0), Color("d8b45a"))
    add_box(n, Vector3(0.08, 0.34, 0.4), Vector3(0.78, 1.22, 0), Color("d8b45a"))

func add_lamp_post(parent: Node3D, x: float, z: float) -> void:
    var y := floor_at(x, z)
    if is_nan(y):
        return
    add_box(parent, Vector3(0.09, 2.4, 0.09), Vector3(x, y + 1.2, z), Color("3d3a44"))
    add_box(parent, Vector3(0.52, 0.07, 0.09), Vector3(x, y + 2.36, z), Color("3d3a44"))
    var glass := add_box(parent, Vector3(0.24, 0.3, 0.24), Vector3(x + 0.26, y + 2.08, z), Color("ffd98a"), 0.0, 0.4)
    var gm: StandardMaterial3D = glass.material_override
    gm.emission_enabled = true
    gm.emission = Color("ffb95e")
    gm.emission_energy_multiplier = 1.6

func build_props(decor: Node3D) -> void:
    for p in [[3.3, 11.6, 0.4], [4.4, 10.6, 1.2], [-4.4, 5.6, 0.2], [3.2, -8.3, 0.9], [-3.4, 12.2, 0.3], [-8.0, 11.6, 1.0], [7.2, 12.0, 0.5], [8.3, -9.0, 0.7]]:
        add_barrel(decor, p[0], p[1], p[2])
    add_crate(decor, 7.6, 2.8, 0.15)
    add_crate(decor, 7.8, 3.5, -0.2)
    add_crate(decor, 7.7, 3.15, 0.05, 0.5, 0.57)
    add_crate(decor, -7.5, 2.2, 0.25)
    add_crate(decor, -7.7, 3.0, -0.1)
    add_crate(decor, -7.6, 10.0, 0.3)
    add_crate(decor, -7.4, 10.7, 0.0, 0.46)
    add_crate(decor, 10.3, 37.6, 0.3)
    add_crate(decor, 9.7, 38.3, -0.15)
    # bancos alrededor de la plaza
    add_bench(decor, 3.6, -2.6, -PI * 0.5)
    add_bench(decor, -3.6, 5.2, PI * 0.5)
    add_bench(decor, 5.2, 8.3, PI)
    add_bench(decor, -3.4, -8.4, 0.0)
    # gavillas de paja cerca del molino
    for p in [[9.6, 37.4, 0.4], [9.0, 38.3, 1.3], [9.2, 44.6, 0.9], [18.9, 42.6, 0.2], [18.4, 46.0, 1.6], [11.0, 46.2, 0.5]]:
        add_hay(decor, p[0], p[1], p[2], true)
    add_hay(decor, 18.6, 43.4, 0.3, false)
    add_hay(decor, 19.4, 44.1, 1.0, false)
    # vallas del Camino Sur
    for side in [-1.0, 1.0]:
        for k in 7:
            var z := 15.0 + k * 1.7
            add_fence(decor, side * 4.45, z)
    # espantapajaros y faroles sueltos en los campos
    add_scarecrow(decor, -20.6, 57.4, -PI * 0.25)
    add_scarecrow(decor, 18.6, 59.2, PI * 0.3)
    add_lamp_post(decor, -4.4, 26.6)
    add_lamp_post(decor, 4.4, 31.0)
    add_lamp_post(decor, -15.6, 50.6)
    add_lamp_post(decor, 6.2, 62.0)

func build_crops(decor: Node3D) -> void:
    var wheat_mesh := CylinderMesh.new()
    wheat_mesh.top_radius = 0.0
    wheat_mesh.bottom_radius = 0.17
    wheat_mesh.height = 0.62
    wheat_mesh.radial_segments = 4
    wheat_mesh.rings = 1
    var wheat := []
    var plots := [[-28.0, -22.0, 54.0, 59.0, true], [20.0, 26.0, 55.2, 60.2, true], [1.0, 5.5, 60.0, 64.5, false]]
    for plot in plots:
        var x0: float = plot[0]
        var x1: float = plot[1]
        var z0: float = plot[2]
        var z1: float = plot[3]
        var is_wheat: bool = plot[4]
        var rows := int((z1 - z0) / 0.55)
        var cols := int((x1 - x0) / 0.5)
        for r in rows:
            for c in cols:
                var x := x0 + 0.35 + c * 0.5 + rng.randf_range(-0.08, 0.08)
                var z := z0 + 0.35 + r * 0.55 + rng.randf_range(-0.06, 0.06)
                if blocked(x, z, 0.2):
                    continue
                var y := floor_at(x, z)
                if is_nan(y):
                    continue
                var s := rng.randf_range(0.75, 1.15)
                var col := Color("d9b24e") if is_wheat else Color("5f9a48")
                col = col.lerp(Color.WHITE, rng.randf_range(0.0, 0.12))
                wheat.append({"t": Transform3D(Basis().scaled(Vector3(s, s, s)), Vector3(x, y + 0.3 * s, z)), "c": col})
    add_multimesh(wheat_mesh, mat(Color.WHITE, 0.95, true), wheat, false)

# ---------- criaturas (MonsterManager / RespawnManager) ----------
# Estados: IDLE, WALK, ATTACK, HURT, DYING, DEAD. Animaciones de las hojas (20 columnas):
# idle (0-1), walk (2-5), run (6-9), usada al perseguir, death (10-13), attack (14-17)
# y hurt (18-19), anadidas por tools/combat_frames.py a partir de la pose de reposo.
# ATTACK y HURT suman embestida/destello; si una hoja no trae esas columnas,
# _play_creature_anim cae a la animacion de reposo.

const ANIM_COLUMNS := {
    "idle": [0, 2, 3.0, true], "walk": [2, 4, 8.5, true], "run": [6, 4, 12.0, true],
    "death": [10, 4, 9.0, false], "attack": [14, 4, 12.0, false], "hurt": [18, 2, 9.0, false],
}
const ATTACK_TIME := 0.35      # duracion del estado ATTACK (4 fotogramas a 12 fps = 0.33 s)
const HURT_TIME := 0.22        # duracion del estado HURT (2 fotogramas a 9 fps = 0.22 s)
const CORPSE_FADE := 1.2       # segundos de desvanecimiento del cadaver antes de ocultarse
const LOOT_TEX := "res://assets/fx/loot_bag.png"

var creature_frames_cache := {}
var creature_by_id := {}
var player_targets: Array = []      # [{pid, pos, alive, protected}] que rellena preview.gd
var player_names := {1: "Aventurero"}
var local_pid := 1
var server_driven := false          # true en clientes: las criaturas y el botin los manda el anfitrion
var loot_bags := {}                 # id -> dict
var loot_order: Array = []
var _loot_seq := 0


func build_creature_frames(sheet_path: String) -> SpriteFrames:
    if creature_frames_cache.has(sheet_path):
        return creature_frames_cache[sheet_path]
    var sheet: Texture2D = load(sheet_path)
    var frames := SpriteFrames.new()
    frames.remove_animation("default")
    var cols := int(round(float(sheet.get_width()) / 32.0)) if sheet != null else 0
    for anim_name in ANIM_COLUMNS:
        var spec: Array = ANIM_COLUMNS[anim_name]
        var start: int = spec[0]
        var count: int = spec[1]
        var speed: float = spec[2]
        var looping: bool = spec[3]
        if cols < start + count:
            continue
        for row in 8:
            var anim := "%s_%d" % [anim_name, row]
            frames.add_animation(anim)
            frames.set_animation_speed(anim, speed)
            frames.set_animation_loop(anim, looping)
            for i in count:
                var atlas := AtlasTexture.new()
                atlas.atlas = sheet
                atlas.region = Rect2((start + i) * 32, row * 32, 32, 32)
                frames.add_frame(anim, atlas)
    creature_frames_cache[sheet_path] = frames
    return frames


func make_creature_shadow(size: float) -> MeshInstance3D:
    var quad := QuadMesh.new()
    quad.size = Vector2(size, size)
    var m := MeshInstance3D.new()
    m.mesh = quad
    m.rotation_degrees.x = -90.0
    m.position.y = 0.035
    var grad := Gradient.new()
    grad.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
    grad.colors = PackedColorArray([Color(0.05, 0.06, 0.1, 0.5), Color(0.05, 0.06, 0.1, 0.26), Color(0.05, 0.06, 0.1, 0.0)])
    var tex := GradientTexture2D.new()
    tex.gradient = grad
    tex.fill = GradientTexture2D.FILL_RADIAL
    tex.fill_from = Vector2(0.5, 0.5)
    tex.fill_to = Vector2(1.0, 0.5)
    tex.width = 64
    tex.height = 64
    var mm := StandardMaterial3D.new()
    mm.albedo_texture = tex
    mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mm.disable_receive_shadows = true
    m.material_override = mm
    m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    return m


func spawn_creature(uid: String, kind_key: String, cfg: Dictionary, start_wait: float, points: Array) -> void:
    var sheet_path: String = str(cfg.get("sheet", "res://assets/orc_sheet.png"))
    var pixel_size: float = float(cfg.get("pixel_size", 0.068))
    var frames := build_creature_frames(sheet_path)
    var node := Node3D.new()
    node.name = "Criatura_" + uid
    add_child(node)
    var sprite := AnimatedSprite3D.new()
    sprite.sprite_frames = frames
    sprite.pixel_size = pixel_size
    sprite.offset = Vector2(0, 15)
    sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
    sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
    sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
    sprite.shaded = true
    sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    node.add_child(sprite)
    node.add_child(make_creature_shadow(2.2 if pixel_size > 0.08 else 1.5))
    var tag := Label3D.new()
    tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    tag.font_size = 30
    tag.pixel_size = 0.0055
    tag.outline_size = 10
    var lcol := str(cfg.get("label_color", "bfe08a"))
    tag.modulate = Color(lcol) if Color.html_is_valid(lcol) else Color("bfe08a")
    tag.outline_modulate = Color("182030")
    tag.position = Vector3(0, 2.45 if pixel_size > 0.08 else 2.05, 0)
    tag.text = str(cfg.get("name", "Criatura"))
    node.add_child(tag)
    var start: Vector3 = points[0]
    var gy := floor_at(start.x, start.z)
    if is_nan(gy):
        gy = 0.0
    node.position = Vector3(start.x, gy, start.z)
    sprite.play("idle_0")
    var hp_max := float(cfg.get("hp", 40.0))
    var c := {
        "id": uid, "kind": kind_key, "title": str(cfg.get("name", "Criatura")),
        "rank": str(cfg.get("rank", "normal")), "sheet": sheet_path, "pixel_size": pixel_size,
        "node": node, "sprite": sprite, "points": points, "idx": 1 % points.size(),
        "speed": float(cfg.get("speed", 1.5)), "wait": start_wait, "dir": 0, "anim": "idle",
        "label": tag, "hp": hp_max, "hp_max": hp_max, "atk": float(cfg.get("atk", 6.0)),
        "def": float(cfg.get("def", 0.0)),
        "aggro_range": float(cfg.get("aggro_range", 5.5)), "attack_range": float(cfg.get("attack_range", 1.35)),
        "attack_cd_max": float(cfg.get("attack_cd", 1.5)), "chase_mult": float(cfg.get("chase_mult", 1.7)),
        "respawn_time": float(cfg.get("respawn_time", 20.0)), "corpse_time": float(cfg.get("corpse_time", 8.0)),
        "max_alive": int(cfg.get("max_alive", 1)), "aureus": cfg.get("aureus", [0, 0]),
        "loot_table": cfg.get("loot", []),
        "state": "IDLE", "state_t": 0.0, "dead_t": 0.0, "respawn_t": 0.0,
        "alive": true, "aggro": false, "target_pid": 0, "attack_cd": 0.0, "flash": 0.0,
        "lunge": 0.0, "loot_id": "", "damage_by": {}, "last_attacker": 0,
        "net_pos": node.position, "net_visible": true, "net_fade": 0.0,
        "sprite_h": 2.45 if pixel_size > 0.08 else 2.05,
    }
    creatures.append(c)
    creature_by_id[uid] = c


func build_creatures() -> void:
    creatures.clear()
    creature_by_id.clear()
    var kinds: Dictionary = GameData.creatures()
    for sp in GameData.spawns():
        if not (sp is Dictionary):
            continue
        var kind_key: String = str(sp.get("kind", ""))
        if not kinds.has(kind_key):
            continue
        var pts: Array = []
        for p in sp.get("points", []):
            pts.append(Vector3(float(p[0]), 0.0, float(p[1])))
        if pts.is_empty():
            continue
        spawn_creature(str(sp.get("id", kind_key)), kind_key, kinds[kind_key], float(sp.get("wait", 0.0)), pts)


func facing_from(d: Vector2) -> int:
    var bearing := atan2(d.x, d.y)
    return posmod(int(round(bearing / (PI / 4.0))), 8)


func _process(delta: float) -> void:
    if rig == null:
        return
    advance_time(delta)
    advance_weather(delta)
    apply_lighting(delta)
    apply_particles()
    update_floaters(delta)
    update_creatures(delta)
    update_loot(delta)


func _step_creature(pos: Vector3, dx: float, dz: float) -> Vector3:
    var nx := pos.x + dx
    var nz := pos.z + dz
    var gy := floor_at(nx, nz)
    if is_nan(gy):
        gy = pos.y
    return Vector3(nx, gy, nz)


func _play_creature_anim(c: Dictionary, anim_name: String, dir: int, restart: bool = false) -> void:
    var sprite: AnimatedSprite3D = c["sprite"]
    var want := "%s_%d" % [anim_name, dir]
    if not sprite.sprite_frames.has_animation(want):
        want = "idle_%d" % dir
    if restart and sprite.animation == want:
        sprite.frame = 0
        sprite.play(want)
        return
    # Las animaciones sin bucle (death, attack, hurt) se quedan en su ultimo fotograma.
    if sprite.animation != want or (not sprite.is_playing() and anim_name in ["idle", "walk", "run"]):
        sprite.play(want)


func _creature_anim_for(c: Dictionary) -> String:
    var st: String = str(c["state"])
    if st == "DYING" or st == "DEAD":
        return "death"
    if st == "ATTACK":
        return "attack"
    if st == "HURT":
        return "hurt"
    if st == "WALK":
        return "run" if bool(c["aggro"]) else "walk"
    return "idle"


func _creature_label_text(c: Dictionary) -> String:
    var st: String = str(c["state"])
    if st == "DYING":
        return "%s  (derrotado)" % str(c["title"])
    if st == "DEAD":
        var lid: String = str(c["loot_id"])
        if lid != "" and loot_bags.has(lid) and not (loot_bags[lid]["items"] as Array).is_empty():
            return "%s  (cadáver · X: botín)" % str(c["title"])
        return "%s  (cadáver)" % str(c["title"])
    var extra := "  ATACA" if bool(c["aggro"]) else ""
    var boss := "JEFE · " if str(c["rank"]) == "boss" else ""
    return "%s%s  %d/%d%s" % [boss, str(c["title"]), int(ceil(float(c["hp"]))), int(c["hp_max"]), extra]


func _refresh_creature_label(c: Dictionary) -> void:
    var label: Label3D = c["label"]
    label.text = _creature_label_text(c)


func reset_aggro(pid: int = 1) -> void:
    for c in creatures:
        if (bool(c["aggro"]) or str(c["state"]) in ["ATTACK", "HURT"]) and (int(c["target_pid"]) == pid or int(c["target_pid"]) == 0):
            c["aggro"] = false
            c["target_pid"] = 0
            c["attack_cd"] = 0.0
            c["lunge"] = 0.0
            if str(c["state"]) in ["ATTACK", "HURT"]:
                c["state"] = "IDLE"
            var sprite: AnimatedSprite3D = c["sprite"]
            sprite.position = Vector3.ZERO
            _refresh_creature_label(c)


func spawn_floater(at: Vector3, text: String, color: Color, size := 44) -> void:
    var l := Label3D.new()
    l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    l.font_size = size
    l.pixel_size = 0.006
    l.outline_size = 12
    l.modulate = color
    l.outline_modulate = Color("182030")
    l.position = at
    l.text = text
    add_child(l)
    floaters.append({"node": l, "life": 0.9, "max": 0.9})


func update_floaters(delta: float) -> void:
    var i := floaters.size() - 1
    while i >= 0:
        var f: Dictionary = floaters[i]
        f["life"] = f["life"] - delta
        var node: Label3D = f["node"]
        node.position.y += delta * 0.9
        var col: Color = node.modulate
        col.a = clampf(f["life"] / f["max"], 0.0, 1.0)
        node.modulate = col
        if f["life"] <= 0.0:
            node.queue_free()
            floaters.remove_at(i)
        i -= 1


func _alive_count(kind: String) -> int:
    var n := 0
    for c in creatures:
        if str(c["kind"]) == kind and bool(c["alive"]):
            n += 1
    return n


func _pick_target(c: Dictionary, pos: Vector3) -> Dictionary:
    # Mantiene el objetivo actual mientras siga vivo, sin proteccion y cerca.
    if bool(c["aggro"]) and int(c["target_pid"]) != 0:
        for t in player_targets:
            if int(t["pid"]) == int(c["target_pid"]):
                if bool(t["alive"]) and not bool(t["protected"]) and Vector2(t["pos"].x - pos.x, t["pos"].z - pos.z).length() < 7.5:
                    return t
                return {}
    var best := {}
    var best_d: float = float(c["aggro_range"])
    for t in player_targets:
        if not bool(t["alive"]) or bool(t["protected"]):
            continue
        var d := Vector2(t["pos"].x - pos.x, t["pos"].z - pos.z).length()
        if d <= best_d:
            best_d = d
            best = t
    return best


func _apply_creature_lunge(c: Dictionary) -> void:
    var sprite: AnimatedSprite3D = c["sprite"]
    var l: float = float(c["lunge"])
    var dv := Vector2(sin(float(c["dir"]) * PI / 4.0), cos(float(c["dir"]) * PI / 4.0))
    sprite.position = Vector3(dv.x, 0.0, dv.y) * (0.24 * l)


func _creature_growl(c: Dictionary) -> void:
    if sfx == null or sfx_cues == null:
        return
    sfx_cues.play(sfx, sfx_cues.creature_growl_cue(str(c.get("kind", ""))))


func _creature_attack(c: Dictionary, target_pid: int) -> void:
    if sfx != null:
        sfx.play("creature_attack", -4.0)
    if target_pid <= 1:
        attacks.append(float(c["atk"]))
    else:
        creature_attacked_peer.emit(target_pid, float(c["atk"]), str(c["title"]))


func _kill_creature(c: Dictionary, attacker_pid: int) -> void:
    c["hp"] = 0.0
    c["aggro"] = false
    c["target_pid"] = 0
    c["state"] = "DYING"
    c["state_t"] = GameData.timing("monster_death_anim", 0.55)
    c["respawn_t"] = float(c["respawn_time"])
    c["alive"] = false
    c["lunge"] = 0.0
    c["anim"] = "death"
    c["last_attacker"] = attacker_pid
    var sprite: AnimatedSprite3D = c["sprite"]
    sprite.position = Vector3.ZERO
    sprite.transparency = 0.0
    (c["label"] as Label3D).transparency = 0.0
    _play_creature_anim(c, "death", int(c["dir"]), true)
    _refresh_creature_label(c)


func _respawn_creature(c: Dictionary) -> void:
    # Prevencion de duplicados: no reaparece si su especie ya alcanzo el maximo de vivos.
    if _alive_count(str(c["kind"])) >= int(c["max_alive"]):
        c["respawn_t"] = 1.0
        return
    var pts: Array = c["points"]
    var home: Vector3 = pts[0]
    var hy := floor_at(home.x, home.z)
    if is_nan(hy):
        hy = 0.0
    var node: Node3D = c["node"]
    node.position = Vector3(home.x, hy, home.z)
    node.visible = true
    c["hp"] = float(c["hp_max"])
    c["state"] = "IDLE"
    c["state_t"] = 0.0
    c["aggro"] = false
    c["target_pid"] = 0
    c["attack_cd"] = 0.0
    c["flash"] = 0.0
    c["lunge"] = 0.0
    c["wait"] = rng.randf_range(0.8, 1.6)
    c["idx"] = 1 % pts.size()
    c["dir"] = 0
    c["anim"] = "idle"
    c["alive"] = true
    c["state_t"] = 0.0
    c["dead_t"] = 0.0
    c["loot_id"] = ""
    c["damage_by"] = {}
    c["last_attacker"] = 0
    c["respawn_t"] = 0.0
    c["net_visible"] = true
    c["net_pos"] = node.position
    var sprite: AnimatedSprite3D = c["sprite"]
    sprite.modulate = Color.WHITE
    sprite.position = Vector3.ZERO
    sprite.transparency = 0.0
    c["net_fade"] = 0.0
    (c["label"] as Label3D).transparency = 0.0
    _play_creature_anim(c, "idle", 0, true)
    _refresh_creature_label(c)


# Golpea a la criatura viva mas cercana dentro de `reach` (solo anfitrion / un jugador).
func hit_creature(pos: Vector3, reach: float, power: float, attacker_pid: int = 1) -> Dictionary:
    if server_driven:
        return {"hit": false}
    var best: Dictionary = {}
    var best_d := reach
    for c in creatures:
        if not bool(c["alive"]):
            continue
        var node: Node3D = c["node"]
        var d := Vector2(node.position.x - pos.x, node.position.z - pos.z).length()
        if d <= best_d:
            best_d = d
            best = c
    if best.is_empty():
        return {"hit": false}
    var dmg := maxf(1.0, power - float(best["def"]))
    best["hp"] = maxf(0.0, float(best["hp"]) - dmg)
    best["flash"] = 0.22
    best["aggro"] = true
    if attacker_pid != 0:
        var by: Dictionary = best["damage_by"]
        by[attacker_pid] = float(by.get(attacker_pid, 0.0)) + dmg
        best["damage_by"] = by
        best["last_attacker"] = attacker_pid
        if int(best["target_pid"]) == 0:
            best["target_pid"] = attacker_pid
    var node2: Node3D = best["node"]
    spawn_floater(node2.position + Vector3(0, float(best["sprite_h"]) + 0.35, 0), "-%d" % int(round(dmg)), Color("ffd27a"))
    var result := {"hit": true, "id": best["id"], "name": best["title"], "damage": dmg, "killed": false, "rank": str(best["rank"]), "kind": str(best["kind"]), "pos": node2.position, "sprite_h": best["sprite_h"]}
    if float(best["hp"]) <= 0.0:
        _kill_creature(best, attacker_pid)
        result["killed"] = true
    else:
        # HERIDO: cancela ataque/persecucion un instante.
        best["state"] = "HURT"
        best["state_t"] = HURT_TIME
        best["anim"] = "hurt"
        best["lunge"] = 0.0
        var sp2: AnimatedSprite3D = best["sprite"]
        sp2.position = Vector3.ZERO
        sp2.modulate = Color(1.0, 0.55, 0.55)
        _play_creature_anim(best, "hurt", int(best["dir"]), true)
        _refresh_creature_label(best)
    return result


func update_creatures(delta: float) -> void:
    if server_driven:
        update_creatures_remote(delta)
        return
    for c in creatures:
        var node: Node3D = c["node"]
        var sprite: AnimatedSprite3D = c["sprite"]
        var st: String = str(c["state"])
        if float(c["flash"]) > 0.0:
            c["flash"] = maxf(0.0, float(c["flash"]) - delta)
            sprite.modulate = Color(1.0, 0.55, 0.55) if float(c["flash"]) > 0.0 else Color.WHITE
        if st == "DYING":
            c["state_t"] = maxf(0.0, float(c["state_t"]) - delta)
            c["respawn_t"] = maxf(0.0, float(c["respawn_t"]) - delta)
            if float(c["state_t"]) <= 0.0:
                c["state"] = "DEAD"
                c["dead_t"] = float(c["corpse_time"])
                _create_loot(c)
                creature_dust.emit(node.position, float(c["sprite_h"]))
                _refresh_creature_label(c)
            continue
        if st == "DEAD":
            c["respawn_t"] = maxf(0.0, float(c["respawn_t"]) - delta)
            if node.visible:
                c["dead_t"] = maxf(0.0, float(c["dead_t"]) - delta)
                # Desvanecimiento del cadaver en sus ultimos CORPSE_FADE segundos.
                var fade := clampf(1.0 - float(c["dead_t"]) / CORPSE_FADE, 0.0, 1.0)
                sprite.transparency = fade
                (c["label"] as Label3D).transparency = fade
                if float(c["dead_t"]) <= 0.0:
                    node.visible = false
            if float(c["respawn_t"]) <= 0.0:
                _respawn_creature(c)
            continue
        if float(c["attack_cd"]) > 0.0:
            c["attack_cd"] = maxf(0.0, float(c["attack_cd"]) - delta)
        if st == "HURT":
            c["state_t"] = maxf(0.0, float(c["state_t"]) - delta)
            _play_creature_anim(c, "hurt", int(c["dir"]))
            if float(c["state_t"]) <= 0.0:
                c["state"] = "IDLE"
            continue
        if st == "ATTACK":
            c["state_t"] = maxf(0.0, float(c["state_t"]) - delta)
            c["lunge"] = clampf(float(c["state_t"]) / ATTACK_TIME, 0.0, 1.0)
            _play_creature_anim(c, "attack", int(c["dir"]))
            _apply_creature_lunge(c)
            if float(c["state_t"]) <= 0.0:
                c["state"] = "IDLE"
                c["lunge"] = 0.0
                sprite.position = Vector3.ZERO
            continue
        # IDLE / WALK: buscar objetivo, perseguir, atacar o patrullar
        var pos := node.position
        var tgt := _pick_target(c, pos)
        if tgt.is_empty():
            if bool(c["aggro"]):
                c["aggro"] = false
                c["target_pid"] = 0
                _refresh_creature_label(c)
            if float(c["wait"]) > 0.0:
                c["wait"] = float(c["wait"]) - delta
                c["state"] = "IDLE"
                c["anim"] = "idle"
                if float(c["wait"]) <= 0.0:
                    c["idx"] = (int(c["idx"]) + 1) % (c["points"] as Array).size()
                _play_creature_anim(c, "idle", int(c["dir"]))
                continue
            var target: Vector3 = c["points"][int(c["idx"])]
            var d := Vector2(target.x - pos.x, target.z - pos.z)
            if d.length() < 0.15:
                c["wait"] = rng.randf_range(1.8, 4.2) if int(c["idx"]) != 0 else rng.randf_range(0.8, 1.8)
                c["state"] = "IDLE"
                c["anim"] = "idle"
                _play_creature_anim(c, "idle", int(c["dir"]))
                continue
            var dir_vec := d.normalized()
            c["dir"] = facing_from(dir_vec)
            c["state"] = "WALK"
            c["anim"] = "walk"
            var step: float = float(c["speed"]) * delta
            if step > d.length():
                step = d.length()
            node.position = _step_creature(node.position, dir_vec.x * step, dir_vec.y * step)
            _play_creature_anim(c, "walk", int(c["dir"]))
            continue
        var tpid: int = int(tgt["pid"])
        var tpos: Vector3 = tgt["pos"]
        var to_t := Vector2(tpos.x - pos.x, tpos.z - pos.z)
        if not bool(c["aggro"]):
            c["aggro"] = true
            _creature_growl(c)
            c["target_pid"] = tpid
            _refresh_creature_label(c)
        c["target_pid"] = tpid
        if to_t.length() > 0.01:
            c["dir"] = facing_from(to_t.normalized())
        if to_t.length() < float(c["attack_range"]):
            if float(c["attack_cd"]) <= 0.0:
                c["attack_cd"] = float(c["attack_cd_max"])
                c["state"] = "ATTACK"
                c["state_t"] = ATTACK_TIME
                c["anim"] = "attack"
                c["lunge"] = 1.0
                _play_creature_anim(c, "attack", int(c["dir"]), true)
                _creature_attack(c, tpid)
                _refresh_creature_label(c)
            else:
                c["state"] = "IDLE"
                c["anim"] = "idle"
                c["lunge"] = 0.0
                _play_creature_anim(c, "idle", int(c["dir"]))
            _apply_creature_lunge(c)
            continue
        var chase := to_t.normalized()
        c["state"] = "WALK"
        c["anim"] = "run"
        var chase_step: float = float(c["speed"]) * float(c["chase_mult"]) * delta
        if chase_step > to_t.length():
            chase_step = to_t.length()
        node.position = _step_creature(node.position, chase.x * chase_step, chase.y * chase_step)
        _play_creature_anim(c, "run", int(c["dir"]))


# ---------- criaturas en clientes (estado enviado por el anfitrion) ----------

func creature_snapshot() -> Array:
    var out: Array = []
    for c in creatures:
        var node: Node3D = c["node"]
        out.append([str(c["id"]), node.position, int(c["dir"]), str(c["state"]), float(c["hp"]),
            bool(c["aggro"]), str(c["anim"]), node.visible, _creature_label_text(c), float(c["state_t"]),
            float((c["sprite"] as AnimatedSprite3D).transparency)])
    return out


func apply_creature_snapshot(list: Array) -> void:
    for entry in list:
        if not (entry is Array) or entry.size() < 8:
            continue
        var cid: String = str(entry[0])
        if not creature_by_id.has(cid):
            continue
        var c: Dictionary = creature_by_id[cid]
        c["net_pos"] = entry[1]
        c["dir"] = int(entry[2])
        c["state"] = str(entry[3])
        c["hp"] = float(entry[4])
        c["aggro"] = bool(entry[5])
        c["anim"] = str(entry[6])
        c["net_visible"] = bool(entry[7])
        if entry.size() > 9:
            c["state_t"] = float(entry[9])
        if entry.size() > 10:
            c["net_fade"] = float(entry[10])
        var tag: Label3D = c["label"]
        tag.text = str(entry[8]) if entry.size() > 8 else _creature_label_text(c)
        if str(entry[3]) == "DYING":
            c["alive"] = false
        elif str(entry[3]) == "DEAD":
            c["alive"] = false
        else:
            c["alive"] = true


func update_creatures_remote(delta: float) -> void:
    for c in creatures:
        var node: Node3D = c["node"]
        var vis: bool = bool(c.get("net_visible", true))
        node.visible = vis
        if not vis:
            continue
        var target: Vector3 = c.get("net_pos", node.position)
        var w := 1.0 - exp(-14.0 * delta) if delta > 0.0 else 1.0
        node.position = node.position.lerp(target, w)
        var st: String = str(c["state"])
        var sprite: AnimatedSprite3D = c["sprite"]
        var lbl: Label3D = c["label"]
        var dir: int = int(c["dir"])
        var prev_st: String = str(c.get("prev_st", ""))
        c["state_t"] = maxf(0.0, float(c.get("state_t", 0.0)) - delta)
        var fade: float = clampf(float(c.get("net_fade", 0.0)), 0.0, 1.0)
        sprite.transparency = fade
        lbl.transparency = fade
        if st == "DYING" or st == "DEAD":
            _play_creature_anim(c, "death", dir)
            c["anim"] = "death"
            c["lunge"] = 0.0
            sprite.position = Vector3.ZERO
            sprite.modulate = Color.WHITE
            if st == "DEAD" and prev_st == "DYING":
                creature_dust.emit(node.position, float(c["sprite_h"]))
        else:
            var an: String = str(c["anim"]) if str(c["anim"]) in ["idle", "walk", "run", "attack", "hurt"] else "idle"
            _play_creature_anim(c, an, dir)
            if st == "ATTACK" and prev_st != "ATTACK" and sfx != null:
                sfx.play("creature_attack", -4.0)
            # Mismos efectos que en el anfitrion: embestida en ATTACK y destello en HURT.
            if st == "ATTACK":
                c["lunge"] = clampf(float(c["state_t"]) / ATTACK_TIME, 0.0, 1.0)
                _apply_creature_lunge(c)
            else:
                c["lunge"] = 0.0
                sprite.position = Vector3.ZERO
            sprite.modulate = Color(1.0, 0.55, 0.55) if (st == "HURT" and float(c["state_t"]) > 0.0) else Color.WHITE
        c["prev_st"] = st
        var aggro_now: bool = bool(c["aggro"])
        if st != "DYING" and st != "DEAD" and aggro_now and not bool(c.get("prev_aggro", false)):
            _creature_growl(c)
        c["prev_aggro"] = aggro_now


# ---------- tiempo y clima (restaurado; estaba entre las criaturas y los controles) ----------

func advance_time(delta: float) -> void:
    var speed: float = TIME_SPEEDS[speed_index]
    hour += delta * speed * 24.0 / DAY_SECONDS
    if hour >= 24.0:
        hour = fmod(hour, 24.0)
        day += 1


func weather_targets(w: String) -> Dictionary:
    match w:
        "nublado": return {"cloud": 1.0, "rain": 0.0, "snow": 0.0, "fog": 0.0, "storm": 0.0}
        "neblina": return {"cloud": 0.65, "rain": 0.0, "snow": 0.0, "fog": 1.0, "storm": 0.0}
        "lluvia": return {"cloud": 1.0, "rain": 1.0, "snow": 0.0, "fog": 0.0, "storm": 0.0}
        "tormenta": return {"cloud": 1.0, "rain": 1.0, "snow": 0.0, "fog": 0.15, "storm": 1.0}
        "nieve": return {"cloud": 0.85, "rain": 0.0, "snow": 1.0, "fog": 0.35, "storm": 0.0}
    return {"cloud": 0.0, "rain": 0.0, "snow": 0.0, "fog": 0.0, "storm": 0.0}


func pick_next_weather() -> String:
    var roll := rng.randf()
    var acc := 0.0
    var pick := "soleado"
    for item in WEATHER_WEIGHTS:
        acc += item[1]
        if roll <= acc:
            pick = item[0]
            break
    if pick == weather_now:
        pick = "nublado" if pick == "soleado" else "soleado"
    return pick


func advance_weather(delta: float) -> void:
    # El anfitrion (o el modo un jugador) decide cuando cambia el clima.
    # Los clientes solo reciben weather_now del anfitrion.
    if not remote:
        if weather_mode == "auto":
            weather_timer -= delta
            if weather_timer <= 0.0:
                weather_now = pick_next_weather()
                weather_timer = rng.randf_range(WEATHER_MIN_SECONDS, WEATHER_MAX_SECONDS)
        elif WEATHER_NAMES.has(weather_mode):
            weather_now = weather_mode
    var tgt := weather_targets(weather_now)
    var w := 1.0 - exp(-0.32 * delta)
    cloud_amount = settle(cloud_amount, tgt["cloud"], w)
    rain_amount = settle(rain_amount, tgt["rain"], w)
    snow_amount = settle(snow_amount, tgt["snow"], w)
    fog_amount = settle(fog_amount, tgt["fog"], w)
    storm_amount = settle(storm_amount, tgt["storm"], w)


func settle(value: float, target: float, w: float) -> float:
    var v := lerpf(value, target, w)
    return target if absf(v - target) < 0.002 else v


# ---------- estado de mundo para la red ----------

func server_state() -> Array:
    return [hour, day, weather_now, weather_mode, speed_index]


func apply_server_state(state: Array) -> void:
    if state.size() < 5:
        return
    hour = fposmod(float(state[0]), 24.0)
    day = int(state[1])
    if WEATHER_NAMES.has(str(state[2])):
        weather_now = str(state[2])
    weather_mode = str(state[3])
    speed_index = clampi(int(state[4]), 0, TIME_SPEEDS.size() - 1)


func day_phase() -> Dictionary:
    # Devuelve iluminacion solar/mensual y cantidad de noche segun la hora.
    var is_day := hour >= 6.0 and hour < 18.0
    var t: float
    if is_day:
        t = (hour - 6.0) / 12.0
    else:
        t = fposmod(hour - 18.0, 24.0) / 12.0
    var daylight := clampf(sin((hour - 6.0) / 12.0 * PI), 0.0, 1.0)
    var night_k := 1.0 - smoothstep(0.0, 0.16, daylight)
    var dusk_k := smoothstep(0.0, 0.22, daylight) * (1.0 - smoothstep(0.28, 0.7, daylight))
    return {
        "is_day": is_day, "t": t, "daylight": daylight,
        "night": night_k, "dusk": dusk_k,
        "dawn": hour >= 6.0 and hour < 8.0
    }


func apply_lighting(delta: float) -> void:
    if rig == null or rig.env == null:
        return
    var env: Environment = rig.env
    var sun: DirectionalLight3D = rig.sun
    var looks: Dictionary = rig.LOOKS
    var p: Array = looks[rig.look]
    var base_ambient: Color = p[0]
    var base_amb_energy: float = p[1]
    var base_sun: Color = p[2]
    var base_sun_energy: float = p[3]
    var base_sky: Color = p[4]
    var base_lamp_mult: float = p[6]
    var base_fog: float = p[7]
    var ph := day_phase()
    var is_day: bool = ph["is_day"]
    var t: float = ph["t"]
    var daylight: float = ph["daylight"]
    var night_k: float = ph["night"]
    var dusk_k: float = ph["dusk"]
    var cloud := cloud_amount
    var rain := rain_amount
    var snow := snow_amount
    var fog := fog_amount
    var storm := storm_amount
    # relampagos durante la tormenta
    if storm > 0.05 and delta > 0.0:
        _lightning_timer -= delta
        if _lightning_timer <= 0.0:
            _flash = 1.0
            _lightning_timer = rng.randf_range(2.5, 8.0)
            lightning_struck.emit()
    if _flash > 0.0 and delta > 0.0:
        _flash = maxf(0.0, _flash - delta * 5.0)
    var flash := _flash * storm

    # posicion del sol o de la luna
    var elev := 0.0
    var az := 0.0
    if is_day:
        elev = sin(t * PI) * 62.0 + 6.0
        az = lerpf(-75.0, 75.0, t)
    else:
        elev = sin(t * PI) * 48.0 + 8.0
        az = lerpf(-75.0, 75.0, t)
    sun.rotation_degrees = Vector3(-elev, az, 0.0)

    # escala por clima
    var sun_scale := lerpf(1.0, 0.26, cloud) * lerpf(1.0, 0.5, rain) * lerpf(1.0, 0.55, snow) * lerpf(1.0, 0.55, fog) * lerpf(1.0, 0.6, storm)
    var amb_scale := 0.82 * lerpf(1.0, 0.86, cloud) * lerpf(1.0, 0.74, rain) * lerpf(1.0, 0.92, snow) * lerpf(1.0, 0.95, fog) * lerpf(1.0, 0.72, storm)
    var fog_scale := lerpf(1.0, 1.35, cloud) * lerpf(1.0, 2.3, rain) * lerpf(1.0, 3.4, fog) * lerpf(1.0, 2.6, snow) * lerpf(1.0, 1.6, storm)

    # luz direccional: sol de dia, luna de noche
    var day_color := base_sun.lerp(Color("ffe0aa"), 0.32).lerp(Color("ff9550"), dusk_k * 0.8)
    var day_energy := base_sun_energy * 1.12 * (0.1 + 0.9 * pow(daylight, 0.7)) * sun_scale
    var moon_color := Color("8fa8e0")
    var moon_energy := 0.32 * (1.0 - cloud * 0.75) * (1.0 - rain * 0.4) * (1.0 - snow * 0.4) * (1.0 - fog * 0.5)
    sun.light_color = day_color.lerp(moon_color, night_k)
    sun.light_energy = lerpf(day_energy, moon_energy, night_k) + flash * 0.9

    # luz ambiente
    var day_amb := base_ambient.lerp(Color("ffe2c4"), 0.22).lerp(Color("ffd0a6"), dusk_k * 0.35).lerp(Color("9aa6b0"), cloud * 0.35)
    day_amb = day_amb.lerp(Color("c3ccd0"), fog * 0.55).lerp(Color("d6dee8"), snow * 0.35).lerp(Color("6c7686"), storm * 0.45)
    var night_amb := Color("46578a")
    env.ambient_light_color = day_amb.lerp(night_amb, night_k)
    if flash > 0.0:
        env.ambient_light_color = env.ambient_light_color.lerp(Color("dfe8ff"), flash)
    var day_amb_e := base_amb_energy * (0.45 + 0.55 * daylight) * amb_scale
    var night_amb_e := base_amb_energy * 0.42 * (1.0 - cloud * 0.15)
    env.ambient_light_energy = lerpf(day_amb_e, night_amb_e, night_k) + flash * 1.2

    # cielo y niebla
    var sky := base_sky.lerp(Color("f2a15e"), dusk_k * 0.55)
    sky = sky.lerp(Color("0c1326"), night_k)
    sky = sky.lerp(Color("7c8894"), cloud * 0.72)
    sky = sky.lerp(Color("46525e"), rain * 0.55)
    sky = sky.lerp(Color("c9d2d6"), fog * 0.78)
    sky = sky.lerp(Color("dbe3ea"), snow * 0.6)
    sky = sky.lerp(Color("2a3342"), storm * 0.6)
    if flash > 0.0:
        sky = sky.lerp(Color("e8f0ff"), flash)
    env.background_color = sky
    env.fog_light_color = sky
    env.fog_density = base_fog * 0.55 * fog_scale * (1.0 + night_k * 0.2)

    # faroles: mas fuertes de noche, con lluvia o nubes
    var lamp_mult := base_lamp_mult * lerpf(lerpf(0.5, 1.35, cloud), 2.7, night_k) * (1.0 + rain * 0.2 + fog * 0.35)
    if rig.lamps.size() == rig.powers.size():
        for i in rig.lamps.size():
            rig.lamps[i].light_energy = rig.powers[i] * lamp_mult

    # exposicion y brillo
    env.tonemap_exposure = 0.82 * (1.0 - cloud * 0.1 - rain * 0.08 - fog * 0.06 - snow * 0.05 - storm * 0.1) * lerpf(1.0, 1.08, night_k)
    env.tonemap_exposure += flash * 0.15
    env.glow_intensity = 0.36 + night_k * 0.16 + fog * 0.12 + snow * 0.1


func build_weather_fx() -> void:
    # lluvia: particulas en caja alrededor del heroe
    rain = GPUParticles3D.new()
    rain.amount = 1500
    rain.lifetime = 0.85
    rain.preprocess = 0.85
    rain.local_coords = false
    rain.visibility_aabb = AABB(Vector3(-24, -18, -24), Vector3(48, 36, 48))
    rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var rp := ParticleProcessMaterial.new()
    rp.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
    rp.emission_box_extents = Vector3(17.0, 0.6, 17.0)
    rp.direction = Vector3(0.16, -1.0, 0.05)
    rp.spread = 2.0
    rp.gravity = Vector3(0.4, -3.0, 0.0)
    rp.initial_velocity_min = 21.0
    rp.initial_velocity_max = 28.0
    rp.scale_min = 0.8
    rp.scale_max = 1.35
    rain.process_material = rp
    var drop := QuadMesh.new()
    drop.size = Vector2(0.035, 0.62)
    var dm := StandardMaterial3D.new()
    dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    dm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
    dm.billboard_keep_scale = true
    dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    dm.albedo_color = Color(0.72, 0.82, 0.96, 0.48)
    dm.disable_receive_shadows = true
    drop.material = dm
    rain.draw_pass_1 = drop
    rain.amount_ratio = 0.0
    rain.emitting = false
    add_child(rain)

    # nieve: copos pequenos que caen despacio y se desvian con el viento
    snow = GPUParticles3D.new()
    snow.amount = 1200
    snow.lifetime = 6.0
    snow.preprocess = 6.0
    snow.local_coords = false
    snow.visibility_aabb = AABB(Vector3(-24, -16, -24), Vector3(48, 32, 48))
    snow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var sp := ParticleProcessMaterial.new()
    sp.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
    sp.emission_box_extents = Vector3(16.0, 0.6, 16.0)
    sp.direction = Vector3(0.28, -1.0, 0.1)
    sp.spread = 6.0
    sp.gravity = Vector3(0.15, -0.55, 0.04)
    sp.initial_velocity_min = 1.5
    sp.initial_velocity_max = 2.5
    sp.scale_min = 0.55
    sp.scale_max = 1.25
    snow.process_material = sp
    var flake := SphereMesh.new()
    flake.radius = 0.028
    flake.height = 0.056
    flake.radial_segments = 4
    flake.rings = 2
    var sm := StandardMaterial3D.new()
    sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    sm.albedo_color = Color(0.96, 0.98, 1.0, 0.9)
    sm.emission_enabled = true
    sm.emission = Color(0.85, 0.9, 1.0)
    sm.emission_energy_multiplier = 0.5
    flake.material = sm
    snow.draw_pass_1 = flake
    snow.amount_ratio = 0.0
    snow.emitting = false
    add_child(snow)

    # luciernagas de noche (si no llueve)
    fireflies = GPUParticles3D.new()
    fireflies.amount = 70
    fireflies.lifetime = 5.0
    fireflies.preprocess = 5.0
    fireflies.local_coords = false
    fireflies.visibility_aabb = AABB(Vector3(-22, -4, -22), Vector3(44, 14, 44))
    fireflies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var fp := ParticleProcessMaterial.new()
    fp.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
    fp.emission_box_extents = Vector3(15.0, 1.5, 15.0)
    fp.direction = Vector3(0, 1, 0)
    fp.spread = 180.0
    fp.initial_velocity_min = 0.08
    fp.initial_velocity_max = 0.35
    fp.gravity = Vector3(0.05, 0.12, 0.03)
    fp.scale_min = 0.6
    fp.scale_max = 1.2
    fireflies.process_material = fp
    var dot := SphereMesh.new()
    dot.radius = 0.035
    dot.height = 0.07
    dot.radial_segments = 4
    dot.rings = 2
    var fm := StandardMaterial3D.new()
    fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    fm.albedo_color = Color(1.0, 0.93, 0.55)
    fm.emission_enabled = true
    fm.emission = Color(1.0, 0.88, 0.4)
    fm.emission_energy_multiplier = 3.5
    dot.material = fm
    fireflies.draw_pass_1 = dot
    fireflies.amount_ratio = 0.0
    fireflies.emitting = false
    add_child(fireflies)


func apply_particles() -> void:
    if rain != null:
        var rr := clampf(rain_amount, 0.0, 1.0)
        rain.position = focus_point + Vector3(0, 13.0, 0)
        rain.amount_ratio = rr
        rain.emitting = rr > 0.02
    if snow != null:
        var sn := clampf(snow_amount, 0.0, 1.0)
        snow.position = focus_point + Vector3(0, 12.0, 0)
        snow.amount_ratio = sn
        snow.emitting = sn > 0.02
    if fireflies != null and rig != null:
        var ph := day_phase()
        var nk: float = ph["night"]
        var ff := clampf(nk * (1.0 - rain_amount * 0.9) * (1.0 - snow_amount * 0.8) * (1.0 - fog_amount * 0.6), 0.0, 1.0)
        fireflies.position = focus_point + Vector3(0, 1.4, 0)
        fireflies.amount_ratio = ff
        fireflies.emitting = ff > 0.05


# ---------- botin temporal (LootManager) ----------

func _loot_add(items: Array, id: String, qty: int) -> void:
    if qty <= 0:
        return
    for e in items:
        if str(e["id"]) == id:
            e["qty"] = int(e["qty"]) + qty
            return
    items.append({"id": id, "qty": qty})


func _player_display_name(pid: int) -> String:
    return str(player_names.get(pid, "Jugador"))


func _make_loot_marker(pos: Vector3, title: String) -> Node3D:
    var n := Node3D.new()
    n.name = "BolsaBotin"
    n.position = pos
    var sp := Sprite3D.new()
    sp.texture = load(LOOT_TEX)
    sp.pixel_size = 0.03
    sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
    sp.shaded = false
    sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
    sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    sp.position = Vector3(0, 0.7, 0)
    n.add_child(sp)
    var tag := Label3D.new()
    tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    tag.font_size = 26
    tag.pixel_size = 0.0052
    tag.outline_size = 8
    tag.modulate = Color("ffd98a")
    tag.outline_modulate = Color("182030")
    tag.position = Vector3(0, 1.35, 0)
    tag.text = "Botín"
    n.add_child(tag)
    add_child(n)
    return n


func _free_marker(bag: Dictionary) -> void:
    var m = bag.get("marker", null)
    if m != null and is_instance_valid(m):
        m.queue_free()
    bag["marker"] = null


func _create_loot(c: Dictionary) -> void:
    if server_driven:
        return
    var items: Array = []
    for entry in c["loot_table"]:
        if not (entry is Dictionary):
            continue
        if rng.randf() > float(entry.get("chance", 1.0)):
            continue
        var id: String = str(entry.get("id", ""))
        if not Combat.ITEMS.has(id):
            continue
        var qty := rng.randi_range(int(entry.get("min", 1)), int(entry.get("max", 1)))
        _loot_add(items, id, qty)
    var au: Array = c["aureus"]
    var au_qty := 0
    if au.size() >= 2:
        au_qty = rng.randi_range(int(au[0]), int(au[1]))
    if au_qty > 0:
        _loot_add(items, "aureus", au_qty)
    if items.is_empty():
        return
    _loot_seq += 1
    var bag_id := "botin_%s_%d" % [str(c["id"]), _loot_seq]
    var node: Node3D = c["node"]
    var owner_pid: int = int(c["last_attacker"]) if int(c["last_attacker"]) != 0 else local_pid
    var parts: Array = []
    for pid in (c["damage_by"] as Dictionary).keys():
        parts.append(int(pid))
    var life_t := GameData.timing("loot_lifetime", 120.0)
    var bag := {
        "id": bag_id, "uid": str(c["id"]), "kind": str(c["kind"]), "name": str(c["title"]),
        "rank": str(c["rank"]), "sheet": str(c["sheet"]), "pos": node.position, "items": items,
        "time_left": life_t, "lifetime": life_t, "warn": GameData.timing("loot_warning", 20.0),
        "owner": owner_pid, "owner_name": _player_display_name(owner_pid),
        "ownership_left": GameData.timing("loot_ownership", 30.0),
        "share": GameData.share_participants(), "participants": parts,
        "marker": _make_loot_marker(node.position, str(c["title"])), "pending": 0,
    }
    loot_bags[bag_id] = bag
    loot_order.append(bag_id)
    c["loot_id"] = bag_id
    loot_created.emit(bag)
    loot_changed.emit()


func _remove_bag(bag_id: String, reason: String) -> void:
    if not loot_bags.has(bag_id):
        return
    var bag: Dictionary = loot_bags[bag_id]
    _free_marker(bag)
    var uid: String = str(bag.get("uid", ""))
    loot_bags.erase(bag_id)
    loot_order.erase(bag_id)
    if creature_by_id.has(uid):
        var c: Dictionary = creature_by_id[uid]
        if str(c["loot_id"]) == bag_id:
            c["loot_id"] = ""
            _refresh_creature_label(c)
    loot_removed.emit(bag_id, reason)
    loot_changed.emit()


func bag_by_id(bag_id: String) -> Dictionary:
    return loot_bags.get(bag_id, {})


func bag_has_items(bag: Dictionary) -> bool:
    return not bag.is_empty() and not (bag["items"] as Array).is_empty()


func update_loot(delta: float) -> void:
    if server_driven:
        for bag in loot_bags.values():
            bag["time_left"] = maxf(0.0, float(bag["time_left"]) - delta)
            bag["ownership_left"] = maxf(0.0, float(bag["ownership_left"]) - delta)
        return
    var expired: Array = []
    for bag_id in loot_order:
        var bag: Dictionary = loot_bags.get(bag_id, {})
        if bag.is_empty():
            continue
        bag["time_left"] = maxf(0.0, float(bag["time_left"]) - delta)
        bag["ownership_left"] = maxf(0.0, float(bag["ownership_left"]) - delta)
        if float(bag["time_left"]) <= 0.0:
            expired.append(bag_id)
    for bag_id in expired:
        if not loot_bags.has(bag_id):
            continue
        var bag2: Dictionary = loot_bags[bag_id]
        _remove_bag(str(bag_id), "expired")
        loot_expired.emit(bag2)


func nearest_bag(pos: Vector3, reach: float) -> Dictionary:
    var best := {}
    var best_d := reach
    for bag_id in loot_order:
        var bag: Dictionary = loot_bags.get(bag_id, {})
        if not bag_has_items(bag):
            continue
        var bp: Vector3 = bag["pos"]
        var d := Vector2(bp.x - pos.x, bp.z - pos.z).length()
        if d <= best_d:
            best_d = d
            best = bag
    return best


# Reglas de acceso: "" si `pid` puede recoger; "protected", "empty" o "gone" si no.
func can_take(bag_id: String, pid: int) -> String:
    if not loot_bags.has(bag_id):
        return "gone"
    var bag: Dictionary = loot_bags[bag_id]
    if not bag_has_items(bag):
        return "empty"
    if float(bag["ownership_left"]) <= 0.0:
        return ""
    if pid == int(bag["owner"]):
        return ""
    var parts: Array = bag["participants"]
    if bool(bag["share"]) and parts.has(pid):
        return ""
    return "protected"


# Quita `qty` unidades de la entrada `index`. Devuelve {id, qty} o {} si no existe.
func bag_take(bag_id: String, index: int, qty: int = 1) -> Dictionary:
    if not loot_bags.has(bag_id):
        return {}
    var bag: Dictionary = loot_bags[bag_id]
    var items: Array = bag["items"]
    if index < 0 or index >= items.size():
        return {}
    var e: Dictionary = items[index]
    var take := mini(qty, int(e["qty"]))
    if take <= 0:
        return {}
    e["qty"] = int(e["qty"]) - take
    if int(e["qty"]) <= 0:
        items.remove_at(index)
    loot_changed.emit()
    return {"id": str(e["id"]), "qty": take}


# Devuelve objetos al botin (usado si el cliente no pudo guardarlos: inventario lleno).
func bag_put(bag_id: String, index: int, id: String, qty: int) -> void:
    if qty <= 0 or not loot_bags.has(bag_id):
        return
    var bag: Dictionary = loot_bags[bag_id]
    var items: Array = bag["items"]
    for e in items:
        if str(e["id"]) == id:
            e["qty"] = int(e["qty"]) + qty
            loot_changed.emit()
            return
    items.insert(clampi(index, 0, items.size()), {"id": id, "qty": qty})
    loot_changed.emit()


func remove_bag_if_empty(bag_id: String, reason: String = "empty") -> bool:
    if not loot_bags.has(bag_id):
        return false
    var bag: Dictionary = loot_bags[bag_id]
    if bag_has_items(bag) or int(bag.get("pending", 0)) > 0:
        return false
    _remove_bag(bag_id, reason)
    return true


func apply_bag_removed(bag_id: String, reason: String) -> void:
    _remove_bag(bag_id, reason)


func loot_snapshot() -> Array:
    var out: Array = []
    for bag_id in loot_order:
        var bag: Dictionary = loot_bags.get(bag_id, {})
        if not bag_has_items(bag) and int(bag.get("pending", 0)) <= 0:
            continue
        out.append({
            "id": bag["id"], "uid": bag["uid"], "kind": bag["kind"], "name": bag["name"], "rank": bag["rank"],
            "sheet": bag["sheet"], "pos": bag["pos"], "items": (bag["items"] as Array).duplicate(true),
            "t": bag["time_left"], "lt": bag["lifetime"], "w": bag["warn"],
            "owner": bag["owner"], "owner_name": bag["owner_name"], "ot": bag["ownership_left"],
            "share": bag["share"], "participants": (bag["participants"] as Array).duplicate(),
        })
    return out


func apply_loot_snapshot(list: Array) -> void:
    var seen: Array = []
    for entry in list:
        if not (entry is Dictionary):
            continue
        var bag_id: String = str(entry.get("id", ""))
        if bag_id == "":
            continue
        seen.append(bag_id)
        var bag: Dictionary = loot_bags.get(bag_id, {})
        var is_new := bag.is_empty()
        if is_new:
            bag = {"id": bag_id, "marker": null, "pending": 0}
            loot_bags[bag_id] = bag
            loot_order.append(bag_id)
        bag["uid"] = str(entry.get("uid", ""))
        bag["kind"] = str(entry.get("kind", ""))
        bag["name"] = str(entry.get("name", ""))
        bag["rank"] = str(entry.get("rank", "normal"))
        bag["sheet"] = str(entry.get("sheet", ""))
        bag["pos"] = entry.get("pos", Vector3.ZERO)
        var items: Array = []
        for it in entry.get("items", []):
            if it is Dictionary:
                items.append({"id": str(it.get("id", "")), "qty": int(it.get("qty", 0))})
        bag["items"] = items
        bag["time_left"] = float(entry.get("t", 0.0))
        bag["lifetime"] = float(entry.get("lt", 120.0))
        bag["warn"] = float(entry.get("w", 20.0))
        bag["owner"] = int(entry.get("owner", 0))
        bag["owner_name"] = str(entry.get("owner_name", "Jugador"))
        bag["ownership_left"] = float(entry.get("ot", 0.0))
        bag["share"] = bool(entry.get("share", true))
        var parts: Array = []
        for pid in entry.get("participants", []):
            parts.append(int(pid))
        bag["participants"] = parts
        if bag.get("marker", null) == null and not items.is_empty():
            bag["marker"] = _make_loot_marker(bag["pos"], str(bag["name"]))
    var orphans: Array = []
    for bag_id2 in loot_order:
        if not seen.has(bag_id2):
            orphans.append(bag_id2)
    for bag_id3 in orphans:
        _remove_bag(str(bag_id3), "sync")
    loot_changed.emit()


func clear_loot() -> void:
    for bag_id in loot_order.duplicate():
        _remove_bag(str(bag_id), "clear")



# ---------- controles ----------

func cycle_time_speed() -> String:
    speed_index = (speed_index + 1) % TIME_SPEEDS.size()
    return TIME_LABELS[speed_index]

func cycle_weather() -> String:
    var i := WEATHER_CYCLE.find(weather_mode)
    weather_mode = WEATHER_CYCLE[(i + 1) % WEATHER_CYCLE.size()]
    if weather_mode == "auto":
        weather_timer = rng.randf_range(WEATHER_MIN_SECONDS, WEATHER_MAX_SECONDS)
    elif WEATHER_NAMES.has(weather_mode):
        weather_now = weather_mode
    return weather_mode

func set_weather(w: String) -> void:
    if w == "auto" or WEATHER_NAMES.has(w):
        weather_mode = w
        if w != "auto":
            weather_now = w
            var tgt := weather_targets(w)
            cloud_amount = tgt["cloud"]
            rain_amount = tgt["rain"]
            snow_amount = tgt["snow"]
            fog_amount = tgt["fog"]
            storm_amount = tgt["storm"]

func set_time(h: float) -> void:
    hour = fposmod(h, 24.0)

func status_text() -> String:
    var hh := int(hour)
    var mm := int((hour - hh) * 60.0)
    var wname: String = WEATHER_NAMES.get(weather_now, weather_now)
    var mode := "auto" if weather_mode == "auto" else "manual"
    var tod := "dia" if hour >= 6.0 and hour < 18.0 else "noche"
    return "Dia %d · %02d:%02d (%s) · %s · %s · tiempo %s" % [day, hh, mm, tod, wname, mode, TIME_LABELS[speed_index]]
