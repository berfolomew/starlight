class_name StarlightGame
extends Node3D

const SAVE_PATH: String = "user://starlight_save.cfg"
var ship: Node3D
var camera: Camera3D
var hud: CanvasLayer
var stars: Node3D
var enemies: Array[Node3D] = []
var shots: Array[Node3D] = []
var state: String = "menu"
var coins: int = 120
var fuel: float = 100.0
var fuel_capacity: float = 100.0
var hp: float = 100.0
var level: int = 1
var kills: int = 0
var mission_goal: int = 5
var ship_index: int = 0
var tank_index: int = 0
var weapon_level: int = 1
var handling_level: int = 1
var landing_level: int = 1
var fire_cooldown: float = 0.0
var spawn_timer: float = 0.0
var roll_timer: float = 0.0
var roll_progress: float = 0.0
var roll_start_angle: float = 0.0
var landing_beacon: MeshInstance3D
var location_index: int = 0
var companion_charge: float = 0.0
var companion_hits: int = 0
var speed: float = 24.0
var status_text: String = ""
var status_timer: float = 0.0
var aim_x: float = 0.0
var aim_y: float = 0.0
var mission_complete: bool = false
var target_enemy: Node3D
var save_config: ConfigFile = ConfigFile.new()
var ship_names: Array[String] = ["Kestrel / Scout", "Bulwark / Heavy", "Comet / Interceptor"]
var ship_costs: Array[int] = [0, 380, 620]
var tank_names: Array[String] = ["Courier Cell · 100", "Voyager Cell · 160", "Aether Cell · 230"]
var tank_caps: Array[float] = [100.0, 160.0, 230.0]

func _ready() -> void:
	_setup_world()
	_load_save()
	_build_ship()
	_build_hud()
	_show_menu()

func _setup_world() -> void:
	var env: WorldEnvironment = WorldEnvironment.new()
	var world: Environment = Environment.new()
	world.background_mode = Environment.BG_SKY
	var sky: Sky = Sky.new()
	var sky_mat: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.012, 0.025, 0.09)
	sky_mat.sky_horizon_color = Color(0.08, 0.16, 0.28)
	sky_mat.ground_bottom_color = Color(0.005, 0.008, 0.02)
	sky_mat.ground_horizon_color = Color(0.04, 0.08, 0.14)
	sky.sky_material = sky_mat
	world.sky = sky
	world.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.ambient_light_color = Color(0.36, 0.48, 0.75)
	world.ambient_light_energy = 0.55
	env.environment = world
	add_child(env)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35.0, -25.0, 0.0)
	sun.light_energy = 1.5
	add_child(sun)
	stars = Node3D.new()
	stars.name = "ConnectedWorld"
	add_child(stars)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 45821
	for i: int in range(95):
		var rock: MeshInstance3D = MeshInstance3D.new()
		var mesh: SphereMesh = SphereMesh.new()
		mesh.radius = rng.randf_range(1.0, 5.0)
		mesh.height = mesh.radius * 1.8
		rock.mesh = mesh
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.albedo_color = [Color(0.14, 0.19, 0.27), Color(0.19, 0.16, 0.23), Color(0.12, 0.23, 0.26)][i % 3]
		mat.roughness = 0.95
		rock.material_override = mat
		rock.position = Vector3(rng.randf_range(-65, 65), rng.randf_range(-45, 45), rng.randf_range(-190, 65))
		rock.scale = Vector3(1.0, rng.randf_range(0.6, 1.4), rng.randf_range(0.7, 1.5))
		stars.add_child(rock)
		if i % 5 == 0:
			var crystal: MeshInstance3D = MeshInstance3D.new()
			var crystal_mesh: SphereMesh = SphereMesh.new()
			crystal_mesh.radius = 2.0
			crystal_mesh.height = 5.0
			crystal.mesh = crystal_mesh
			var crystal_mat: StandardMaterial3D = StandardMaterial3D.new()
			crystal_mat.albedo_color = Color(0.08, 0.75, 0.88)
			crystal_mat.emission_enabled = true
			crystal_mat.emission = Color(0.02, 0.35, 0.55)
			crystal.material_override = crystal_mat
			crystal.position = rock.position + Vector3(2.0, 1.0, 0.0)
			stars.add_child(crystal)

func _build_ship() -> void:
	ship = Node3D.new()
	ship.name = "PlayerShip"
	add_child(ship)
	var body: MeshInstance3D = _mesh_box(Vector3(0.0, 0.0, 0.0), Vector3(1.45, 0.52, 2.8), Color(0.68, 0.82, 0.95), ship)
	body.name = "Fuselage"
	var nose: MeshInstance3D = _mesh_box(Vector3(0.0, 0.02, -1.7), Vector3(0.72, 0.42, 1.0), Color(0.26, 0.68, 0.87), ship)
	nose.name = "Nose"
	_mesh_box(Vector3(-1.45, 0.0, 0.35), Vector3(2.05, 0.14, 0.92), Color(0.17, 0.42, 0.71), ship)
	_mesh_box(Vector3(1.45, 0.0, 0.35), Vector3(2.05, 0.14, 0.92), Color(0.17, 0.42, 0.71), ship)
	_mesh_box(Vector3(0.0, 0.55, 0.82), Vector3(0.18, 0.64, 0.78), Color(0.22, 0.49, 0.67), ship)
	for side: float in [-1.0, 1.0]:
		var gun: MeshInstance3D = _mesh_box(Vector3(side * 0.95, -0.02, -0.15), Vector3(0.2, 0.2, 0.9), Color(0.96, 0.68, 0.23), ship)
		gun.name = "Gun"
		var engine: MeshInstance3D = _mesh_box(Vector3(side * 0.43, 0.0, 1.62), Vector3(0.25, 0.26, 0.4), Color(0.1, 0.75, 1.0), ship)
		engine.name = "EngineGlow"
		var tank: MeshInstance3D = _mesh_box(Vector3(side * 0.45, -0.2, 0.8), Vector3(0.32, 0.35, 1.1), Color(0.85, 0.65, 0.24), ship)
		tank.name = "FuelTank"
		var skid: MeshInstance3D = _mesh_box(Vector3(side * 0.9, -0.62, 0.25), Vector3(0.12, 0.18, 1.05), Color(0.52, 0.63, 0.75), ship)
		skid.name = "LandingSkid"
	camera = Camera3D.new()
	camera.name = "ChaseCamera"
	camera.position = Vector3(0.0, 4.6, 10.5)
	camera.rotation_degrees = Vector3(-14.0, 0.0, 0.0)
	camera.current = true
	ship.add_child(camera)

func _mesh_box(pos: Vector3, size: Vector3, color: Color, parent: Node3D) -> MeshInstance3D:
	var instance: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.45
	material.roughness = 0.32
	instance.material_override = material
	instance.position = pos
	parent.add_child(instance)
	return instance

func _build_hud() -> void:
	hud = CanvasLayer.new()
	hud.name = "Interface"
	add_child(hud)

func _label(text: String, size: int = 20) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color(0.82, 0.94, 1.0))
	label.add_theme_color_override("font_shadow_color", Color(0.01, 0.03, 0.08, 0.95))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	return label

func _button(text: String, callback: Callable, width: float = 300.0) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(width, 54.0)
	button.add_theme_font_size_override("font_size", 19)
	button.add_theme_color_override("font_color", Color(0.88, 0.96, 1.0))
	button.add_theme_color_override("font_hover_color", Color(0.2, 0.9, 1.0))
	button.add_theme_stylebox_override("normal", _button_style(Color(0.035, 0.12, 0.22, 0.94)))
	button.add_theme_stylebox_override("hover", _button_style(Color(0.06, 0.25, 0.36, 0.98)))
	button.add_theme_stylebox_override("pressed", _button_style(Color(0.04, 0.38, 0.47, 1.0)))
	button.pressed.connect(callback)
	return button

func _button_style(color: Color) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color(0.16, 0.68, 0.85, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(9)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	return style

func _panel() -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.008, 0.025, 0.075, 0.9)
	style.border_color = Color(0.12, 0.57, 0.78, 0.85)
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.content_margin_left = 28.0
	style.content_margin_right = 28.0
	style.content_margin_top = 20.0
	style.content_margin_bottom = 20.0
	panel.add_theme_stylebox_override("panel", style)
	return panel

func _clear_ui() -> void:
	for child: Node in hud.get_children():
		child.queue_free()

func _show_menu() -> void:
	state = "menu"
	_clear_ui()
	var root: Control = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.add_child(root)
	var title: Label = _label("S T A R L I G H T", 46)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0.0, 75.0)
	title.size = Vector2(900.0, 72.0)
	root.add_child(title)
	var subtitle: Label = _label("THE LAST LANTERN  ·  A CONNECTED SPACE ADVENTURE", 17)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.position = Vector2(0.0, 145.0)
	subtitle.size = Vector2(900.0, 30.0)
	root.add_child(subtitle)
	var panel: PanelContainer = _panel()
	panel.position = Vector2(250.0, 210.0)
	panel.size = Vector2(400.0, 370.0)
	root.add_child(panel)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	var intro: Label = _label("Pilot the frontier. Rebuild your ship.\nKeep the Lantern worlds connected.", 16)
	intro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(intro)
	box.add_child(_button("LAUNCH PATROL", _start_mission))
	box.add_child(_button("SHIPYARD  ·  BUILD & UPGRADE", _show_shipyard))
	box.add_child(_button("SETTINGS  ·  CONTROLS", _show_settings))
	box.add_child(_button("CONTINUE  ·  %d CR" % coins, _start_mission))
	var controls: Label = _label("WASD / arrows fly   •   mouse aim   •   hold fire\nTouch: drag left side to steer; right side to aim & fire", 14)
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls.position = Vector2(60.0, 610.0)
	controls.size = Vector2(780.0, 55.0)
	root.add_child(controls)

func _show_settings() -> void:
	_clear_ui()
	var root: Control = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.add_child(root)
	var panel: PanelContainer = _panel()
	panel.position = Vector2(210.0, 180.0)
	panel.size = Vector2(480.0, 410.0)
	root.add_child(panel)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	panel.add_child(box)
	box.add_child(_label("FLIGHT SETTINGS", 28))
	box.add_child(_label("Flight sensitivity", 17))
	var slider: HSlider = HSlider.new()
	slider.min_value = 0.5
	slider.max_value = 2.0
	slider.step = 0.1
	slider.value = float(save_config.get_value("settings", "sensitivity", 1.0))
	slider.value_changed.connect(_on_sensitivity_changed)
	box.add_child(slider)
	box.add_child(_label("Keyboard: WASD / arrows • Shift barrel roll\nSpace fire • E interact / land • Esc menu", 16))
	box.add_child(_button("BACK", _show_menu))

func _on_sensitivity_changed(value: float) -> void:
	save_config.set_value("settings", "sensitivity", value)
	save_config.save(SAVE_PATH)

func _show_shipyard() -> void:
	state = "shipyard"
	_clear_ui()
	var root: Control = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.add_child(root)
	var title: Label = _label("ORBITAL SHIPYARD", 35)
	title.position = Vector2(38.0, 25.0)
	root.add_child(title)
	var funds: Label = _label("CREDITS  %d" % coins, 23)
	funds.position = Vector2(650.0, 35.0)
	root.add_child(funds)
	var panel: PanelContainer = _panel()
	panel.position = Vector2(35.0, 110.0)
	panel.size = Vector2(510.0, 510.0)
	root.add_child(panel)
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)
	col.add_child(_label("ASSEMBLY BAY  /  COMPONENTS", 22))
	col.add_child(_label("Remove / refit parts at each hardpoint.\nChanges persist into your next sortie.", 15))
	col.add_child(_button("SHIP  ·  " + ship_names[ship_index], _cycle_ship, 440.0))
	col.add_child(_button("FUEL TANK  ·  " + tank_names[tank_index], _cycle_tank, 440.0))
	col.add_child(_button("REMOVE / INSTALL GUNS  ·  LVL %d" % weapon_level, _upgrade_weapon, 440.0))
	col.add_child(_button("REMOVE / INSTALL GYRO  ·  LVL %d" % handling_level, _upgrade_handling, 440.0))
	col.add_child(_button("LANDING SKIDS  ·  LVL %d" % landing_level, _upgrade_landing, 440.0))
	col.add_child(_button("SAVE CONFIGURATION", _save_ship, 440.0))
	col.add_child(_button("RETURN TO FLIGHT DECK", _show_menu, 440.0))
	var info: Label = _label("CURRENT BUILD\n%s\n\nSpeed    %d\nAgility   %d\nWeapon  Mk.%d  ·  %d damage\nTank      %s  ·  %.0f range\nSkids      Mk.%d" % [ship_names[ship_index], 28 + ship_index * 3, handling_level + ship_index, weapon_level, 24 + weapon_level * 13, tank_names[tank_index], tank_caps[tank_index], landing_level], 18)
	info.position = Vector2(600.0, 195.0)
	info.size = Vector2(330.0, 320.0)
	root.add_child(info)
	var tip: Label = _label("Fuel tanks also tune your squad: Voyager adds +10% ally damage; Aether adds +10% shield resilience. Capacity and team effects are separate.", 14)
	tip.position = Vector2(565.0, 510.0)
	tip.size = Vector2(370.0, 75.0)
	root.add_child(tip)

func _cycle_ship() -> void:
	var next: int = (ship_index + 1) % ship_names.size()
	if next == 0 or coins >= ship_costs[next]:
		if next != 0:
			coins -= ship_costs[next]
		ship_index = next
		_notice("Refit complete: " + ship_names[ship_index])
	else:
		_notice("Need %d more credits" % (ship_costs[next] - coins))
	_show_shipyard()

func _cycle_tank() -> void:
	var next: int = (tank_index + 1) % tank_names.size()
	var price: int = [0, 170, 320][next]
	if next == 0 or tank_index == next or coins >= price:
		if next != 0 and next != tank_index:
			coins -= price
		tank_index = next
		fuel_capacity = tank_caps[tank_index]
		_notice("Tank installed · capacity %.0f" % fuel_capacity)
	else:
		_notice("Need %d more credits" % (price - coins))
	_show_shipyard()

func _upgrade_weapon() -> void:
	var cost: int = weapon_level * 150
	if coins >= cost:
		coins -= cost
		weapon_level += 1
		_notice("Gun hardpoints upgraded")
	else:
		_notice("Gun upgrade costs %d credits" % cost)
	_show_shipyard()

func _upgrade_handling() -> void:
	var cost: int = handling_level * 130
	if coins >= cost:
		coins -= cost
		handling_level += 1
		_notice("Gyro installed · turning improved")
	else:
		_notice("Gyro upgrade costs %d credits" % cost)
	_show_shipyard()

func _upgrade_landing() -> void:
	var cost: int = landing_level * 110
	if coins >= cost:
		coins -= cost
		landing_level += 1
		_notice("Landing skids improved")
	else:
		_notice("Skids upgrade costs %d credits" % cost)
	_show_shipyard()

func _save_ship() -> void:
	_save_game()
	_notice("Build saved to ship manifest")

func _start_mission() -> void:
	state = "flight"
	location_index = (level - 1) % 3
	mission_complete = false
	companion_charge = 0.0
	companion_hits = 0
	if is_instance_valid(landing_beacon):
		landing_beacon.queue_free()
		landing_beacon = null
	kills = 0
	fuel = fuel_capacity
	hp = 100.0
	ship.position = Vector3.ZERO
	ship.rotation = Vector3.ZERO
	for enemy: Node3D in enemies:
		enemy.queue_free()
	enemies.clear()
	for shot: Node3D in shots:
		shot.queue_free()
	shots.clear()
	_spawn_enemy("Skirmisher")
	_spawn_enemy("Interceptor")
	_update_ship_build()
	_build_flight_hud()
	_notice("PATROL 01  ·  Clear five raiders, then land at Waystation Kestrel")

func _build_flight_hud() -> void:
	_clear_ui()
	var root: Control = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.add_child(root)
	var readout: Label = _label("", 20)
	readout.name = "Readout"
	readout.position = Vector2(22.0, 18.0)
	readout.size = Vector2(420.0, 115.0)
	root.add_child(readout)
	var mission: Label = _label("", 18)
	mission.name = "Mission"
	mission.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	mission.position = Vector2(500.0, 18.0)
	mission.size = Vector2(440.0, 110.0)
	mission.add_theme_font_size_override("font_size", 15)
	root.add_child(mission)
	var cross: Label = _label("+", 30)
	cross.name = "Crosshair"
	cross.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cross.position = Vector2(430.0, 315.0)
	cross.size = Vector2(40.0, 40.0)
	root.add_child(cross)
	var target_box: Label = _label("□", 38)
	target_box.name = "TargetBox"
	target_box.add_theme_color_override("font_color", Color(0.14, 0.95, 1.0))
	target_box.position = Vector2(459.0, 339.0)
	target_box.size = Vector2(45.0, 45.0)
	root.add_child(target_box)
	var notice: Label = _label("", 17)
	notice.name = "Notice"
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.position = Vector2(120.0, 120.0)
	notice.size = Vector2(660.0, 48.0)
	root.add_child(notice)
	var roll: Button = _button("ROLL", _barrel_roll, 100.0)
	roll.position = Vector2(790.0, 500.0)
	root.add_child(roll)
	var fire: Button = _button("FIRE", _fire_pressed, 130.0)
	fire.position = Vector2(770.0, 570.0)
	root.add_child(fire)
	var brake: Button = _button("BRAKE", _brake, 110.0)
	brake.position = Vector2(35.0, 550.0)
	root.add_child(brake)
	var land: Button = _button("LAND", _interact, 115.0)
	land.position = Vector2(35.0, 490.0)
	land.name = "LandButton"
	root.add_child(land)
	var pause: Button = _button("Ⅱ", _pause, 58.0)
	pause.position = Vector2(850.0, 120.0)
	root.add_child(pause)

func _process(delta: float) -> void:
	if state != "flight":
		camera.position = camera.position.lerp(Vector3(0.0, 4.6, 10.5), delta * 1.2)
		camera.look_at(ship.position + Vector3(0.0, 0.0, -8.0))
		return
	var sensitivity: float = float(save_config.get_value("settings", "sensitivity", 1.0))
	var direction: Vector2 = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if Input.is_key_pressed(KEY_A): direction.x -= 1.0
	if Input.is_key_pressed(KEY_D): direction.x += 1.0
	if Input.is_key_pressed(KEY_W): direction.y -= 1.0
	if Input.is_key_pressed(KEY_S): direction.y += 1.0
	direction = direction.limit_length()
	var response: float = 4.0 + handling_level * 0.65 + ship_index * 0.3
	var throttle: float = 1.0
	if Input.is_key_pressed(KEY_W):
		throttle = 1.25
	if Input.is_key_pressed(KEY_S):
		throttle = 0.68
	ship.position.x = clampf(ship.position.x + direction.x * response * delta * sensitivity, -22.0, 22.0)
	ship.position.y = clampf(ship.position.y - direction.y * response * delta * sensitivity, -15.0, 15.0)
	speed = lerpf(speed, 24.0 * throttle * (1.0 + float(ship_index) * 0.08), delta * 1.6)
	if Input.is_key_pressed(KEY_SHIFT) and roll_timer <= 0.0:
		_barrel_roll()
	roll_timer = maxf(0.0, roll_timer - delta)
	if roll_timer > 0.0:
		roll_progress = minf(1.0, roll_progress + delta / 1.15)
		ship.rotation.z = roll_start_angle + TAU * roll_progress
	else:
		ship.rotation.z = lerpf(ship.rotation.z, -direction.x * 0.34, delta * (5.5 + handling_level))
	ship.rotation.x = lerpf(ship.rotation.x, direction.y * 0.16, delta * 3.0)
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		var mouse_pos: Vector2 = get_viewport().get_mouse_position()
		var view_size: Vector2 = get_viewport().get_visible_rect().size
		aim_x = (mouse_pos.x / view_size.x - 0.5) * 1.3
		aim_y = (mouse_pos.y / view_size.y - 0.5) * 0.8
		_fire()
	ship.rotation.y = lerpf(ship.rotation.y, aim_x * 0.35, delta * 3.0)
	if Input.is_key_pressed(KEY_SPACE):
		_fire()
	fire_cooldown = maxf(0.0, fire_cooldown - delta)
	fuel -= delta * (0.42 + speed * 0.003 + (0.18 if speed > 25.0 else 0.0))
	if fuel <= 0.0:
		fuel = 0.0
		_end_mission(false, "Fuel exhausted. The ship drifts into the dark.")
		return
	spawn_timer += delta
	if kills < mission_goal and spawn_timer > 5.0 and enemies.size() < 4:
		spawn_timer = 0.0
		_spawn_enemy("Dreadwing" if kills >= 3 and level % 3 == 0 else ("Raider" if kills >= 3 else "Skirmisher"))
	for enemy: Node3D in enemies:
		if not is_instance_valid(enemy): continue
		var enemy_speed: float = 7.0 if enemy.name.contains("Heavy") else (13.0 if enemy.name.contains("Interceptor") else 10.0)
		enemy.position.z += delta * enemy_speed
		enemy.position.x = lerpf(enemy.position.x, ship.position.x * (0.66 if enemy.name.contains("Skirmisher") else -0.45), delta * (0.18 if enemy.name.contains("Skirmisher") else 0.34))
		enemy.position.y = lerpf(enemy.position.y, ship.position.y * 0.5, delta * 0.14)
		enemy.rotate_y(delta * (0.35 if enemy.name.contains("Skirmisher") else -0.55))
		companion_charge += delta
		if companion_charge > 6.0 and not enemies.is_empty():
			companion_charge = 0.0
			var ally_target: Node3D = enemies[0]
			ally_target.set_meta("hp", float(ally_target.get_meta("hp", 1.0)) - 0.65)
			companion_hits += 1
			_notice("MIRA: Support shot landed")
			if float(ally_target.get_meta("hp", 0.0)) <= 0.0:
				_enemy_destroyed(ally_target)
				if mission_complete:
					return
		if enemy.position.z > 8.0:
			enemy.queue_free()
			enemies.erase(enemy)
			hp -= 16.0
			_notice("Hull hit · evade the incoming raiders")
		if hp <= 0.0:
			_end_mission(false, "Hull breached. Return to the hangar and refit.")
	for shot: Node3D in shots:
		if not is_instance_valid(shot): continue
		shot.position.z -= delta * 78.0
		for enemy: Node3D in enemies:
			if is_instance_valid(enemy) and shot.position.distance_to(enemy.position) < 2.4:
				var enemy_hp: float = float(enemy.get_meta("hp", 1.0))
				enemy_hp -= float(shot.get_meta("damage", 1.0))
				enemy.set_meta("hp", enemy_hp)
				shot.queue_free()
				shots.erase(shot)
				if enemy_hp <= 0.0:
					_enemy_destroyed(enemy)
				break
		if shot.position.z < -215.0:
			shot.queue_free()
			shots.erase(shot)
		_update_flight_ui()
		camera.position = camera.position.lerp(Vector3(ship.position.x * 0.24, 4.6 + ship.position.y * 0.12, 10.5), delta * 2.8)
		camera.look_at(ship.position + Vector3(0.0, 0.0, -9.0))
		if mission_complete:
			return

func _update_flight_ui() -> void:
	var root: Control = hud.get_child(0) as Control
	if root == null: return
	var readout: Label = root.get_node_or_null("Readout") as Label
	var mission: Label = root.get_node_or_null("Mission") as Label
	var notice: Label = root.get_node_or_null("Notice") as Label
	if readout != null:
		readout.text = "HULL  %d%%\nFUEL  %d / %d\nCREDITS  %d   ·   MK.%d" % [int(hp), int(fuel), int(fuel_capacity), coins, weapon_level]
		readout.add_theme_color_override("font_color", Color(1.0, 0.48, 0.35) if hp < 30.0 else Color(0.77, 0.93, 1.0))
	if mission != null:
		var location_names: Array[String] = ["LANTERN FRONTIER", "TIDAL REACH", "EMBER CROWN"]
		mission.text = "%s  ·  %d\n%s\nRAIDERS  %d / %d" % [location_names[location_index], companion_hits, "LAND AT KESTREL" if mission_complete else "MIRA SUPPORT ACTIVE", kills, mission_goal]
	if notice != null:
		notice.text = status_text if status_timer > 0.0 else ""
	if status_timer > 0.0:
		status_timer -= get_process_delta_time()
	var target_box: Label = root.get_node_or_null("TargetBox") as Label
	if target_box != null:
		var projected_target: Vector2 = Vector2(480.0 + aim_x * 250.0, 360.0 + aim_y * 210.0)
		var nearest: Node3D = null
		var nearest_dist: float = 9999.0
		for enemy: Node3D in enemies:
			if is_instance_valid(enemy):
				var enemy_screen: Vector2 = Vector2(480.0 + (enemy.position.x - ship.position.x) * 16.0, 360.0 - (enemy.position.y - ship.position.y) * 18.0)
				var distance: float = enemy_screen.distance_to(projected_target)
				if distance < nearest_dist:
					nearest_dist = distance
					nearest = enemy
		if nearest != null:
			var p: Vector2 = Vector2(480.0 + (nearest.position.x - ship.position.x) * 16.0, 360.0 - (nearest.position.y - ship.position.y) * 18.0)
			target_box.position = p - Vector2(21.0, 21.0)
			target_box.text = "□"
			target_enemy = nearest
		else:
			target_box.position = projected_target - Vector2(21.0, 21.0)
			target_box.text = "□"
			target_enemy = null

func _spawn_enemy(kind: String) -> void:
	var enemy: Node3D = Node3D.new()
	enemy.name = kind + "_%d" % randi()
	var body: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = Vector3(1.7, 0.8, 1.9) if kind == "Skirmisher" else (Vector3(1.2, 0.6, 2.3) if kind == "Interceptor" else (Vector3(4.0, 2.1, 4.2) if kind == "Dreadwing" else Vector3(2.5, 1.5, 2.5)) )
	body.mesh = mesh
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	var enemy_color: Color = Color(0.92, 0.24, 0.19) if kind == "Skirmisher" else (Color(0.38, 0.55, 0.92) if kind == "Interceptor" else (Color(0.58, 0.15, 0.26) if kind == "Raider" else Color(0.64, 0.22, 0.85)))
	mat.albedo_color = enemy_color
	mat.metallic = 0.55
	mat.roughness = 0.3
	mat.emission_enabled = true
	mat.emission = enemy_color * 0.22
	body.material_override = mat
	enemy.add_child(body)
	_mesh_box(Vector3(-1.15, 0.0, 0.2), Vector3(1.3, 0.12, 0.55), enemy_color.darkened(0.3), enemy)
	_mesh_box(Vector3(1.15, 0.0, 0.2), Vector3(1.3, 0.12, 0.55), enemy_color.darkened(0.3), enemy)
	if kind == "Dreadwing":
		_mesh_box(Vector3(0.0, 0.8, 0.0), Vector3(3.8, 0.22, 2.1), Color(0.23, 0.08, 0.42), enemy)
		_mesh_box(Vector3(-1.5, -0.6, 0.1), Vector3(0.25, 0.7, 0.4), Color(1.0, 0.3, 0.12), enemy)
		_mesh_box(Vector3(1.5, -0.6, 0.1), Vector3(0.25, 0.7, 0.4), Color(1.0, 0.3, 0.12), enemy)
	enemy.position = Vector3(randf_range(-15.0, 15.0), randf_range(-9.0, 9.0), -92.0 - randf_range(0.0, 30.0))
	enemy.set_meta("hp", 1.0 if kind == "Skirmisher" else (2.0 if kind == "Interceptor" else (12.0 if kind == "Dreadwing" else 3.0)))
	enemy.set_meta("reward", 28 if kind == "Skirmisher" else (42 if kind == "Interceptor" else (220 if kind == "Dreadwing" else 55)))
	add_child(enemy)
	enemies.append(enemy)

func _fire() -> void:
	if fire_cooldown > 0.0 or mission_complete: return
	fire_cooldown = maxf(0.12, 0.38 - weapon_level * 0.025)
	for side: float in [-1.0, 1.0]:
		var bolt: MeshInstance3D = MeshInstance3D.new()
		var mesh: BoxMesh = BoxMesh.new()
		mesh.size = Vector3(0.16, 0.16, 1.8)
		bolt.mesh = mesh
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.albedo_color = Color(0.1, 0.9, 1.0)
		mat.emission_enabled = true
		mat.emission = Color(0.05, 0.6, 1.0)
		bolt.material_override = mat
		bolt.position = ship.position + Vector3(side * 0.85 + aim_x * 8.0, aim_y * -5.0, -2.2)
		bolt.position.x = lerpf(bolt.position.x, target_enemy.position.x, 0.12) if is_instance_valid(target_enemy) else bolt.position.x
		bolt.set_meta("damage", 1.0 + float(weapon_level - 1) * 0.65)
		add_child(bolt)
		shots.append(bolt)

func _fire_pressed() -> void:
	_fire()

func _enemy_destroyed(enemy: Node3D) -> void:
	var reward: int = int(enemy.get_meta("reward", 28))
	coins += reward
	kills += 1
	_notice("Raider down  +%d CR" % reward)
	enemy.queue_free()
	enemies.erase(enemy)
	if kills >= mission_goal:
		mission_complete = true
		_notice("Beacon secure. Reach the glowing landing ring and press E / LAND.")
		_spawn_landing_ring()

func _spawn_landing_ring() -> void:
	if is_instance_valid(landing_beacon):
		landing_beacon.queue_free()
	var ring: MeshInstance3D = MeshInstance3D.new()
	var mesh: TorusMesh = TorusMesh.new()
	mesh.inner_radius = 4.2
	mesh.outer_radius = 4.7
	ring.mesh = mesh
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color(0.08, 0.85, 0.95)
	material.emission_enabled = true
	material.emission = Color(0.03, 0.65, 0.85)
	ring.material_override = material
	ring.position = Vector3(0.0, 0.0, -48.0)
	ring.name = "LandingBeacon"
	landing_beacon = ring
	add_child(ring)

func _interact() -> void:
	if state == "flight" and mission_complete:
		var beacon_distance: float = ship.position.distance_to(landing_beacon.position) if is_instance_valid(landing_beacon) else 0.0
		if beacon_distance > 16.0:
			_notice("Landing approach: line up with the beacon (within 16m)")
			return
		var quality: float = clampf(100.0 - absf(ship.position.x) * 2.4 - absf(ship.position.y) * 3.0 - absf(ship.rotation.z) * 22.0 - absf(ship.rotation.x) * 45.0, 18.0, 100.0)
		quality = minf(100.0, quality + float(landing_level - 1) * 8.0)
		var bonus: int = int(quality * 1.1) + 100
		coins += bonus
		level += 1
		_save_game()
		_end_mission(true, "TOUCHDOWN  ·  %d / 100  ·  +%d CR" % [int(quality), bonus])
	else:
		_notice("Landing beacon activates after the patrol objective")

func _barrel_roll() -> void:
	if state == "flight" and roll_timer <= 0.0:
		roll_timer = 1.15
		roll_progress = 0.0
		roll_start_angle = ship.rotation.z
		fuel = maxf(0.0, fuel - 1.5)
		_notice("BARREL ROLL  ·  evasive burn")

func _brake() -> void:
	fuel = minf(fuel_capacity, fuel + 3.0)
	_notice("Cruise burn reduced")

func _pause() -> void:
	if state == "flight":
		state = "paused"
		_clear_ui()
		var root: Control = Control.new()
		root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		hud.add_child(root)
		var panel: PanelContainer = _panel()
		panel.position = Vector2(270.0, 210.0)
		panel.size = Vector2(360.0, 300.0)
		root.add_child(panel)
		var box: VBoxContainer = VBoxContainer.new()
		box.add_child(_label("FLIGHT PAUSED", 28))
		box.add_child(_button("RESUME", _resume))
		box.add_child(_button("SHIPYARD", _show_shipyard))
		box.add_child(_button("ABANDON PATROL", _show_menu))
		panel.add_child(box)

func _resume() -> void:
	state = "flight"
	_build_flight_hud()

func _end_mission(won: bool, message: String) -> void:
	state = "results"
	_clear_ui()
	var root: Control = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.add_child(root)
	var panel: PanelContainer = _panel()
	panel.position = Vector2(220.0, 170.0)
	panel.size = Vector2(460.0, 410.0)
	root.add_child(panel)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	panel.add_child(box)
	box.add_child(_label("PATROL COMPLETE" if won else "SORTIE FAILED", 31))
	box.add_child(_label(message, 18))
	box.add_child(_label("RAIDERS  %d / %d    ·    LEVEL %d\nCREDITS  %d" % [kills, mission_goal, level, coins], 18))
	box.add_child(_button("FLY AGAIN", _start_mission))
	box.add_child(_button("VISIT SHIPYARD", _show_shipyard))
	box.add_child(_button("FLIGHT DECK", _show_menu))
	_save_game()

func _notice(text: String) -> void:
	status_text = text
	status_timer = 3.2

func _update_ship_build() -> void:
	var color: Color = [Color(0.68, 0.82, 0.95), Color(0.8, 0.54, 0.4), Color(0.5, 0.8, 0.66)][ship_index]
	for tank_node: Node in ship.get_children():
		if tank_node.name == "FuelTank":
			tank_node.visible = tank_index > 0
		if tank_node.name == "LandingSkid":
			tank_node.visible = landing_level > 1
	var body: MeshInstance3D = ship.get_node_or_null("Fuselage") as MeshInstance3D
	if body != null:
		var material: StandardMaterial3D = body.material_override as StandardMaterial3D
		material.albedo_color = color
	var speed_factor: float = 1.0 + float(ship_index) * 0.08
	speed = 24.0 * speed_factor

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		if touch.pressed and state == "flight":
			var view_size: Vector2 = get_viewport().get_visible_rect().size
			if touch.position.x > view_size.x * 0.52:
				_fire()
		elif state == "flight" and touch.position.x < get_viewport().get_visible_rect().size.x * 0.48:
			var view_size: Vector2 = get_viewport().get_visible_rect().size
			aim_x = (touch.position.x / view_size.x - 0.5) * 1.2
			aim_y = (touch.position.y / view_size.y - 0.5) * 0.8
	if event is InputEventScreenDrag and state == "flight":
		var drag: InputEventScreenDrag = event as InputEventScreenDrag
		var view_size: Vector2 = get_viewport().get_visible_rect().size
		if drag.position.x < view_size.x * 0.5:
			ship.position.x = clampf(ship.position.x + drag.relative.x * 0.025, -22.0, 22.0)
			ship.position.y = clampf(ship.position.y + drag.relative.y * 0.02, -15.0, 15.0)
		else:
			aim_x = (drag.position.x / view_size.x - 0.5) * 1.3
			aim_y = (drag.position.y / view_size.y - 0.5) * 0.8
	if event is InputEventKey and (event as InputEventKey).pressed:
		if (event as InputEventKey).keycode == KEY_E: _interact()
		if (event as InputEventKey).keycode == KEY_ESCAPE:
			if state == "flight": _pause()
			elif state == "paused": _resume()

func _save_game() -> void:
	save_config.set_value("career", "coins", coins)
	save_config.set_value("career", "level", level)
	save_config.set_value("build", "ship", ship_index)
	save_config.set_value("build", "tank", tank_index)
	save_config.set_value("build", "weapon", weapon_level)
	save_config.set_value("build", "handling", handling_level)
	save_config.set_value("build", "landing", landing_level)
	save_config.save(SAVE_PATH)

func _load_save() -> void:
	save_config.load(SAVE_PATH)
	coins = int(save_config.get_value("career", "coins", coins))
	level = int(save_config.get_value("career", "level", level))
	ship_index = int(save_config.get_value("build", "ship", 0))
	tank_index = int(save_config.get_value("build", "tank", 0))
	weapon_level = int(save_config.get_value("build", "weapon", 1))
	handling_level = int(save_config.get_value("build", "handling", 1))
	landing_level = int(save_config.get_value("build", "landing", 1))
	ship_index = clampi(ship_index, 0, ship_names.size() - 1)
	tank_index = clampi(tank_index, 0, tank_names.size() - 1)
	fuel_capacity = tank_caps[tank_index]
