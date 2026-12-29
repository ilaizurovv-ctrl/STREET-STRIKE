extends Node3D

const WALK_SPEED := 5.2
const LOOK_SENSITIVITY := 0.003
const DRIVE_ACCELERATION := 12.0
const DRIVE_BRAKE := 22.0
const DRIVE_MAX_SPEED := 32.0
const DRIVE_REVERSE_SPEED := 10.0
const DRIVE_STEER_RATE := 1.65
var cash := 18000
var bank_balance := 0
var loan_debt := 0
var career_xp := 0
var reputation := 0
var completed_deals := 0
var mission_stage := 0
var mission_label: Label
var career_label: Label
var parts_inventory := {"engine": 0, "body": 0, "suspension": 0, "interior": 0}
var test_drive_distance := 0.0
var test_drive_seconds := 0.0
var test_drive_active := false
var test_drive_best_speed := 0.0
var bank_panel: PanelContainer
var bank_label: Label
var selected_car: Node3D
var selected_seller: Node3D
var seller_npcs: Array[Node3D] = []
var seller_animation_time := 0.0
var driving_car: CharacterBody3D
var is_driving := false
var gear_number := 1
var gear_shift_timer := 0.0
var cockpit_camera := false
var cars: Array[Node3D] = []
var pitch := 0.0
var look_touch_id := -1
var last_touch := Vector2.ZERO
var status_label: Label
var money_label: Label
var info_label: Label
var camera: Camera3D
var player: CharacterBody3D
var touch_move := Vector2.ZERO
var move_touch_id := -1
var speed_value_label: Label
var radar_control: Control
var joystick_control: Control
var phone_panel: PanelContainer
var phone_screen_label: Label
var phone_hand: Node3D
var phone_open := false
var phone_tween: Tween
var phone_button: Button
var fuel_value_label: Label
var driving_save_timer := 0.0
const FUEL_TANK_LITERS := 60.0
const FUEL_PRICE_PER_LITER := 2.5
var fuel_station_position := Vector3(-20, 0, 10)

func _ready() -> void:
    _ensure_drive_input_actions()
    _build_world()
    _build_player()
    _build_hud()
    _spawn_car("VAZ 2114", Vector3(-5, 0, -4), Color(0.72, 0.08, 0.06), 7200, 68)
    _spawn_car("BMW E46", Vector3(0, 0, -4), Color(0.10, 0.22, 0.48), 14500, 82)
    _spawn_car("Mercedes W124", Vector3(5, 0, -4), Color(0.65, 0.66, 0.68), 11900, 54)
    _spawn_car("LADA Priora", Vector3(-5, 0, 4), Color(0.12, 0.12, 0.13), 9800, 91)
    _spawn_car("BMW E39", Vector3(0, 0, 4), Color(0.12, 0.32, 0.20), 16800, 76)
    _spawn_car("Audi 100", Vector3(5, 0, 4), Color(0.52, 0.12, 0.08), 8900, 43)
    _load_game()
    _update_hud()
    status_label.text = "Добро пожаловать на авторынок. Подойди к машине и осмотри её."

func _manual_save_game() -> void:
    _save_game()
    _say("Прогресс сохранён.")


func _save_game() -> void:
    var config := ConfigFile.new()
    config.set_value("player", "cash", cash)
    config.set_value("player", "bank_balance", bank_balance)
    config.set_value("player", "loan_debt", loan_debt)
    config.set_value("career", "xp", career_xp)
    config.set_value("career", "reputation", reputation)
    config.set_value("career", "completed_deals", completed_deals)
    config.set_value("career", "mission_stage", mission_stage)
    config.set_value("player", "parts_inventory", parts_inventory)
    for car_index in range(cars.size()):
        var car := cars[car_index]
        if not is_instance_valid(car):
            continue
        var state := {
            "owned": bool(car.get_meta("owned", false)),
            "buy_price": int(car.get_meta("buy_price", 0)),
            "engine": int(car.get_meta("engine", 100)),
            "body": int(car.get_meta("body", 100)),
            "suspension": int(car.get_meta("suspension", 100)),
            "interior": int(car.get_meta("interior", 100)),
            "condition": int(car.get_meta("condition", 100)),
            "discount": int(car.get_meta("discount", 0)),
            "fuel": float(car.get_meta("fuel", FUEL_TANK_LITERS)),
            "mileage": int(car.get_meta("mileage", 0)),
            "mileage_fraction": float(car.get_meta("mileage_fraction", 0.0))
        }
        config.set_value("cars", str(car.get_meta("car_name")), state)
    var error := config.save("user://street_strike_save.cfg")
    if error != OK:
        push_warning("Could not save STREET STRIKE progress. Error: %s" % error)


func _load_game() -> void:
    var config := ConfigFile.new()
    var error := config.load("user://street_strike_save.cfg")
    if error != OK:
        return
    cash = int(config.get_value("player", "cash", cash))
    bank_balance = int(config.get_value("player", "bank_balance", bank_balance))
    loan_debt = int(config.get_value("player", "loan_debt", loan_debt))
    career_xp = int(config.get_value("career", "xp", career_xp))
    reputation = int(config.get_value("career", "reputation", reputation))
    completed_deals = int(config.get_value("career", "completed_deals", completed_deals))
    mission_stage = int(config.get_value("career", "mission_stage", mission_stage))
    var saved_parts: Variant = config.get_value("player", "parts_inventory", parts_inventory)
    if saved_parts is Dictionary:
        parts_inventory = saved_parts
    for car in cars:
        if not is_instance_valid(car):
            continue
        var car_name := str(car.get_meta("car_name"))
        var state: Variant = config.get_value("cars", car_name, {})
        if not state is Dictionary:
            continue
        for key in ["owned", "buy_price", "engine", "body", "suspension", "interior", "condition", "discount", "fuel", "mileage", "mileage_fraction"]:
            if state.has(key):
                car.set_meta(key, state[key])


func _build_world() -> void:
    var env := WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_SKY
    environment.sky = Sky.new()
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.78, 0.82, 0.90)
    environment.ambient_light_energy = 0.8
    env.environment = environment
    add_child(env)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -32, 0)
    sun.light_energy = 1.4
    sun.shadow_enabled = true
    add_child(sun)

    # Open-air used-car market: asphalt lot, marked parking bays and perimeter fencing.
    _box(self, Vector3(0, -0.3, 0), Vector3(64, 0.5, 58), Color(0.17, 0.18, 0.19))
    var floor_body := StaticBody3D.new()
    floor_body.position = Vector3(0, -0.3, 0)
    var floor_collision := CollisionShape3D.new()
    var floor_shape := BoxShape3D.new()
    floor_shape.size = Vector3(64, 0.5, 58)
    floor_collision.shape = floor_shape
    floor_body.add_child(floor_collision)
    add_child(floor_body)

    # Main access road and parking bay markings.
    _box(self, Vector3(0, 0.012, 17), Vector3(58, 0.025, 7), Color(0.11, 0.12, 0.13))
    for x in range(-27, 29, 6):
        _box(self, Vector3(x, 0.025, 17), Vector3(2.5, 0.025, 0.12), Color(0.88, 0.82, 0.58))
    for x in [-12, -6, 0, 6, 12]:
        for z in [-9, -1, 7]:
            _box(self, Vector3(x, 0.018, z), Vector3(0.08, 0.025, 5.2), Color(0.86, 0.82, 0.67))

    # Low perimeter fence, entrance posts and market signage.
    for x in range(-30, 31, 5):
        _box(self, Vector3(x, 1.0, -27), Vector3(0.18, 2.0, 0.18), Color(0.30, 0.32, 0.33))
        _box(self, Vector3(x, 1.0, 27), Vector3(0.18, 2.0, 0.18), Color(0.30, 0.32, 0.33))
    _box(self, Vector3(0, 1.75, -27), Vector3(60, 0.16, 0.16), Color(0.30, 0.32, 0.33))
    _box(self, Vector3(0, 1.75, 27), Vector3(60, 0.16, 0.16), Color(0.30, 0.32, 0.33))
    _box(self, Vector3(-29, 1.0, 0), Vector3(0.18, 2.0, 54), Color(0.30, 0.32, 0.33))
    _box(self, Vector3(29, 1.0, 0), Vector3(0.18, 2.0, 54), Color(0.30, 0.32, 0.33))

    var market_sign := Label3D.new()
    market_sign.text = "АВТОРЫНОК • АВТО С ПРОБЕГОМ"
    market_sign.font_size = 64
    market_sign.position = Vector3(0, 4.2, -26.5)
    market_sign.modulate = Color(1.0, 0.88, 0.52)
    add_child(market_sign)

    # Seller canopies and small trade kiosks along the market edge.
    for x in [-19, -10, 0, 10, 19]:
        _box(self, Vector3(x, 2.7, -18), Vector3(4.5, 0.18, 3.5), Color(0.48, 0.12, 0.10) if int(x) % 2 == 0 else Color(0.12, 0.25, 0.42))
        for dx in [-2.0, 2.0]:
            for dz in [-1.4, 1.4]:
                _box(self, Vector3(x + dx, 1.3, -18 + dz), Vector3(0.12, 2.6, 0.12), Color(0.72, 0.72, 0.68))
    _build_bank()
    _build_service_garage()
    _build_fuel_station()


func _build_fuel_station() -> void:
    var station := Node3D.new()
    station.name = "Fuel_Station"
    station.position = fuel_station_position
    add_child(station)
    _box(station, Vector3(0, 0.16, 0), Vector3(9.0, 0.32, 7.0), Color(0.10, 0.11, 0.12))
    _box(station, Vector3(0, 3.2, -2.6), Vector3(9.0, 0.22, 0.22), Color(0.92, 0.12, 0.06))
    _box(station, Vector3(0, 3.75, -2.6), Vector3(0.18, 1.0, 0.18), Color(0.92, 0.12, 0.06))
    var sign := Label3D.new()
    sign.text = "STREET FUEL  •  АЗС"
    sign.font_size = 58
    sign.position = Vector3(0, 4.25, -2.72)
    sign.modulate = Color(1.0, 0.9, 0.72)
    station.add_child(sign)
    for x in [-2.4, 2.4]:
        _box(station, Vector3(x, 0.9, 0), Vector3(0.72, 1.5, 0.72), Color(0.88, 0.88, 0.84))
        _box(station, Vector3(x, 1.68, 0), Vector3(0.62, 0.12, 0.62), Color(0.85, 0.08, 0.04))
        _box(station, Vector3(x, 1.05, -0.38), Vector3(0.34, 0.42, 0.035), Color(0.025, 0.035, 0.04))
        var hose := _box(station, Vector3(x + 0.42, 1.0, 0.05), Vector3(0.07, 0.72, 0.07), Color(0.025, 0.025, 0.025))
        hose.rotation.z = deg_to_rad(-18.0)

func _build_bank() -> void:
    # Fictional in-game bank branch using the requested name; no real-world affiliation implied.
    var bank := Node3D.new()
    bank.name = "Tinkoff_Bank"
    bank.position = Vector3(13, 0, -1)
    add_child(bank)
    _box(bank, Vector3(0, 2.0, 0), Vector3(10, 4.0, 7), Color(0.91, 0.91, 0.88))
    _box(bank, Vector3(0, 4.1, 0), Vector3(10.5, 0.28, 7.5), Color(0.10, 0.11, 0.12))
    _box(bank, Vector3(0, 2.0, -3.58), Vector3(9.4, 1.0, 0.12), Color(0.98, 0.73, 0.08))
    _box(bank, Vector3(-2.8, 1.45, -3.66), Vector3(2.1, 2.5, 0.12), Color(0.18, 0.28, 0.34))
    _box(bank, Vector3(2.8, 1.45, -3.66), Vector3(2.1, 2.5, 0.12), Color(0.18, 0.28, 0.34))
    _box(bank, Vector3(0, 1.35, -3.72), Vector3(1.45, 2.7, 0.16), Color(0.14, 0.18, 0.21))
    var sign := Label3D.new()
    sign.text = "TINKOFF BANK"
    sign.font_size = 96
    sign.position = Vector3(0, 3.0, -3.82)
    sign.modulate = Color(0.12, 0.12, 0.12)
    bank.add_child(sign)
    var subtitle := Label3D.new()
    subtitle.text = "БАНК • КРЕДИТЫ • СЧЁТ"
    subtitle.font_size = 36
    subtitle.position = Vector3(0, 0.35, -3.85)
    subtitle.modulate = Color(0.12, 0.12, 0.12)
    bank.add_child(subtitle)

func _box(parent: Node, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
    var mesh_instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    mesh_instance.mesh = mesh
    mesh_instance.position = pos
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.78
    if color.a < 0.999:
        material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mesh_instance.material_override = material
    parent.add_child(mesh_instance)
    return mesh_instance

func _build_player() -> void:
    player = CharacterBody3D.new()
    player.position = Vector3(0, 0.05, 11)
    add_child(player)
    var collision := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.34
    capsule.height = 1.7
    collision.shape = capsule
    collision.position.y = 0.85
    player.add_child(collision)
    camera = Camera3D.new()
    camera.position.y = 1.55
    camera.current = true
    player.add_child(camera)
    _build_phone()

func _spawn_car(car_name: String, pos: Vector3, paint: Color, price: int, condition: int) -> void:
    var car := CharacterBody3D.new()
    car.name = car_name.replace(" ", "_")
    car.position = pos
    car.set_meta("car_name", car_name)
    car.set_meta("price", price)
    car.set_meta("year", 2005 + int(price % 16))
    car.set_meta("mileage", 65000 + int(price % 11) * 12500)
    car.set_meta("seller", ["Алексей", "Дмитрий", "Сергей", "Илья", "Максим", "Андрей"][cars.size() % 6])
    car.set_meta("condition", condition)
    car.set_meta("owned", false)
    car.set_meta("discount", 0)
    # Separate component wear creates meaningful inspection and repair decisions.
    car.set_meta("engine", clampi(condition + int(price % 17) - 8, 18, 100))
    car.set_meta("body", clampi(condition + int(price % 23) - 11, 12, 100))
    car.set_meta("suspension", clampi(condition + int(price % 19) - 9, 15, 100))
    car.set_meta("interior", clampi(condition + int(price % 13) - 6, 20, 100))
    car.set_meta("diagnosed", false)
    car.set_meta("fuel", 18.0 + float(price % 43))
    add_child(car)
    # Vehicle collision is attached to the CharacterBody3D so it can also be driven.
    var parked_collision := CollisionShape3D.new()
    var parked_shape := BoxShape3D.new()
    parked_shape.size = Vector3(2.05, 1.25, 4.1)
    parked_collision.shape = parked_shape
    parked_collision.position.y = 0.72
    car.add_child(parked_collision)
    # Body, cabin and exterior details.
    _box(car, Vector3(0, 0.78, 0), Vector3(2.0, 0.62, 4.0), paint)
    _box(car, Vector3(0, 1.27, -0.18), Vector3(1.72, 0.62, 1.95), Color(0.12, 0.18, 0.22))
    _box(car, Vector3(0, 1.30, 0.82), Vector3(1.72, 0.12, 0.62), paint)
    var glass := Color(0.10, 0.22, 0.29, 0.88)
    var chrome := Color(0.55, 0.58, 0.59)
    var headlamp := Color(0.96, 0.91, 0.72)
    var tail_lamp := Color(0.72, 0.025, 0.018)
    _box(car, Vector3(0, 1.48, -1.12), Vector3(1.48, 0.38, 0.055), glass)
    _box(car, Vector3(0, 1.48, 0.83), Vector3(1.48, 0.38, 0.055), glass)
    for side in [-1.0, 1.0]:
        _box(car, Vector3(side * 0.875, 1.48, -0.18), Vector3(0.045, 0.36, 0.82), glass)
        _box(car, Vector3(side * 1.08, 1.2, -0.78), Vector3(0.28, 0.12, 0.22), paint)
        _box(car, Vector3(side * 1.04, 0.8, -1.95), Vector3(0.12, 0.2, 0.055), chrome)
    _box(car, Vector3(0, 0.76, -2.055), Vector3(0.75, 0.22, 0.055), chrome)
    for x in [-0.68, 0.68]:
        _box(car, Vector3(x, 0.94, -2.055), Vector3(0.38, 0.2, 0.06), headlamp)
        _box(car, Vector3(x, 0.92, 2.055), Vector3(0.38, 0.2, 0.06), tail_lamp)
    var wheel_nodes: Array[MeshInstance3D] = []
    for x in [-1.02, 1.02]:
        for z in [-1.32, 1.32]:
            var wheel := MeshInstance3D.new()
            wheel.name = "Wheel_Front_Left" if x < 0 and z < 0 else "Wheel_Front_Right" if x > 0 and z < 0 else "Wheel_Rear_Left" if x < 0 else "Wheel_Rear_Right"
            var cylinder := CylinderMesh.new()
            cylinder.top_radius = 0.39
            cylinder.bottom_radius = 0.39
            cylinder.height = 0.22
            wheel.mesh = cylinder
            wheel.position = Vector3(x, 0.42, z)
            wheel.rotation.z = PI / 2
            var rubber := StandardMaterial3D.new()
            rubber.albedo_color = Color(0.025, 0.025, 0.028)
            wheel.material_override = rubber
            car.add_child(wheel)
            wheel.set_meta("base_rotation", wheel.rotation)
            wheel_nodes.append(wheel)
    car.set_meta("wheel_nodes", wheel_nodes)
    car.set_meta("wheel_spin", 0.0)
    car.set_meta("steering_angle", 0.0)
    _box(car, Vector3(0, 0.8, -2.02), Vector3(1.65, 0.22, 0.06), Color(0.85, 0.82, 0.72))
    _box(car, Vector3(0, 0.8, 2.02), Vector3(1.65, 0.22, 0.06), Color(0.72, 0.04, 0.03))
    _build_openable_panels(car, paint)
    _build_engine_bay(car)
    _build_trunk_detail(car)
    _build_car_cockpit(car)
    _attach_imported_vehicle_model(car)
    var listing := Label3D.new()
    listing.text = "%s\\n%d г. • %d тыс. км\\nПродавец: %s\\n$%d" % [car_name, int(car.get_meta("year")), int(car.get_meta("mileage")) / 1000, car.get_meta("seller"), price]
    listing.font_size = 34
    listing.position = Vector3(0, 3.0, 0)
    listing.modulate = Color(1.0, 0.94, 0.76)
    listing.outline_size = 8
    car.add_child(listing)
    car.set_meta("listing_label", listing)
    cars.append(car)
    _spawn_seller_npc(car)


func _attach_imported_vehicle_model(car: CharacterBody3D) -> void:
    # The first listing uses the licensed detailed GLB once the asset workflow
    # has placed it in the project. Other listings keep the procedural fallback.
    if cars.size() != 0:
        return
    var model_path := "res://assets/vehicles/spectral_gt_rs_game_ready.glb"
    if not ResourceLoader.exists(model_path):
        return
    var packed := load(model_path) as PackedScene
    if packed == null:
        push_warning("Imported vehicle GLB could not be loaded: " + model_path)
        return
    var imported := packed.instantiate() as Node3D
    if imported == null:
        push_warning("Imported vehicle root is not Node3D: " + model_path)
        return
    # Source model faces +X; rotate it to match the project's -Z forward axis.
    imported.rotation.y = PI * 0.5
    imported.position = Vector3.ZERO
    imported.scale = Vector3.ONE
    imported.name = "Imported_Spectral_GT_RS"
    # Remove the greybox meshes and mannequin; keep collision and listing label.
    for child in car.get_children():
        if child is CollisionShape3D:
            continue
        if child is MeshInstance3D or child.name == "Driver_Rig" or child.name.begins_with("Door_Hinge") or child.name == "Hood_Hinge" or child.name == "Trunk_Hinge" or child.name == "Engine_Bay_Detail" or child.name == "Trunk_Compartment":
            car.remove_child(child)
            child.queue_free()
    car.add_child(imported)
    var imported_wheels: Array[Node3D] = []
    var imported_steering_wheel: Node3D
    _collect_imported_vehicle_parts(imported, imported_wheels)
    for node in imported_wheels:
        if node.name.to_lower().contains("steering"):
            imported_steering_wheel = node
    car.set_meta("wheel_nodes", imported_wheels)
    car.set_meta("steering_wheel_node", imported_steering_wheel)
    car.set_meta("imported_vehicle_model", true)
    car.set_meta("vehicle_model_path", model_path)


func _collect_imported_vehicle_parts(node: Node, wheels: Array[Node3D]) -> void:
    for child in node.get_children():
        var lower_name := child.name.to_lower()
        if child is Node3D and (lower_name.contains("wheel") or lower_name.contains("tire")):
            var part := child as Node3D
            part.set_meta("base_rotation", part.rotation)
            if lower_name.contains("steering"):
                wheels.append(part)
            else:
                wheels.append(part)
        _collect_imported_vehicle_parts(child, wheels)


func _build_openable_panels(car: CharacterBody3D, paint: Color) -> void:
    var panels: Array[Node3D] = []
    # Hinged side doors: local Z is the car's length, X is its width.
    for side in [-1.0, 1.0]:
        for offset in [-0.62, 0.62]:
            var hinge := Node3D.new()
            hinge.name = "Door_Hinge_Left" if side < 0 and offset < 0 else "Door_Hinge_Right" if side > 0 and offset < 0 else "Door_Hinge_Left_Rear" if side < 0 else "Door_Hinge_Right_Rear"
            hinge.position = Vector3(side * 0.96, 0.82, offset)
            car.add_child(hinge)
            var door := _box(hinge, Vector3(side * 0.035, 0.0, 0.0), Vector3(0.09, 0.55, 1.08), paint)
            door.name = "Door_Panel"
            _box(hinge, Vector3(side * 0.085, 0.13, 0.0), Vector3(0.025, 0.045, 0.22), Color(0.16, 0.17, 0.18))
            panels.append(hinge)
    var hood_hinge := Node3D.new()
    hood_hinge.name = "Hood_Hinge"
    hood_hinge.position = Vector3(0.0, 1.02, -1.82)
    car.add_child(hood_hinge)
    _box(hood_hinge, Vector3(0.0, 0.0, 0.38), Vector3(1.82, 0.09, 0.88), paint)
    panels.append(hood_hinge)
    var trunk_hinge := Node3D.new()
    trunk_hinge.name = "Trunk_Hinge"
    trunk_hinge.position = Vector3(0.0, 1.02, 1.82)
    car.add_child(trunk_hinge)
    _box(trunk_hinge, Vector3(0.0, 0.0, -0.34), Vector3(1.78, 0.09, 0.78), paint)
    panels.append(trunk_hinge)
    car.set_meta("openable_panels", panels)
    car.set_meta("panels_open", false)


func _toggle_inspection_panels() -> void:
    var target: Node3D
    if is_instance_valid(selected_car):
        target = selected_car
    elif is_instance_valid(driving_car):
        target = driving_car
    else:
        _say("Подойдите ближе к автомобилю, чтобы осмотреть кузов.")
        return
    if bool(target.get_meta("imported_vehicle_model", false)):
        _say("У импортированной модели панели пока не привязаны к проверенным точкам петель.")
        return
    var opening := not bool(target.get_meta("panels_open", false))
    target.set_meta("panels_open", opening)
    var panels: Array = target.get_meta("openable_panels", [])
    for panel_index in range(panels.size()):
        var hinge := panels[panel_index] as Node3D
        if not is_instance_valid(hinge):
            continue
        var angle := 0.0
        if opening:
            if hinge.name.begins_with("Door"):
                angle = deg_to_rad(58.0) * (1.0 if hinge.position.x > 0.0 else -1.0)
            elif hinge.name == "Hood_Hinge":
                angle = deg_to_rad(-52.0)
            elif hinge.name == "Trunk_Hinge":
                angle = deg_to_rad(48.0)
        var tween := create_tween()
        tween.set_trans(Tween.TRANS_CUBIC)
        tween.set_ease(Tween.EASE_OUT if opening else Tween.EASE_IN_OUT)
        tween.tween_property(hinge, "rotation:y" if hinge.name.begins_with("Door") else "rotation:x", angle, 0.38)
    _say("Двери, капот и багажник открыты." if opening else "Панели кузова закрыты.")


func _build_engine_bay(car: Node3D) -> void:
    var bay := Node3D.new()
    bay.name = "Engine_Bay_Detail"
    bay.position = Vector3(0.0, 0.94, -1.38)
    car.add_child(bay)
    _box(bay, Vector3(0.0, 0.10, 0.02), Vector3(1.38, 0.25, 0.88), Color(0.075, 0.085, 0.09))
    _box(bay, Vector3(-0.34, 0.27, 0.02), Vector3(0.42, 0.24, 0.55), Color(0.12, 0.13, 0.14))
    _box(bay, Vector3(0.34, 0.25, 0.02), Vector3(0.36, 0.18, 0.44), Color(0.18, 0.19, 0.17))
    _box(bay, Vector3(0.0, 0.27, -0.25), Vector3(0.24, 0.12, 0.22), Color(0.72, 0.08, 0.04))
    _box(bay, Vector3(0.55, 0.16, -0.20), Vector3(0.18, 0.15, 0.16), Color(0.08, 0.20, 0.72))
    car.set_meta("engine_bay_node", bay)


func _build_trunk_detail(car: Node3D) -> void:
    var trunk := Node3D.new()
    trunk.name = "Trunk_Compartment"
    trunk.position = Vector3(0.0, 0.74, 1.28)
    car.add_child(trunk)
    _box(trunk, Vector3(0.0, 0.10, 0.0), Vector3(1.55, 0.08, 0.90), Color(0.055, 0.06, 0.065))
    _box(trunk, Vector3(-0.52, 0.16, 0.0), Vector3(0.16, 0.18, 0.82), Color(0.12, 0.12, 0.13))
    _box(trunk, Vector3(0.52, 0.16, 0.0), Vector3(0.16, 0.18, 0.82), Color(0.12, 0.12, 0.13))
    var spare := MeshInstance3D.new()
    var tire := TorusMesh.new()
    tire.inner_radius = 0.20
    tire.outer_radius = 0.29
    spare.mesh = tire
    spare.position = Vector3(0.0, 0.24, 0.0)
    spare.rotation.x = deg_to_rad(90)
    spare.material_override = _material(Color(0.025, 0.025, 0.028), 0.92)
    trunk.add_child(spare)
    car.set_meta("trunk_node", trunk)


func _inspect_component(component: String) -> void:
    if not is_instance_valid(selected_car):
        _say("Сначала подойди к автомобилю.")
        return
    selected_car.set_meta("diagnosed", true)
    var health := int(selected_car.get_meta(component, 0))
    var title: String = str({"engine":"ДВИГАТЕЛЬ","body":"КУЗОВ","suspension":"ПОДВЕСКА","interior":"САЛОН"}.get(component, component.to_upper()))
    var verdict := "Отличное состояние" if health >= 85 else "Рабочее состояние" if health >= 65 else "Есть заметный износ" if health >= 40 else "Критический износ — нужен ремонт"
    var details := ""
    match component:
        "engine":
            details = "Проверь мотор, охлаждение, ремни и утечки. Под капотом показана условная компоновка."
        "body":
            details = "Осмотри панели, стёкла, светотехнику и следы коррозии."
        "suspension":
            details = "Проверь амортизаторы, пружины, шарниры и геометрию колёс."
        "interior":
            details = "Оцени сиденья, приборную панель, органы управления и отделку."
    _say("%s • %d/100\n%s\n%s" % [title, health, verdict, details])


func _repair_component(component: String) -> void:
    if not is_instance_valid(selected_car) or not bool(selected_car.get_meta("owned", false)):
        _say("Для ремонта сначала купи автомобиль.")
        return
    var health := int(selected_car.get_meta(component, 100))
    if health >= 100:
        _say("Этот узел уже в идеальном состоянии.")
        return
    var rate: int = int({"engine":85, "body":42, "suspension":58, "interior":24}.get(component, 50))
    var cost := (100 - health) * int(rate)
    if cash < cost:
        _say("Для ремонта узла нужно $%d. Доступно $%d." % [cost, cash])
        return
    cash -= cost
    selected_car.set_meta(component, 100)
    _career_event("repair")
    var average := (int(selected_car.get_meta("engine")) + int(selected_car.get_meta("body")) + int(selected_car.get_meta("suspension")) + int(selected_car.get_meta("interior"))) / 4
    selected_car.set_meta("condition", average)
    _save_game()
    _say("Узел восстановлен: %s. Стоимость $%d." % [component.to_upper(), cost])
    _update_hud()


func _build_service_garage() -> void:
    var garage := Node3D.new()
    garage.name = "Street_Strike_Service_Center"
    garage.position = Vector3(20.0, 0.0, 9.0)
    add_child(garage)
    _box(garage, Vector3(0, 0.16, 0), Vector3(13.0, 0.32, 10.0), Color(0.10, 0.11, 0.12))
    _box(garage, Vector3(0, 3.2, -4.7), Vector3(13.0, 6.4, 0.22), Color(0.16, 0.17, 0.18))
    _box(garage, Vector3(-6.3, 3.2, 0), Vector3(0.22, 6.4, 9.5), Color(0.16, 0.17, 0.18))
    _box(garage, Vector3(6.3, 3.2, 0), Vector3(0.22, 6.4, 9.5), Color(0.16, 0.17, 0.18))
    _box(garage, Vector3(0, 6.45, 0), Vector3(13.0, 0.22, 10.0), Color(0.06, 0.07, 0.08))
    _box(garage, Vector3(0, 4.7, -4.55), Vector3(8.5, 0.5, 0.12), Color(0.96, 0.70, 0.10))
    var sign := Label3D.new()
    sign.text = "STREET STRIKE • SERVICE"
    sign.font_size = 56
    sign.position = Vector3(0, 5.2, -4.42)
    sign.modulate = Color(1.0, 0.82, 0.30)
    garage.add_child(sign)
    # A visible two-post service lift and work lights.
    for x in [-2.4, 2.4]:
        _box(garage, Vector3(x, 1.65, 0), Vector3(0.22, 3.3, 0.22), Color(0.92, 0.68, 0.08))
        _box(garage, Vector3(x * 0.62, 0.55, 0), Vector3(1.35, 0.16, 0.42), Color(0.20, 0.22, 0.23))
    _box(garage, Vector3(0, 3.5, 0), Vector3(5.4, 0.14, 0.22), Color(0.72, 0.73, 0.72))
    var counter := _box(garage, Vector3(-4.2, 1.0, -2.6), Vector3(2.2, 1.8, 0.8), Color(0.11, 0.14, 0.16))
    counter.name = "Parts_Counter"


func _at_service_center() -> bool:
    if is_driving and is_instance_valid(driving_car):
        return driving_car.global_position.distance_to(Vector3(20.0, 0.0, 9.0)) < 9.0
    return is_instance_valid(player) and player.global_position.distance_to(Vector3(20.0, 0.0, 9.0)) < 9.0


func _service_target() -> Node3D:
    if is_driving and is_instance_valid(driving_car):
        return driving_car
    return selected_car if is_instance_valid(selected_car) else null


func _buy_service_part(component: String) -> void:
    if not _at_service_center():
        _say("Запчасти продаются только в сервисном центре STREET STRIKE.")
        return
    var prices := {"engine": 1450, "body": 900, "suspension": 1100, "interior": 650}
    var part_price := int(prices.get(component, 1000))
    if cash < part_price:
        _say("Не хватает денег на запчасть. Цена $%d, наличные $%d." % [part_price, cash])
        return
    cash -= part_price
    parts_inventory[component] = int(parts_inventory.get(component, 0)) + 1
    _save_game()
    _say("Куплена запчасть «%s». На складе: %d шт." % [component.to_upper(), parts_inventory[component]])
    _update_hud()


func _install_service_part(component: String) -> void:
    if not _at_service_center():
        _say("Установка запчастей доступна только в сервисном центре.")
        return
    var target := _service_target()
    if not is_instance_valid(target) or not bool(target.get_meta("owned", false)):
        _say("Для установки выбери свой автомобиль и загони его в сервис.")
        return
    if target.global_position.distance_to(Vector3(20.0, 0.0, 9.0)) > 8.0:
        _say("Автомобиль должен находиться на площадке сервисного центра.")
        return
    if int(parts_inventory.get(component, 0)) <= 0:
        _say("На складе нет этой детали. Сначала купи её в магазине запчастей.")
        return
    var health := int(target.get_meta(component, 100))
    if health >= 100:
        _say("Узел уже исправен. Не трать новую деталь.")
        return
    parts_inventory[component] = int(parts_inventory[component]) - 1
    target.set_meta(component, 100)
    var average := (int(target.get_meta("engine")) + int(target.get_meta("body")) + int(target.get_meta("suspension")) + int(target.get_meta("interior"))) / 4
    target.set_meta("condition", average)
    _save_game()
    _say("Запчасть установлена: %s восстановлен до 100%%." % component.to_upper())
    _update_hud()


func _start_test_drive() -> void:
    if not is_instance_valid(selected_car) or not bool(selected_car.get_meta("owned", false)):
        _say("Для тест-драйва сначала выбери собственный автомобиль.")
        return
    if is_driving:
        _say("Тест-драйв уже начат. Проедься и выйди из автомобиля для отчёта.")
        return
    if player.global_position.distance_to(selected_car.global_position) > 3.2:
        _say("Подойди к водительской двери.")
        return
    test_drive_distance = 0.0
    test_drive_seconds = 0.0
    test_drive_best_speed = 0.0
    test_drive_active = true
    _toggle_vehicle()
    _say("ТЕСТ-ДРАЙВ НАЧАТ. Проверь разгон, торможение и управляемость. Для отчёта выйди из машины.")


func _finish_test_drive() -> void:
    if not test_drive_active:
        return
    test_drive_active = false
    var score := clampi(int(test_drive_distance * 2.0 + minf(test_drive_best_speed, 100.0) * 0.35 + minf(test_drive_seconds, 120.0) * 0.25), 0, 100)
    if is_instance_valid(selected_car):
        selected_car.set_meta("test_drive_score", score)
    _say("ТЕСТ-ДРАЙВ ЗАВЕРШЁН\nДистанция: %.0f м • Время: %.0f с • Макс. скорость: %.0f км/ч\nОценка поездки: %d/100." % [test_drive_distance, test_drive_seconds, test_drive_best_speed, score])


func _build_car_cockpit(car: Node3D) -> void:
    # Detailed procedural cabin: seats, dashboard, center console, wheel and pedals.
    var cabin_dark := Color(0.055, 0.065, 0.072)
    var leather := Color(0.12, 0.105, 0.09)
    var trim := Color(0.30, 0.31, 0.30)
    _box(car, Vector3(0, 0.99, -0.12), Vector3(1.62, 0.12, 1.9), cabin_dark)
    _box(car, Vector3(0, 1.18, -0.88), Vector3(1.72, 0.34, 0.22), cabin_dark)
    _box(car, Vector3(0, 1.25, -0.68), Vector3(1.65, 0.08, 0.42), trim)
    _box(car, Vector3(0, 1.16, 0.32), Vector3(0.36, 0.28, 1.25), cabin_dark)
    # Front bucket seats and headrests.
    for x in [-0.55, 0.55]:
        _box(car, Vector3(x, 1.12, 0.30), Vector3(0.48, 0.18, 0.62), leather)
        _box(car, Vector3(x, 1.48, 0.55), Vector3(0.48, 0.72, 0.20), leather)
        _box(car, Vector3(x, 1.91, 0.56), Vector3(0.34, 0.24, 0.16), leather)
    # Dashboard instruments and center infotainment.
    _box(car, Vector3(-0.48, 1.39, -0.82), Vector3(0.56, 0.28, 0.10), Color(0.018, 0.022, 0.025))
    _box(car, Vector3(-0.48, 1.40, -0.755), Vector3(0.42, 0.16, 0.018), Color(0.10, 0.22, 0.18))
    _box(car, Vector3(0.02, 1.40, -0.78), Vector3(0.34, 0.26, 0.10), Color(0.035, 0.04, 0.045))
    _box(car, Vector3(0.02, 1.41, -0.72), Vector3(0.22, 0.12, 0.018), Color(0.10, 0.25, 0.32))
    for i in range(3):
        _box(car, Vector3(0.02 + i * 0.12, 1.20, -0.76), Vector3(0.055, 0.045, 0.04), Color(0.65, 0.62, 0.52))
    # Steering column and steering wheel (left-hand-drive layout).
    _segment(car, Vector3(-0.55, 1.42, -0.72), Vector3(-0.55, 1.48, -0.48), 0.045, trim)
    var wheel := MeshInstance3D.new()
    var torus := TorusMesh.new()
    torus.inner_radius = 0.025
    torus.outer_radius = 0.055
    wheel.name = "Steering_Wheel"
    wheel.mesh = torus
    wheel.position = Vector3(-0.55, 1.50, -0.42)
    wheel.rotation.x = deg_to_rad(90)
    wheel.scale = Vector3(3.0, 3.0, 1.0)
    wheel.material_override = _material(Color(0.025, 0.028, 0.03), 0.55)
    car.add_child(wheel)
    car.set_meta("steering_wheel_node", wheel)
    _box(car, Vector3(-0.55, 1.50, -0.42), Vector3(0.13, 0.13, 0.055), Color(0.08, 0.09, 0.10))
    # Gear lever, boot and three pedals in the footwell.
    _box(car, Vector3(0.02, 1.08, -0.05), Vector3(0.30, 0.10, 0.48), cabin_dark)
    _segment(car, Vector3(0.02, 1.12, -0.18), Vector3(0.02, 1.37, -0.18), 0.025, trim)
    var knob := MeshInstance3D.new()
    var knob_mesh := SphereMesh.new()
    knob_mesh.radius = 0.065
    knob_mesh.height = 0.13
    knob.mesh = knob_mesh
    knob.position = Vector3(0.02, 1.39, -0.18)
    knob.material_override = _material(Color(0.08, 0.08, 0.075), 0.35)
    car.add_child(knob)
    for i in range(3):
        _box(car, Vector3(-0.55 + i * 0.28, 0.99, -0.82), Vector3(0.10, 0.045, 0.12), Color(0.38, 0.39, 0.38))
    # Driver mannequin: visible through glass, hands placed on the steering wheel.
    var driver := Node3D.new()
    driver.name = "Driver_Rig"
    driver.set_meta("gear_arm", null)
    driver.set_meta("gear_timer", 0.0)
    driver.set_meta("gear_number", 1)
    car.add_child(driver)
    _box(driver, Vector3(-0.55, 1.52, 0.10), Vector3(0.43, 0.58, 0.28), Color(0.08, 0.12, 0.17))
    _box(driver, Vector3(-0.55, 1.91, 0.02), Vector3(0.25, 0.28, 0.24), Color(0.70, 0.49, 0.36))
    _box(driver, Vector3(-0.55, 1.75, -0.01), Vector3(0.24, 0.08, 0.24), Color(0.10, 0.10, 0.11))
    # Left arm and right arm reach the rim at approximately 10 and 2 o'clock.
    _segment(driver, Vector3(-0.72, 1.69, -0.02), Vector3(-0.82, 1.60, -0.25), 0.075, Color(0.08, 0.12, 0.17))
    _segment(driver, Vector3(-0.82, 1.60, -0.25), Vector3(-0.70, 1.54, -0.42), 0.06, Color(0.70, 0.49, 0.36))
    _segment(driver, Vector3(-0.38, 1.69, -0.02), Vector3(-0.28, 1.60, -0.25), 0.075, Color(0.08, 0.12, 0.17))
    var gear_arm := _segment(driver, Vector3(-0.28, 1.60, -0.25), Vector3(-0.42, 1.47, -0.40), 0.06, Color(0.70, 0.49, 0.36))
    driver.set_meta("gear_arm_node", gear_arm)
    # Legs extend forward to the pedals; feet are separately articulated.
    _segment(driver, Vector3(-0.67, 1.35, 0.22), Vector3(-0.65, 1.08, -0.38), 0.12, Color(0.07, 0.09, 0.12))
    _segment(driver, Vector3(-0.65, 1.08, -0.38), Vector3(-0.62, 1.00, -0.72), 0.075, Color(0.035, 0.04, 0.045))
    _segment(driver, Vector3(-0.42, 1.35, 0.22), Vector3(-0.39, 1.08, -0.38), 0.12, Color(0.07, 0.09, 0.12))
    var right_foot := _segment(driver, Vector3(-0.39, 1.08, -0.38), Vector3(-0.34, 1.00, -0.72), 0.075, Color(0.035, 0.04, 0.045))
    driver.set_meta("right_foot_node", right_foot)

func _material(color: Color, roughness: float) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = roughness
    return mat

func _segment(parent: Node, a: Vector3, b: Vector3, radius: float, color: Color) -> MeshInstance3D:
    var limb := MeshInstance3D.new()
    var cylinder := CylinderMesh.new()
    cylinder.top_radius = radius
    cylinder.bottom_radius = radius
    cylinder.height = 1.0
    limb.mesh = cylinder
    limb.position = (a + b) * 0.5
    limb.scale.y = a.distance_to(b)
    limb.quaternion = Quaternion(Vector3.UP, (b - a).normalized())
    limb.material_override = _material(color, 0.82)
    parent.add_child(limb)
    return limb

func _animate_driver(delta: float, speed: float, steer: float, throttle: float, brake: float) -> void:
    if not is_instance_valid(driving_car):
        return
    var driver := driving_car.get_node_or_null("Driver_Rig")
    if driver == null:
        return
    var desired_gear := 1
    if speed < -0.5:
        desired_gear = -1
    elif absf(speed) > 1.0:
        desired_gear = clampi(1 + int(absf(speed) / 7.0), 1, 5)
    var arm := driver.get_meta("gear_arm_node") as MeshInstance3D
    var foot := driver.get_meta("right_foot_node") as MeshInstance3D
    if desired_gear != int(driver.get_meta("gear_number")):
        driver.set_meta("gear_number", desired_gear)
        driver.set_meta("gear_timer", 0.42)
    var shift_time := maxf(0.0, float(driver.get_meta("gear_timer")) - delta)
    driver.set_meta("gear_timer", shift_time)
    if is_instance_valid(arm):
        var start := Vector3(-0.28, 1.60, -0.25)
        var wheel_hand := Vector3(-0.42, 1.47, -0.40)
        var gear_hand := Vector3(-0.02, 1.37, -0.18)
        var blend := 1.0 - clampf(shift_time / 0.42, 0.0, 1.0)
        var target := wheel_hand.lerp(gear_hand, sin(blend * PI))
        _place_segment(arm, start, target)
    if is_instance_valid(foot):
        var pedal_motion := -0.08 * maxf(throttle, brake)
        _place_segment(foot, Vector3(-0.39, 1.08, -0.38), Vector3(-0.34, 1.00 + pedal_motion, -0.72))

func _place_segment(limb: MeshInstance3D, a: Vector3, b: Vector3) -> void:
    limb.position = (a + b) * 0.5
    limb.scale.y = a.distance_to(b)
    limb.quaternion = Basis(Vector3.UP, (b - a).normalized()).get_rotation_quaternion()

func _physics_process(delta: float) -> void:
    if not is_instance_valid(player):
        return
    _animate_sellers(delta)
    if is_driving:
        if phone_open and is_instance_valid(driving_car):
            driving_car.velocity = Vector3.ZERO
        else:
            _update_vehicle_drive(delta)
        if is_instance_valid(speed_value_label) and is_instance_valid(driving_car):
            speed_value_label.text = str(int(driving_car.velocity.length() * 3.6))
        if is_instance_valid(radar_control):
            radar_control.queue_redraw()
        return
    if phone_open:
        player.velocity = Vector3.ZERO
        return
    var forward := Input.get_action_strength("move_forward") - Input.get_action_strength("move_back")
    var strafe := Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
    var local_input := (Vector2(strafe, -forward) + touch_move).limit_length(1.0)
    var direction := (player.global_transform.basis * Vector3(local_input.x, 0, local_input.y)).normalized()
    player.velocity.x = direction.x * WALK_SPEED
    player.velocity.z = direction.z * WALK_SPEED
    player.velocity.y -= 22.0 * delta
    player.move_and_slide()
    if is_instance_valid(speed_value_label):
        speed_value_label.text = str(int(Vector2(player.velocity.x, player.velocity.z).length() * 3.6))
    if is_instance_valid(radar_control):
        radar_control.queue_redraw()
    if is_instance_valid(joystick_control):
        joystick_control.queue_redraw()
    _find_nearest_car()


func _ensure_drive_input_actions() -> void:
    for action in ["drive_throttle", "drive_brake", "drive_left", "drive_right"]:
        if not InputMap.has_action(action):
            InputMap.add_action(action)
    var key_map := {
        "drive_throttle": KEY_W,
        "drive_brake": KEY_S,
        "drive_left": KEY_A,
        "drive_right": KEY_D
    }
    for action in key_map:
        var event := InputEventKey.new()
        event.physical_keycode = key_map[action]
        InputMap.action_add_event(action, event)

func _toggle_vehicle() -> void:
    if phone_open:
        _toggle_phone()
    if is_driving:
        _exit_vehicle()
        return
    if not is_instance_valid(selected_car):
        _say("Подойди вплотную к автомобилю, чтобы сесть за руль.")
        return
    if player.global_position.distance_to(selected_car.global_position) > 3.2:
        _say("Подойди ближе к водительской двери.")
        return
    driving_car = selected_car as CharacterBody3D
    if not is_instance_valid(driving_car):
        _say("Этот автомобиль пока нельзя вести.")
        return
    is_driving = true
    player.velocity = Vector3.ZERO
    player.visible = false
    player.set_collision_layer(0)
    player.set_collision_mask(0)
    camera.get_parent().remove_child(camera)
    driving_car.add_child(camera)
    cockpit_camera = false
    _apply_drive_camera()
    gear_number = 1
    gear_shift_timer = 0.0
    _say("Ты за рулём %s. W/ГАЗ — ехать, S/ТОРМОЗ — тормоз и задний ход, A/D — поворот. Нажми СЕСТЬ / ВЫЙТИ, чтобы выйти." % driving_car.get_meta("car_name"))


func _toggle_drive_camera() -> void:
    if phone_open:
        _toggle_phone()
    if not is_driving:
        _say("Сначала сядь в автомобиль.")
        return
    cockpit_camera = not cockpit_camera
    _apply_drive_camera()

func _apply_drive_camera() -> void:
    if not is_instance_valid(camera) or not is_instance_valid(driving_car):
        return
    if cockpit_camera:
        camera.position = Vector3(-0.55, 1.68, 0.12)
        camera.rotation = Vector3(deg_to_rad(-2), 0, 0)
        _say("Камера: вид из салона. Руки на руле и переключение передач видны перед тобой.")
    else:
        camera.position = Vector3(0, 2.35, 6.6)
        camera.rotation = Vector3(deg_to_rad(-12), 0, 0)
        _say("Камера: вид сзади автомобиля.")

func _exit_vehicle() -> void:
    if not is_instance_valid(driving_car):
        is_driving = false
        return
    var exit_position := driving_car.global_position + driving_car.global_transform.basis.x * 2.0
    camera.get_parent().remove_child(camera)
    player.add_child(camera)
    camera.position = Vector3(0, 1.55, 0)
    camera.rotation = Vector3(pitch, 0, 0)
    player.global_position = exit_position + Vector3.UP * 0.1
    player.velocity = Vector3.ZERO
    player.set_collision_layer(1)
    player.set_collision_mask(1)
    player.visible = true
    driving_car.velocity = Vector3.ZERO
    cockpit_camera = false
    driving_car = null
    is_driving = false
    if test_drive_active:
        _finish_test_drive()
    else:
        _say("Ты вышел из автомобиля.")

func _update_vehicle_drive(delta: float) -> void:
    if not is_instance_valid(driving_car):
        _exit_vehicle()
        return
    var throttle := Input.get_action_strength("drive_throttle")
    var brake := Input.get_action_strength("drive_brake")
    var steer := Input.get_action_strength("drive_right") - Input.get_action_strength("drive_left")
    var forward := -driving_car.global_transform.basis.z
    var current_speed := driving_car.velocity.dot(forward)
    var fuel_before := float(driving_car.get_meta("fuel", FUEL_TANK_LITERS))
    if throttle > 0.0 and fuel_before > 0.0:
        current_speed = move_toward(current_speed, DRIVE_MAX_SPEED, DRIVE_ACCELERATION * throttle * delta)
    elif throttle > 0.0 and fuel_before <= 0.0:
        current_speed = move_toward(current_speed, 0.0, DRIVE_BRAKE * delta)
    elif brake > 0.0:
        if current_speed > 1.0:
            current_speed = move_toward(current_speed, 0.0, DRIVE_BRAKE * brake * delta)
        else:
            current_speed = move_toward(current_speed, -DRIVE_REVERSE_SPEED, DRIVE_ACCELERATION * 0.55 * brake * delta)
    else:
        current_speed = move_toward(current_speed, 0.0, 3.0 * delta)
    var steering_factor := clampf(absf(current_speed) / 5.0, 0.0, 1.0)
    _animate_driver(delta, current_speed, steer, throttle, brake)
    _animate_vehicle_wheels(delta, current_speed, steer, steering_factor)
    driving_car.rotate_y(-steer * DRIVE_STEER_RATE * steering_factor * delta * signf(current_speed if absf(current_speed) > 0.1 else 1.0))
    forward = -driving_car.global_transform.basis.z
    driving_car.velocity.x = forward.x * current_speed
    driving_car.velocity.z = forward.z * current_speed
    driving_car.velocity.y -= 22.0 * delta
    driving_car.move_and_slide()
    var driven_distance := absf(current_speed) * delta
    if driven_distance > 0.0:
        car_mileage_add(driving_car, driven_distance)
    if driven_distance > 0.0 and fuel_before > 0.0:
        var fuel_used := minf(fuel_before, driven_distance * 0.00008)
        driving_car.set_meta("fuel", maxf(0.0, fuel_before - fuel_used))
        if float(driving_car.get_meta("fuel")) <= 0.01:
            _say("Топливо закончилось! Доберись до АЗС накатом или выйди из машины.")
    if is_instance_valid(fuel_value_label):
        fuel_value_label.text = "⛽ %.1f л" % float(driving_car.get_meta("fuel", FUEL_TANK_LITERS))
    driving_save_timer += delta
    if driving_save_timer >= 10.0:
        driving_save_timer = 0.0
        _save_game()
    if test_drive_active:
        test_drive_seconds += delta
        test_drive_distance += absf(current_speed) * delta
        test_drive_best_speed = maxf(test_drive_best_speed, absf(current_speed) * 3.6)

func car_mileage_add(car: Node3D, distance_meters: float) -> void:
    if not is_instance_valid(car) or distance_meters <= 0.0:
        return
    var accumulated := float(car.get_meta("mileage_fraction", 0.0)) + distance_meters
    var whole_meters := int(floor(accumulated))
    var mileage := int(car.get_meta("mileage", 0)) + whole_meters
    car.set_meta("mileage", mileage)
    car.set_meta("mileage_fraction", accumulated - float(whole_meters))
    var listing := car.get_meta("listing_label") as Label3D
    if is_instance_valid(listing):
        listing.text = "%s\\n%d г. • %d тыс. км\\nПродавец: %s\\n$%d" % [car.get_meta("car_name"), int(car.get_meta("year")), mileage / 1000, car.get_meta("seller"), int(car.get_meta("price"))]

func _refuel_vehicle() -> void:
    if not is_driving or not is_instance_valid(driving_car):
        _say("Для заправки нужно находиться за рулём автомобиля.")
        return
    if driving_car.global_position.distance_to(fuel_station_position) > 7.0:
        _say("Подъедь к колонке STREET FUEL на АЗС, чтобы заправиться.")
        return
    if driving_car.velocity.length() > 0.8:
        _say("Остановись у колонки перед заправкой.")
        return
    var current_fuel := float(driving_car.get_meta("fuel", FUEL_TANK_LITERS))
    var liters := FUEL_TANK_LITERS - current_fuel
    if liters <= 0.05:
        _say("Бак уже полный.")
        return
    var cost := ceili(liters * FUEL_PRICE_PER_LITER)
    if cash < cost:
        _say("Для полного бака нужно $%d. Не хватает $%d." % [cost, cost - cash])
        return
    cash -= cost
    driving_car.set_meta("fuel", FUEL_TANK_LITERS)
    _save_game()
    _update_hud()
    fuel_value_label.text = "⛽ %.1f л" % FUEL_TANK_LITERS
    _say("Заправлено %.1f л. Списано $%d." % [liters, cost])

func _animate_vehicle_wheels(delta: float, speed: float, steer: float, steering_factor: float) -> void:
    if not is_instance_valid(driving_car):
        return
    var wheels: Array = driving_car.get_meta("wheel_nodes", [])
    var spin := float(driving_car.get_meta("wheel_spin", 0.0)) + speed * delta / 0.39
    driving_car.set_meta("wheel_spin", spin)
    var steering := steer * 0.48 * steering_factor
    for i in range(wheels.size()):
        var wheel := wheels[i] as Node3D
        if not is_instance_valid(wheel):
            continue
        if wheel.name.to_lower().contains("steering"):
            continue
        var is_front := wheel.name.to_lower().contains("front") or wheel.name.to_lower().contains("fl") or wheel.name.to_lower().contains("fr") or (i < 2 and wheels.size() == 4)
        var base_rotation: Vector3 = wheel.get_meta("base_rotation", wheel.rotation)
        wheel.rotation = base_rotation + Vector3(spin, steering if is_front else 0.0, 0.0)
    var steering_wheel := driving_car.get_meta("steering_wheel_node") as Node3D
    if is_instance_valid(steering_wheel):
        var steering_base: Vector3 = steering_wheel.get_meta("base_rotation", steering_wheel.rotation)
        steering_wheel.rotation = steering_base + Vector3(0.0, 0.0, -steer * 0.62 * steering_factor)



func _spawn_seller_npc(car: Node3D) -> void:
    var npc := Node3D.new()
    npc.name = "Seller_" + str(car.get_meta("seller"))
    npc.position = car.position + Vector3(2.4, 0.0, 0.2)
    npc.rotation.y = deg_to_rad(-90.0)
    npc.set_meta("seller_name", str(car.get_meta("seller")))
    npc.set_meta("seller_car", car)
    npc.set_meta("talk_count", 0)
    npc.set_meta("mood", 0)
    add_child(npc)
    var suit_colors := [Color(0.12, 0.19, 0.27), Color(0.25, 0.22, 0.18), Color(0.12, 0.25, 0.21), Color(0.28, 0.15, 0.12)]
    var suit: Color = suit_colors[seller_npcs.size() % suit_colors.size()]
    _box(npc, Vector3(0, 1.05, 0), Vector3(0.58, 0.72, 0.30), suit)
    _box(npc, Vector3(0, 1.43, 0.015), Vector3(0.34, 0.12, 0.32), Color(0.86, 0.68, 0.52))
    var head := MeshInstance3D.new()
    var head_mesh := SphereMesh.new()
    head_mesh.radius = 0.17
    head_mesh.height = 0.34
    head.mesh = head_mesh
    head.position = Vector3(0, 1.78, 0)
    var skin := StandardMaterial3D.new()
    skin.albedo_color = Color(0.72, 0.52, 0.39)
    head.material_override = skin
    npc.add_child(head)
    npc.set_meta("head_node", head)
    var left_arm := _box(npc, Vector3(-0.37, 1.05, 0), Vector3(0.16, 0.62, 0.18), suit)
    left_arm.rotation.z = deg_to_rad(-9)
    var right_arm := _box(npc, Vector3(0.37, 1.05, 0), Vector3(0.16, 0.62, 0.18), suit)
    right_arm.rotation.z = deg_to_rad(9)
    npc.set_meta("left_arm", left_arm)
    npc.set_meta("right_arm", right_arm)
    _box(npc, Vector3(-0.15, 0.42, 0), Vector3(0.20, 0.72, 0.22), Color(0.10, 0.12, 0.16))
    _box(npc, Vector3(0.15, 0.42, 0), Vector3(0.20, 0.72, 0.22), Color(0.10, 0.12, 0.16))
    _box(npc, Vector3(-0.15, 0.06, -0.045), Vector3(0.25, 0.12, 0.38), Color(0.045, 0.05, 0.06))
    _box(npc, Vector3(0.15, 0.06, -0.045), Vector3(0.25, 0.12, 0.38), Color(0.045, 0.05, 0.06))
    var name_tag := Label3D.new()
    name_tag.text = str(car.get_meta("seller")) + " • ПРОДАВЕЦ"
    name_tag.font_size = 30
    name_tag.position = Vector3(0, 2.25, 0)
    name_tag.modulate = Color(1.0, 0.86, 0.48)
    npc.add_child(name_tag)
    seller_npcs.append(npc)


func _animate_sellers(delta: float) -> void:
    seller_animation_time += delta
    for seller in seller_npcs:
        if not is_instance_valid(seller):
            continue
        var phase := seller_animation_time * 1.7 + float(seller.get_instance_id() % 17)
        var head := seller.get_meta("head_node") as Node3D
        var left_arm := seller.get_meta("left_arm") as Node3D
        var right_arm := seller.get_meta("right_arm") as Node3D
        if is_instance_valid(head):
            head.rotation.y = sin(phase * 0.42) * 0.12
            head.rotation.x = sin(phase * 0.7) * 0.035
        if is_instance_valid(left_arm) and is_instance_valid(right_arm):
            var gesture := deg_to_rad(7.0) * sin(phase)
            if int(seller.get_meta("mood", 0)) == 1:
                gesture += deg_to_rad(18.0)
            left_arm.rotation.z = deg_to_rad(-9.0) - gesture
            right_arm.rotation.z = deg_to_rad(9.0) + gesture
        if is_instance_valid(player) and not is_driving:
            var to_player := player.global_position - seller.global_position
            if to_player.length() < 7.0:
                seller.rotation.y = lerp_angle(seller.rotation.y, atan2(to_player.x, to_player.z), delta * 2.2)


func _talk_to_seller() -> void:
    if not is_instance_valid(selected_seller):
        _say("Подойди к продавцу возле автомобиля, чтобы поговорить.")
        return
    var car := selected_seller.get_meta("seller_car") as Node3D
    if not is_instance_valid(car):
        _say("Продавец уже ушёл.")
        return
    if bool(car.get_meta("owned", false)):
        _say("%s: «Поздравляю с покупкой! Удачи на дороге»." % str(selected_seller.get_meta("seller_name")))
        return
    var count := int(selected_seller.get_meta("talk_count", 0)) + 1
    selected_seller.set_meta("talk_count", count)
    var seller_name := str(selected_seller.get_meta("seller_name"))
    selected_seller.set_meta("mood", 1)
    var car_name := str(car.get_meta("car_name"))
    var price := int(car.get_meta("price"))
    var condition := int(car.get_meta("condition"))
    var discount := int(car.get_meta("discount"))
    var lines := [
        "«Здравствуйте! %s продаю не первый день. Машина на ходу, сами видите»." % car_name,
        "«По технике честно расскажу: общее состояние примерно %d из 100. Осмотрите двигатель и подвеску»." % condition,
        "«Цена $%d обсуждается. Уже уступил на $%d, но просто так дальше снижать не могу»." % [price, int(price * 0.06 * discount)],
        "«Если готовы брать сегодня — нажмите ТОРГ. Но сначала внимательно проверьте кузов и мотор»."
    ]
    _say("%s: %s" % [seller_name, lines[(count - 1) % lines.size()] ])


func _find_nearest_car() -> void:
    if is_driving or phone_open:
        return
    var nearest: Node3D
    var distance := 999.0
    for car in cars:
        if not is_instance_valid(car):
            continue
        var d := player.global_position.distance_to(car.global_position)
        if d < distance:
            distance = d
            nearest = car
    selected_car = nearest if distance < 6.0 else null
    selected_seller = null
    var seller_distance := 999.0
    for seller in seller_npcs:
        if not is_instance_valid(seller):
            continue
        var seller_d := player.global_position.distance_to(seller.global_position)
        if seller_d < seller_distance:
            seller_distance = seller_d
            selected_seller = seller
    if seller_distance >= 5.0:
        selected_seller = null
    if selected_car:
        var name: String = selected_car.get_meta("car_name")
        info_label.text = "%s  •  %d м до машины" % [name, int(distance)]
        if is_instance_valid(selected_seller):
            info_label.text += "  •  Продавец: " + str(selected_seller.get_meta("seller_name"))
    else:
        info_label.text = "Подойди к автомобилю, чтобы взаимодействовать"

func _build_phone() -> void:
    # First-person phone prop and a matching animated hand, parented to the
    # camera so they remain in view both on foot and inside a vehicle.
    phone_hand = Node3D.new()
    phone_hand.name = "Phone_Hand_Prop"
    phone_hand.position = Vector3(0.52, -0.82, -0.95)
    phone_hand.rotation = Vector3(deg_to_rad(-12), deg_to_rad(-8), deg_to_rad(-18))
    camera.add_child(phone_hand)
    var sleeve := _box(phone_hand, Vector3(0.0, -0.16, 0.18), Vector3(0.24, 0.42, 0.34), Color(0.08, 0.12, 0.17))
    sleeve.name = "Phone_Hand_Sleeve"
    var palm := _box(phone_hand, Vector3(0.0, 0.08, -0.02), Vector3(0.22, 0.28, 0.16), Color(0.67, 0.46, 0.34))
    palm.name = "Phone_Hand_Palm"
    for finger_index in range(4):
        _box(phone_hand, Vector3(-0.075 + finger_index * 0.05, 0.20, -0.10), Vector3(0.038, 0.15, 0.07), Color(0.72, 0.51, 0.39))
    _box(phone_hand, Vector3(0.13, 0.09, -0.035), Vector3(0.07, 0.17, 0.07), Color(0.72, 0.51, 0.39))
    var phone_body := _box(phone_hand, Vector3(0.0, 0.28, -0.16), Vector3(0.34, 0.58, 0.045), Color(0.018, 0.021, 0.026))
    phone_body.name = "Smartphone_Body"
    _box(phone_hand, Vector3(0.0, 0.28, -0.133), Vector3(0.30, 0.53, 0.012), Color(0.035, 0.10, 0.14))
    _box(phone_hand, Vector3(0.0, 0.535, -0.124), Vector3(0.07, 0.012, 0.006), Color(0.45, 0.48, 0.50))
    phone_hand.visible = false

    # Phone screen UI: portrait layout sized for Android landscape gameplay.
    phone_panel = PanelContainer.new()
    phone_panel.name = "Smartphone_UI"
    phone_panel.set_anchors_preset(Control.PRESET_CENTER)
    phone_panel.position = Vector2(260, 620)
    phone_panel.custom_minimum_size = Vector2(310, 510)
    phone_panel.size = Vector2(310, 510)
    phone_panel.rotation = deg_to_rad(7)
    phone_panel.pivot_offset = Vector2(155, 255)
    phone_panel.visible = false
    phone_panel.add_theme_stylebox_override("panel", _hud_style(Color(0.012, 0.018, 0.025, 0.98), Color(0.93, 0.69, 0.12), 28))
    var layer := CanvasLayer.new()
    layer.name = "Phone_UI_Layer"
    layer.layer = 20
    add_child(layer)
    layer.add_child(phone_panel)
    var phone_column := VBoxContainer.new()
    phone_column.add_theme_constant_override("separation", 9)
    phone_panel.add_child(phone_column)
    var header := HBoxContainer.new()
    phone_column.add_child(header)
    var brand := Label.new()
    brand.text = "◆ STREET OS"
    brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    brand.add_theme_color_override("font_color", Color(1.0, 0.78, 0.18))
    brand.add_theme_font_size_override("font_size", 21)
    header.add_child(brand)
    var close := Button.new()
    close.text = "×"
    close.custom_minimum_size = Vector2(42, 40)
    close.pressed.connect(_toggle_phone)
    header.add_child(close)
    var clock := Label.new()
    clock.text = "CONNECTED  •  5G"
    clock.add_theme_color_override("font_color", Color(0.42, 0.83, 0.72))
    clock.add_theme_font_size_override("font_size", 11)
    phone_column.add_child(clock)
    phone_screen_label = Label.new()
    phone_screen_label.custom_minimum_size = Vector2(270, 210)
    phone_screen_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    phone_screen_label.add_theme_color_override("font_color", Color(0.91, 0.94, 0.96))
    phone_screen_label.add_theme_font_size_override("font_size", 16)
    phone_column.add_child(phone_screen_label)
    var divider := HSeparator.new()
    phone_column.add_child(divider)
    _add_button(phone_column, "АВТОРЫНОК", _phone_market)
    _add_button(phone_column, "БАНК / СЧЁТ", _phone_bank)
    _add_button(phone_column, "СЕРВИС / ЗАПЧАСТИ", _phone_service)
    _add_button(phone_column, "ЗАДАНИЯ / СТАТУС", _phone_profile)
    _add_button(phone_column, "УБРАТЬ ТЕЛЕФОН", _toggle_phone)
    _phone_profile()


func _toggle_phone() -> void:
    if not is_instance_valid(phone_panel):
        return
    phone_open = not phone_open
    if is_instance_valid(phone_tween) and phone_tween.is_running():
        phone_tween.kill()
    phone_tween = create_tween()
    phone_tween.set_trans(Tween.TRANS_BACK)
    phone_tween.set_ease(Tween.EASE_OUT if phone_open else Tween.EASE_IN)
    if phone_open:
        phone_panel.visible = true
        phone_panel.position = Vector2(260, 620)
        phone_panel.rotation = deg_to_rad(7)
        phone_hand.visible = true
        phone_hand.position = Vector3(0.52, -1.05, -0.95)
        phone_tween.tween_property(phone_panel, "position", Vector2(260, -255), 0.48)
        phone_tween.parallel().tween_property(phone_panel, "rotation", 0.0, 0.48)
        phone_tween.parallel().tween_property(phone_hand, "position", Vector3(0.48, -0.55, -0.78), 0.42)
        phone_tween.parallel().tween_property(camera, "rotation:x", minf(pitch + deg_to_rad(8), 0.35), 0.42)
        _phone_profile()
        _say("Ты достал смартфон. Нажми × или «УБРАТЬ ТЕЛЕФОН», чтобы продолжить.")
    else:
        phone_tween.tween_property(phone_panel, "position", Vector2(260, 620), 0.34)
        phone_tween.parallel().tween_property(phone_panel, "rotation", deg_to_rad(7), 0.34)
        phone_tween.parallel().tween_property(phone_hand, "position", Vector3(0.52, -1.05, -0.95), 0.34)
        phone_tween.parallel().tween_property(camera, "rotation:x", pitch, 0.34)
        phone_tween.tween_callback(func():
            phone_panel.visible = false
            phone_hand.visible = false
        )
        _say("Ты убрал смартфон.")


func _phone_market() -> void:
    if not is_instance_valid(phone_screen_label):
        return
    if is_instance_valid(selected_car):
        phone_screen_label.text = "АВТОРЫНОК\n\n%s\nЦена: $%d\nГод: %d • Пробег: %d км\nСостояние: %d/100\n\nДвигатель %d%%  •  Кузов %d%%\nПодвеска %d%%  •  Салон %d%%" % [selected_car.get_meta("car_name"), int(selected_car.get_meta("price")), int(selected_car.get_meta("year")), int(selected_car.get_meta("mileage")), int(selected_car.get_meta("condition")), int(selected_car.get_meta("engine")), int(selected_car.get_meta("body")), int(selected_car.get_meta("suspension")), int(selected_car.get_meta("interior"))]
    else:
        phone_screen_label.text = "АВТОРЫНОК\n\nРядом пока нет выбранного автомобиля. Подойди к одной из машин, чтобы увидеть объявление и состояние."
    

func _phone_bank() -> void:
    phone_screen_label.text = "ФИНАНСЫ\n\nНаличные: $%d\nБанковский счёт: $%d\nКредитный долг: $%d\n\nТелефон показывает баланс. Для операций подойди к отделению банка и открой банковский терминал." % [cash, bank_balance, loan_debt]


func _phone_service() -> void:
    phone_screen_label.text = "СЕРВИСНЫЙ СКЛАД\n\nДвигатель: %d шт.\nКузов: %d шт.\nПодвеска: %d шт.\nСалон: %d шт.\n\nПокупай и устанавливай запчасти в сервисном центре." % [int(parts_inventory.get("engine", 0)), int(parts_inventory.get("body", 0)), int(parts_inventory.get("suspension", 0)), int(parts_inventory.get("interior", 0))]


func _phone_profile() -> void:
    if not is_instance_valid(phone_screen_label):
        return
    phone_screen_label.text = "ПРОФИЛЬ И КАРЬЕРА\n\nSTREET STRIKE DEALER\nНаличные: $%d\nПродажи и сделки: %d авто на рынке\nЗапчасти на складе: %d\n\nЦель: покупай недооценённые машины, устраняй неисправности и получай прибыль." % [cash, cars.size(), int(parts_inventory.get("engine", 0)) + int(parts_inventory.get("body", 0)) + int(parts_inventory.get("suspension", 0)) + int(parts_inventory.get("interior", 0))]


func _build_hud() -> void:
    var layer := CanvasLayer.new()
    layer.name = "HUD_Layer"
    layer.layer = 10
    add_child(layer)
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    layer.add_child(root)

    # Top-left: compact minimap-style radar and player finances.
    var map_panel := PanelContainer.new()
    map_panel.position = Vector2(18, 18)
    map_panel.custom_minimum_size = Vector2(178, 178)
    map_panel.add_theme_stylebox_override("panel", _hud_style(Color(0.035, 0.055, 0.07, 0.88), Color(0.95, 0.72, 0.12), 18))
    root.add_child(map_panel)
    var map_box := VBoxContainer.new()
    map_box.add_theme_constant_override("separation", 3)
    map_panel.add_child(map_box)
    var compass := Label.new()
    compass.text = "                 N"
    compass.add_theme_color_override("font_color", Color(1.0, 0.82, 0.24))
    compass.add_theme_font_size_override("font_size", 15)
    map_box.add_child(compass)
    radar_control = Control.new()
    radar_control.custom_minimum_size = Vector2(150, 125)
    radar_control.draw.connect(func():
        var center := radar_control.size * 0.5
        radar_control.draw_rect(Rect2(Vector2.ZERO, radar_control.size), Color(0.12, 0.19, 0.17, 1.0), true)
        for i in range(1, 5):
            var x := float(i) * radar_control.size.x / 5.0
            var y := float(i) * radar_control.size.y / 5.0
            radar_control.draw_line(Vector2(x, 0), Vector2(x, radar_control.size.y), Color(0.56, 0.61, 0.53, 0.35), 2.0)
            radar_control.draw_line(Vector2(0, y), Vector2(radar_control.size.x, y), Color(0.56, 0.61, 0.53, 0.35), 2.0)
        radar_control.draw_line(Vector2(0, center.y + 22), Vector2(radar_control.size.x, center.y - 22), Color(0.72, 0.72, 0.66), 7.0)
        radar_control.draw_line(Vector2(center.x - 25, 0), Vector2(center.x + 15, radar_control.size.y), Color(0.72, 0.72, 0.66), 6.0)
        for car in cars:
            if is_instance_valid(car):
                var p := center + Vector2(car.global_position.x, car.global_position.z) * 2.0
                radar_control.draw_circle(p, 3.0, Color(0.95, 0.72, 0.12))
        if is_instance_valid(player):
            var player_dot := center + Vector2(player.global_position.x, player.global_position.z) * 2.0
            radar_control.draw_circle(player_dot, 5.0, Color(0.2, 0.85, 1.0))
            radar_control.draw_colored_polygon(PackedVector2Array([player_dot + Vector2(0,-12), player_dot + Vector2(-6,7), player_dot + Vector2(6,7)]), Color(1,1,1))
    )
    map_box.add_child(radar_control)

    var stats := PanelContainer.new()
    stats.position = Vector2(210, 18)
    stats.custom_minimum_size = Vector2(300, 112)
    stats.add_theme_stylebox_override("panel", _hud_style(Color(0.035, 0.045, 0.06, 0.88), Color(0.95, 0.72, 0.12), 14))
    root.add_child(stats)
    var stats_column := VBoxContainer.new()
    stats_column.add_theme_constant_override("separation", 5)
    stats.add_child(stats_column)
    money_label = Label.new()
    money_label.add_theme_font_size_override("font_size", 20)
    money_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.28))
    stats_column.add_child(money_label)
    var level_label := Label.new()
    level_label.text = "УРОВЕНЬ 1     •     ОПЫТ 0 / 500"
    level_label.add_theme_font_size_override("font_size", 13)
    stats_column.add_child(level_label)
    var xp := ProgressBar.new()
    xp.custom_minimum_size = Vector2(250, 9)
    xp.value = 18
    xp.show_percentage = false
    stats_column.add_child(xp)

    # Mission card.
    var mission := PanelContainer.new()
    mission.position = Vector2(18, 210)
    mission.custom_minimum_size = Vector2(280, 88)
    mission.add_theme_stylebox_override("panel", _hud_style(Color(0.025, 0.035, 0.045, 0.86), Color(0.95, 0.72, 0.12), 12))
    root.add_child(mission)
    var mission_col := VBoxContainer.new()
    mission.add_child(mission_col)
    var mission_title := Label.new()
    mission_title.text = "◆  ТЕКУЩЕЕ ЗАДАНИЕ"
    mission_title.add_theme_color_override("font_color", Color(1.0, 0.78, 0.12))
    mission_title.add_theme_font_size_override("font_size", 14)
    mission_col.add_child(mission_title)
    var mission_text := Label.new()
    mission_text.text = "Найди выгодную машину на авторынке"
    mission_label = mission_text
    career_label = Label.new()
    career_label.add_theme_font_size_override("font_size", 12)
    career_label.add_theme_color_override("font_color", Color(0.75, 0.82, 0.86))
    mission_col.add_child(career_label)
    mission_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    mission_text.add_theme_font_size_override("font_size", 16)
    mission_col.add_child(mission_text)

    # Top-right menu controls.
    var top_menu := HBoxContainer.new()
    top_menu.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    top_menu.position = Vector2(-390, 18)
    top_menu.add_theme_constant_override("separation", 8)
    root.add_child(top_menu)
    phone_button = Button.new()
    phone_button.text = "ТЕЛЕФОН"
    phone_button.custom_minimum_size = Vector2(112, 46)
    phone_button.pressed.connect(_toggle_phone)
    top_menu.add_child(phone_button)
    _add_button(top_menu, "ПРОМО", func(): _say("Промокоды появятся в следующем обновлении."))
    _add_button(top_menu, "НАГРАДЫ", func(): _say("Система достижений появится в следующем обновлении."))
    _add_button(top_menu, "МЕНЮ", func(): _say("STREET STRIKE • настройки и пауза."))
    for menu_button in top_menu.get_children():
        menu_button.custom_minimum_size = Vector2(112, 46)
        menu_button.add_theme_font_size_override("font_size", 13)

    # Right-side contextual actions.
    var actions := VBoxContainer.new()
    actions.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
    actions.position = Vector2(-205, -120)
    actions.add_theme_constant_override("separation", 7)
    root.add_child(actions)
    _add_button(actions, "СЕСТЬ / ВЫЙТИ", _toggle_vehicle)
    _add_button(actions, "КАМЕРА", _toggle_drive_camera)
    _add_button(actions, "ПОГОВОРИТЬ", _talk_to_seller)
    _add_button(actions, "ОСМОТР", _inspect_car)
    _add_button(actions, "ДВИГАТЕЛЬ", func(): _inspect_component("engine"))
    _add_button(actions, "САЛОН", func(): _inspect_component("interior"))
    _add_button(actions, "ПОДВЕСКА", func(): _inspect_component("suspension"))
    _add_button(actions, "КУЗОВ", func(): _inspect_component("body"))
    _add_button(actions, "ДВЕРИ / КАПОТ", _toggle_inspection_panels)
    _add_button(actions, "ТОРГ", _negotiate)
    _add_button(actions, "КУПИТЬ", _buy_car)
    _add_button(actions, "РЕМОНТ", _repair_car)
    _add_button(actions, "МОТОР: РЕМОНТ", func(): _repair_component("engine"))
    _add_button(actions, "КУЗОВ: РЕМОНТ", func(): _repair_component("body"))
    _add_button(actions, "ХОДОВАЯ: РЕМОНТ", func(): _repair_component("suspension"))
    _add_button(actions, "САЛОН: РЕМОНТ", func(): _repair_component("interior"))
    _add_button(actions, "ПРОДАТЬ", _sell_car)
    _add_button(actions, "ТЕСТ-ДРАЙВ", _start_test_drive)
    _add_button(actions, "ЗАПЧАСТИ: МОТОР", func(): _buy_service_part("engine"))
    _add_button(actions, "ЗАПЧАСТИ: КУЗОВ", func(): _buy_service_part("body"))
    _add_button(actions, "ЗАПЧАСТИ: ХОДОВАЯ", func(): _buy_service_part("suspension"))
    _add_button(actions, "ЗАПЧАСТИ: САЛОН", func(): _buy_service_part("interior"))
    _add_button(actions, "УСТАНОВИТЬ МОТОР", func(): _install_service_part("engine"))
    _add_button(actions, "УСТАНОВИТЬ КУЗОВ", func(): _install_service_part("body"))
    _add_button(actions, "УСТАНОВИТЬ ХОДОВУЮ", func(): _install_service_part("suspension"))
    _add_button(actions, "УСТАНОВИТЬ САЛОН", func(): _install_service_part("interior"))
    _add_button(actions, "СОХРАНИТЬ", _manual_save_game)
    _add_button(actions, "ЗАПРАВИТЬСЯ", _refuel_vehicle)
    _add_button(actions, "БАНК", _toggle_bank)
    var drive_controls := HBoxContainer.new()
    drive_controls.add_theme_constant_override("separation", 5)
    actions.add_child(drive_controls)
    _add_hold_button(drive_controls, "◀", "drive_left")
    _add_hold_button(drive_controls, "ГАЗ", "drive_throttle")
    _add_hold_button(drive_controls, "ТОРМОЗ", "drive_brake")
    _add_hold_button(drive_controls, "▶", "drive_right")

    # Bank dialog, styled to match the HUD.
    bank_panel = PanelContainer.new()
    bank_panel.set_anchors_preset(Control.PRESET_CENTER)
    bank_panel.position = Vector2(-190, -165)
    bank_panel.custom_minimum_size = Vector2(380, 330)
    bank_panel.visible = false
    bank_panel.add_theme_stylebox_override("panel", _hud_style(Color(0.035, 0.045, 0.06, 0.97), Color(0.98, 0.73, 0.08), 18))
    root.add_child(bank_panel)
    var bank_column := VBoxContainer.new()
    bank_column.add_theme_constant_override("separation", 8)
    bank_panel.add_child(bank_column)
    var bank_title := Label.new()
    bank_title.text = "TINKOFF BANK"
    bank_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    bank_title.add_theme_color_override("font_color", Color(1.0, 0.78, 0.12))
    bank_title.add_theme_font_size_override("font_size", 23)
    bank_column.add_child(bank_title)
    bank_label = Label.new()
    bank_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    bank_column.add_child(bank_label)
    _add_button(bank_column, "ВНЕСТИ $1 000", _bank_deposit)
    _add_button(bank_column, "СНЯТЬ $1 000", _bank_withdraw)
    _add_button(bank_column, "КРЕДИТ $5 000", _bank_take_loan)
    _add_button(bank_column, "ПОГАСИТЬ $1 000", _bank_repay)
    _add_button(bank_column, "ЗАКРЫТЬ", _toggle_bank)

    # Bottom-left analog virtual joystick.
    joystick_control = Control.new()
    joystick_control.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
    joystick_control.position = Vector2(22, -198)
    joystick_control.custom_minimum_size = Vector2(176, 176)
    joystick_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
    joystick_control.draw.connect(func():
        var center := Vector2(88, 88)
        joystick_control.draw_circle(center, 76.0, Color(0.025, 0.035, 0.045, 0.48))
        joystick_control.draw_arc(center, 76.0, 0.0, TAU, 64, Color(1,1,1,0.42), 2.0)
        var knob := center + touch_move * 42.0
        joystick_control.draw_circle(knob, 31.0, Color(0.96, 0.74, 0.16, 0.82))
        joystick_control.draw_arc(knob, 31.0, 0.0, TAU, 48, Color(1,1,1,0.8), 2.0)
    )
    root.add_child(joystick_control)

    # Bottom-center speed/fuel display (walking speed until vehicle driving is implemented).
    var speed_panel := PanelContainer.new()
    speed_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
    speed_panel.position = Vector2(-150, -92)
    speed_panel.custom_minimum_size = Vector2(300, 72)
    speed_panel.add_theme_stylebox_override("panel", _hud_style(Color(0.025, 0.035, 0.045, 0.9), Color(0.75, 0.78, 0.8), 22))
    root.add_child(speed_panel)
    var speed_row := HBoxContainer.new()
    speed_row.alignment = BoxContainer.ALIGNMENT_CENTER
    speed_row.add_theme_constant_override("separation", 18)
    speed_panel.add_child(speed_row)
    fuel_value_label = Label.new()
    fuel_value_label.text = "⛽  --"
    fuel_value_label.add_theme_font_size_override("font_size", 15)
    speed_row.add_child(fuel_value_label)
    speed_value_label = Label.new()
    speed_value_label.text = "0"
    speed_value_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.28))
    speed_value_label.add_theme_font_size_override("font_size", 34)
    speed_row.add_child(speed_value_label)
    var unit_label := Label.new()
    unit_label.text = "КМ/Ч"
    unit_label.add_theme_font_size_override("font_size", 12)
    speed_row.add_child(unit_label)

    info_label = Label.new()
    info_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
    info_label.position = Vector2(300, -36)
    info_label.size = Vector2(-600, 28)
    info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    info_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.95))
    root.add_child(info_label)
    status_label = Label.new()
    status_label.position = Vector2(320, 145)
    status_label.size = Vector2(520, 95)
    status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    status_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.68))
    root.add_child(status_label)

func _hud_style(bg: Color, border_color: Color, radius: int) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = bg
    style.border_color = border_color
    style.set_border_width_all(1)
    style.set_corner_radius_all(radius)
    style.content_margin_left = 12
    style.content_margin_right = 12
    style.content_margin_top = 9
    style.content_margin_bottom = 9
    return style

func _add_button(parent: Control, title: String, callback: Callable) -> void:
    var button := Button.new()
    button.text = title
    button.custom_minimum_size = Vector2(185, 54)
    button.add_theme_font_size_override("font_size", 17)
    button.add_theme_color_override("font_color", Color(0.96, 0.96, 0.94))
    button.add_theme_color_override("font_hover_color", Color(1.0, 0.82, 0.24))
    button.add_theme_stylebox_override("normal", _hud_style(Color(0.035, 0.045, 0.06, 0.92), Color(0.65, 0.53, 0.20), 11))
    button.add_theme_stylebox_override("hover", _hud_style(Color(0.12, 0.13, 0.13, 0.98), Color(1.0, 0.78, 0.16), 11))
    button.add_theme_stylebox_override("pressed", _hud_style(Color(0.22, 0.17, 0.06, 0.98), Color(1.0, 0.78, 0.16), 11))
    button.pressed.connect(callback)
    parent.add_child(button)

func _add_hold_button(parent: Control, title: String, action: String) -> void:
    var button := Button.new()
    button.text = title
    button.custom_minimum_size = Vector2(68, 62)
    button.button_down.connect(func(): Input.action_press(action))
    button.button_up.connect(func(): Input.action_release(action))
    parent.add_child(button)

func _inspect_car() -> void:
    if not selected_car:
        _say("Сначала подойди к автомобилю.")
        return
    var condition: int = selected_car.get_meta("condition")
    var price: int = selected_car.get_meta("price")
    selected_car.set_meta("diagnosed", true)
    var engine: int = selected_car.get_meta("engine")
    var body: int = selected_car.get_meta("body")
    var suspension: int = selected_car.get_meta("suspension")
    var interior: int = selected_car.get_meta("interior")
    var report := "ОБЪЯВЛЕНИЕ: %s\\nГод: %d • Пробег: %d тыс. км\\nПродавец: %s • Цена: $%d\\nСостояние: %d%%\\nДвигатель: %d%% | Кузов: %d%%\\nПодвеска: %d%% | Салон: %d%%" % [selected_car.get_meta("car_name"), int(selected_car.get_meta("year")), int(selected_car.get_meta("mileage")) / 1000, selected_car.get_meta("seller"), price, condition, engine, body, suspension, interior]
    if min(engine, body, suspension, interior) < 45:
        report += "\nВНИМАНИЕ: обнаружен серьёзный износ. Заложи ремонт в цену!"
    else:
        report += "\nКритичных дефектов по быстрой проверке нет."
    _say(report)

func _negotiate() -> void:
    if not selected_car:
        _say("Рядом нет продавца.")
        return
    if selected_car.get_meta("owned"):
        _say("Это уже твоя машина.")
        return
    var discount: int = selected_car.get_meta("discount")
    if discount >= 3:
        _say("Продавец больше не уступает.")
        return
    discount += 1
    selected_car.set_meta("discount", discount)
    var reduction := int(selected_car.get_meta("price") * 0.06 * discount)
    var seller_name := str(selected_car.get_meta("seller"))
    for seller in seller_npcs:
        if is_instance_valid(seller) and seller.get_meta("seller_car") == selected_car:
            seller.set_meta("mood", 1 if discount < 3 else 2)
            break
    var replies := ["«Ладно, сделаем скидку. Но машину я знаю — вариант достойный».", "«Вижу, настроены серьёзно. Ещё уступлю, но это уже почти предел».", "«Последнее предложение. Ниже этой цены не отдам»." ]
    _say("%s: %s Скидка: $%d (этап %d/3)." % [seller_name, replies[discount - 1], reduction, discount])

func _buy_car() -> void:
    if not selected_car:
        _say("Подойди к машине.")
        return
    if selected_car.get_meta("owned"):
        _say("Машина уже куплена.")
        return
    var price: int = selected_car.get_meta("price")
    var discount: int = selected_car.get_meta("discount")
    var final_price := price - int(price * 0.06 * discount)
    if cash < final_price:
        _say("Не хватает денег. Нужно $%d, у тебя $%d." % [final_price, cash])
        return
    cash -= final_price
    selected_car.set_meta("owned", true)
    selected_car.set_meta("buy_price", final_price)
    _career_event("buy")
    _save_game()
    _say("Покупка оформлена: %s за $%d. Теперь можно ремонтировать и перепродать." % [selected_car.get_meta("car_name"), final_price])
    _update_hud()

func _repair_car() -> void:
    if not selected_car or not selected_car.get_meta("owned"):
        _say("Сначала купи автомобиль.")
        return
    var engine: int = selected_car.get_meta("engine")
    var body: int = selected_car.get_meta("body")
    var suspension: int = selected_car.get_meta("suspension")
    var interior: int = selected_car.get_meta("interior")
    var cost := (100 - engine) * 85 + (100 - body) * 42 + (100 - suspension) * 58 + (100 - interior) * 24
    if cost <= 0:
        _say("Автомобиль уже полностью восстановлен.")
        return
    if cash < cost:
        _say("На комплексный ремонт нужно $%d. Сейчас у тебя $%d." % [cost, cash])
        return
    cash -= cost
    selected_car.set_meta("engine", 100)
    selected_car.set_meta("body", 100)
    selected_car.set_meta("suspension", 100)
    selected_car.set_meta("interior", 100)
    selected_car.set_meta("condition", 100)
    _save_game()
    _say("Ремонт завершён: двигатель, кузов, подвеска и салон восстановлены. Стоимость: $%d." % cost)
    _update_hud()

func _sell_car() -> void:
    if not selected_car or not selected_car.get_meta("owned"):
        _say("Это не твоя машина. Сначала купи её.")
        return
    var base_price: int = selected_car.get_meta("price")
    var average_condition := (int(selected_car.get_meta("engine")) + int(selected_car.get_meta("body")) + int(selected_car.get_meta("suspension")) + int(selected_car.get_meta("interior"))) / 4.0
    var payout := int(base_price * (0.42 + average_condition / 175.0))
    var buy_price: int = selected_car.get_meta("buy_price")
    var profit := payout - buy_price
    cash += payout
    _career_event("sell", profit)
    _say("Продано: %s. Выручка $%d. Результат сделки: %s$%d." % [selected_car.get_meta("car_name"), payout, "+" if profit >= 0 else "", profit])
    selected_car.queue_free()
    cars.erase(selected_car)
    selected_car = null
    _save_game()
    _update_hud()

func _toggle_bank() -> void:
    if not is_instance_valid(bank_panel):
        return
    if not bank_panel.visible:
        if not is_instance_valid(player) or player.global_position.distance_to(Vector3(13, 0, -1)) > 9.0:
            _say("Подойди к зданию Tinkoff Bank, чтобы воспользоваться услугами банка.")
            return
        bank_panel.visible = true
        _update_hud()
    else:
        bank_panel.visible = false

func _bank_deposit() -> void:
    if cash < 1000:
        _say("Для внесения нужно минимум $1 000 наличными.")
        return
    cash -= 1000
    bank_balance += 1000
    _save_game()
    _say("Внесено $1 000 на банковский счёт.")
    _update_hud()

func _bank_withdraw() -> void:
    if bank_balance < 1000:
        _say("На счёте недостаточно средств для снятия $1 000.")
        return
    bank_balance -= 1000
    cash += 1000
    _save_game()
    _say("Снято $1 000 с банковского счёта.")
    _update_hud()

func _bank_take_loan() -> void:
    if loan_debt > 0:
        _say("Сначала погаси текущий кредит.")
        return
    cash += 5000
    loan_debt = 5750
    _save_game()
    _say("Кредит одобрен: $5 000. К возврату $5 750 (комиссия и проценты 15%).")
    _update_hud()

func _bank_repay() -> void:
    if loan_debt <= 0:
        _say("У тебя нет активного кредита.")
        return
    if cash < 1000:
        _say("Для платежа нужно $1 000 наличными.")
        return
    var payment := mini(1000, loan_debt)
    cash -= payment
    loan_debt -= payment
    _save_game()
    _say("Платёж принят: $%d. Остаток долга: $%d." % [payment, loan_debt])
    _update_hud()


func _career_mission_text() -> String:
    var missions := [
        "ЗАДАНИЕ 1/3: купи первый автомобиль.",
        "ЗАДАНИЕ 2/3: восстанови любой узел купленной машины.",
        "ЗАДАНИЕ 3/3: продай автомобиль и закрой первую сделку.",
        "КАРЬЕРА: первая сделка закрыта! Продолжай зарабатывать репутацию."
    ]
    return missions[mini(mission_stage, missions.size() - 1)]


func _career_event(event_name: String, profit: int = 0) -> void:
    var completed := false
    if mission_stage == 0 and event_name == "buy":
        mission_stage = 1
        completed = true
    elif mission_stage == 1 and event_name == "repair":
        mission_stage = 2
        completed = true
    elif mission_stage == 2 and event_name == "sell":
        mission_stage = 3
        completed = true
    if completed:
        career_xp += 150
        reputation += 5
        cash += 500
        _say("ЗАДАНИЕ ВЫПОЛНЕНО! +150 XP • +5 репутации • бонус $500.")
    elif event_name == "sell":
        completed_deals += 1
        career_xp += 50
        reputation += 2 if profit >= 0 else 0
    _update_hud()


func _say(message: String) -> void:
    status_label.text = message

func _update_hud() -> void:
    money_label.text = "НАЛИЧНЫЕ: $%d  |  БАНК: $%d  |  ДОЛГ: $%d" % [cash, bank_balance, loan_debt]
    if is_instance_valid(career_label):
        career_label.text = "РЕПУТАЦИЯ %d  •  XP %d  •  СДЕЛКИ %d" % [reputation, career_xp, completed_deals]
    if is_instance_valid(mission_label):
        mission_label.text = _career_mission_text()
    if is_instance_valid(bank_label):
        bank_label.text = "Счёт: $%d\\nНаличные: $%d\\nКредит к погашению: $%d" % [bank_balance, cash, loan_debt]
    if is_instance_valid(fuel_value_label):
        fuel_value_label.text = ("⛽ %.1f л" % float(driving_car.get_meta("fuel", FUEL_TANK_LITERS))) if is_driving and is_instance_valid(driving_car) else "⛽ АЗС"
    
func _input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_P:
        _toggle_phone()
        return
    if phone_open and not (event is InputEventKey):
        return
    var viewport_size := get_viewport().get_visible_rect().size
    if event is InputEventScreenTouch:
        if event.pressed:
            if event.position.x < 225.0 and event.position.y > viewport_size.y - 220.0:
                move_touch_id = event.index
                _update_virtual_stick(event.position, viewport_size)
            elif event.position.x > viewport_size.x * 0.43 and event.position.x < viewport_size.x - 220.0 and event.position.y > 105.0 and event.position.y < viewport_size.y - 105.0 and not (is_instance_valid(bank_panel) and bank_panel.visible):
                look_touch_id = event.index
                last_touch = event.position
        else:
            if event.index == move_touch_id:
                move_touch_id = -1
                touch_move = Vector2.ZERO
            if event.index == look_touch_id:
                look_touch_id = -1
    elif event is InputEventScreenDrag:
        if event.index == move_touch_id:
            _update_virtual_stick(event.position, viewport_size)
        elif event.index == look_touch_id:
            _apply_camera_drag(event.position - last_touch)
            last_touch = event.position
    if is_instance_valid(joystick_control):
        joystick_control.queue_redraw()

func _update_virtual_stick(position: Vector2, viewport_size: Vector2) -> void:
    var center := Vector2(110.0, viewport_size.y - 110.0)
    touch_move = ((position - center) / 72.0).limit_length(1.0)
    if touch_move.length() < 0.12:
        touch_move = Vector2.ZERO

func _apply_camera_drag(delta: Vector2) -> void:
    player.rotate_y(-delta.x * LOOK_SENSITIVITY)
    pitch = clamp(pitch - delta.y * LOOK_SENSITIVITY, -1.15, 1.15)
    camera.rotation.x = pitch

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
        _apply_camera_drag(event.relative)
