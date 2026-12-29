extends Node3D

const WALK_SPEED := 5.2
const LOOK_SENSITIVITY := 0.003
var cash := 18000
var bank_balance := 0
var loan_debt := 0
var bank_panel: PanelContainer
var bank_label: Label
var selected_car: Node3D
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

func _ready() -> void:
    _build_world()
    _build_player()
    _build_hud()
    _spawn_car("VAZ 2114", Vector3(-5, 0, -4), Color(0.72, 0.08, 0.06), 7200, 68)
    _spawn_car("BMW E46", Vector3(0, 0, -4), Color(0.10, 0.22, 0.48), 14500, 82)
    _spawn_car("Mercedes W124", Vector3(5, 0, -4), Color(0.65, 0.66, 0.68), 11900, 54)
    _spawn_car("LADA Priora", Vector3(-5, 0, 4), Color(0.12, 0.12, 0.13), 9800, 91)
    _spawn_car("BMW E39", Vector3(0, 0, 4), Color(0.12, 0.32, 0.20), 16800, 76)
    _spawn_car("Audi 100", Vector3(5, 0, 4), Color(0.52, 0.12, 0.08), 8900, 43)
    _update_hud()
    status_label.text = "Добро пожаловать на авторынок. Подойди к машине и осмотри её."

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

func _spawn_car(car_name: String, pos: Vector3, paint: Color, price: int, condition: int) -> void:
    var car := Node3D.new()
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
    add_child(car)
    _box(car, Vector3(0, 0.78, 0), Vector3(2.0, 0.62, 4.0), paint)
    _box(car, Vector3(0, 1.27, -0.18), Vector3(1.72, 0.62, 1.95), Color(0.12, 0.18, 0.22))
    _box(car, Vector3(0, 1.30, 0.82), Vector3(1.72, 0.12, 0.62), paint)
    for x in [-1.02, 1.02]:
        for z in [-1.32, 1.32]:
            var wheel := MeshInstance3D.new()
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
    _box(car, Vector3(0, 0.8, -2.02), Vector3(1.65, 0.22, 0.06), Color(0.85, 0.82, 0.72))
    _box(car, Vector3(0, 0.8, 2.02), Vector3(1.65, 0.22, 0.06), Color(0.72, 0.04, 0.03))
    var listing := Label3D.new()
    listing.text = "%s\\n%d г. • %d тыс. км\\n$%d" % [car_name, int(car.get_meta("year")), int(car.get_meta("mileage")) / 1000, price]
    listing.font_size = 34
    listing.position = Vector3(0, 3.0, 0)
    listing.modulate = Color(1.0, 0.94, 0.76)
    listing.outline_size = 8
    car.add_child(listing)
    cars.append(car)

func _process(delta: float) -> void:
    if not is_instance_valid(player):
        return
    var direction := Vector3.ZERO
    direction += -player.global_transform.basis.z * (Input.get_action_strength("move_forward") - Input.get_action_strength("move_back"))
    direction += player.global_transform.basis.x * (Input.get_action_strength("move_right") - Input.get_action_strength("move_left"))
    direction.y = 0
    direction = direction.normalized()
    player.velocity.x = direction.x * WALK_SPEED
    player.velocity.z = direction.z * WALK_SPEED
    player.velocity.y -= 22.0 * delta
    player.move_and_slide()
    _find_nearest_car()

func _find_nearest_car() -> void:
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
    if selected_car:
        var name: String = selected_car.get_meta("car_name")
        info_label.text = "%s  •  %d м до машины" % [name, int(distance)]
    else:
        info_label.text = "Подойди к автомобилю, чтобы взаимодействовать"

func _build_hud() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    var panel := PanelContainer.new()
    panel.position = Vector2(18, 16)
    panel.custom_minimum_size = Vector2(360, 112)
    layer.add_child(panel)
    var column := VBoxContainer.new()
    panel.add_child(column)
    money_label = Label.new()
    money_label.add_theme_font_size_override("font_size", 25)
    column.add_child(money_label)
    info_label = Label.new()
    info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    column.add_child(info_label)
    status_label = Label.new()
    status_label.position = Vector2(18, 140)
    status_label.size = Vector2(610, 74)
    status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    layer.add_child(status_label)

    var actions := VBoxContainer.new()
    actions.position = Vector2(-205, 18)
    actions.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    actions.custom_minimum_size = Vector2(190, 0)
    layer.add_child(actions)
    _add_button(actions, "ОСМОТР", _inspect_car)
    _add_button(actions, "ТОРГ", _negotiate)
    _add_button(actions, "КУПИТЬ", _buy_car)
    _add_button(actions, "РЕМОНТ", _repair_car)
    _add_button(actions, "ПРОДАТЬ", _sell_car)
    _add_button(actions, "БАНК", _toggle_bank)

    bank_panel = PanelContainer.new()
    bank_panel.position = Vector2(0, 110)
    bank_panel.set_anchors_preset(Control.PRESET_CENTER)
    bank_panel.custom_minimum_size = Vector2(360, 310)
    bank_panel.visible = false
    layer.add_child(bank_panel)
    var bank_column := VBoxContainer.new()
    bank_panel.add_child(bank_column)
    var bank_title := Label.new()
    bank_title.text = "TINKOFF BANK — ОТДЕЛЕНИЕ"
    bank_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    bank_title.add_theme_font_size_override("font_size", 22)
    bank_column.add_child(bank_title)
    bank_label = Label.new()
    bank_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    bank_column.add_child(bank_label)
    _add_button(bank_column, "ВНЕСТИ $1 000", _bank_deposit)
    _add_button(bank_column, "СНЯТЬ $1 000", _bank_withdraw)
    _add_button(bank_column, "ВЗЯТЬ КРЕДИТ $5 000", _bank_take_loan)
    _add_button(bank_column, "ПОГАСИТЬ $1 000", _bank_repay)
    _add_button(bank_column, "ЗАКРЫТЬ", _toggle_bank)

    var movement := GridContainer.new()
    movement.columns = 3
    movement.position = Vector2(24, -170)
    movement.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
    layer.add_child(movement)
    _add_hold_button(movement, " ", "move_forward")
    _add_hold_button(movement, "▲", "move_forward")
    _add_hold_button(movement, " ", "move_forward")
    _add_hold_button(movement, "◀", "move_left")
    _add_hold_button(movement, "▼", "move_back")
    _add_hold_button(movement, "▶", "move_right")

    var look_hint := Label.new()
    look_hint.text = "Проводи пальцем по правой части экрана — обзор"
    look_hint.position = Vector2(0, -42)
    look_hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
    look_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    layer.add_child(look_hint)

func _add_button(parent: Control, title: String, callback: Callable) -> void:
    var button := Button.new()
    button.text = title
    button.custom_minimum_size = Vector2(185, 54)
    button.add_theme_font_size_override("font_size", 19)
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
    var report := "ОБЪЯВЛЕНИЕ: %s\nОбщее состояние: %d%% | Цена: $%d\nДвигатель: %d%% | Кузов: %d%%\nПодвеска: %d%% | Салон: %d%%" % [selected_car.get_meta("car_name"), condition, price, engine, body, suspension, interior]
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
    _say("Торговля удалась! Скидка теперь $%d. Продавец: «Забирай, ниже уже не отдам»." % reduction)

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
    _say("Продано: %s. Выручка $%d. Результат сделки: %s$%d." % [selected_car.get_meta("car_name"), payout, "+" if profit >= 0 else "", profit])
    selected_car.queue_free()
    cars.erase(selected_car)
    selected_car = null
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
    _say("Внесено $1 000 на банковский счёт.")
    _update_hud()

func _bank_withdraw() -> void:
    if bank_balance < 1000:
        _say("На счёте недостаточно средств для снятия $1 000.")
        return
    bank_balance -= 1000
    cash += 1000
    _say("Снято $1 000 с банковского счёта.")
    _update_hud()

func _bank_take_loan() -> void:
    if loan_debt > 0:
        _say("Сначала погаси текущий кредит.")
        return
    cash += 5000
    loan_debt = 5750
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
    _say("Платёж принят: $%d. Остаток долга: $%d." % [payment, loan_debt])
    _update_hud()

func _say(message: String) -> void:
    status_label.text = message

func _update_hud() -> void:
    money_label.text = "НАЛИЧНЫЕ: $%d  |  БАНК: $%d  |  ДОЛГ: $%d" % [cash, bank_balance, loan_debt]
    if is_instance_valid(bank_label):
        bank_label.text = "Счёт: $%d\\nНаличные: $%d\\nКредит к погашению: $%d" % [bank_balance, cash, loan_debt]
    
func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed and event.position.x > get_viewport().size.x * 0.42:
            look_touch_id = event.index
            last_touch = event.position
        elif not event.pressed and event.index == look_touch_id:
            look_touch_id = -1
    elif event is InputEventScreenDrag and event.index == look_touch_id:
        var delta := event.position - last_touch
        player.rotate_y(-delta.x * LOOK_SENSITIVITY)
        pitch = clamp(pitch - delta.y * LOOK_SENSITIVITY, -1.15, 1.15)
        camera.rotation.x = pitch
        last_touch = event.position
    elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
        player.rotate_y(-event.relative.x * LOOK_SENSITIVITY)
        pitch = clamp(pitch - event.relative.y * LOOK_SENSITIVITY, -1.15, 1.15)
        camera.rotation.x = pitch
