extends Node3D

# Starlight Flight Lab
# A self-contained flight prototype. No combat, missions, career, or shipyard systems.

const MIN_SPEED: float = 10.0
const CRUISE_SPEED: float = 34.0
const BASE_MAX_SPEED: float = 60.0
const SPEED_UP_STAGES: int = 5
const MANEUVERING_SPEED_STAGES: int = 5
const SPECIAL_SPEED_STAGES: int = 5
const BOOST_SPEED_MULTIPLIER: float = 1.5
const AREA_STRIKE_COOLDOWN: float = 15.0
const ACCELERATION: float = 24.0
const BRAKE_DECELERATION: float = 135.0
const VELOCITY_ALIGNMENT: float = 1.65
const PITCH_RATE: float = 1.15
const YAW_RATE: float = 1.25
const ROLL_RATE: float = 1.8
const MAX_FUEL: float = 100.0
const TUNNEL_HALF_WIDTH: float = 118.0
const TUNNEL_HALF_HEIGHT: float = 72.0
const TUNNEL_LENGTH: float = 3300.0
const METEOR_COUNT: int = 480
const STAGE_LENGTH: float = 3300.0
const CAMPAIGN_STAGE_COUNT: int = 8
const FINISH_DISTANCE: float = STAGE_LENGTH * float(CAMPAIGN_STAGE_COUNT)
const MIN_FORWARD_ALIGNMENT: float = 0.28
const AUTO_LEVEL_RATE: float = 3.2
const MAX_LATERAL_SPEED: float = 46.0
const MAX_VERTICAL_SPEED: float = 34.0
const SCREEN_ACCELERATION: float = 150.0
const SCREEN_DECELERATION: float = 190.0
const MAX_VISUAL_BANK: float = 0.62
const MAX_VISUAL_PITCH: float = 0.16

var ship: Node3D
var gun_pivot: Node3D
var gun_barrel: MeshInstance3D
var weapon_beam: MeshInstance3D
var active_target: Node3D
var weapon_fire_timer: float = 0.0
var weapon_beam_timer: float = 0.0
var meteor_health: Dictionary = {}
var target_reticle: Control
var weapon_status_label: Label
var area_strike_button: Button
var area_status_label: Label
var area_gesture_overlay: Control
var area_strike_armed: bool = false
var area_strike_cooldown: float = 0.0
var area_gesture_touch_index: int = -1
var area_gesture_points: PackedVector2Array = PackedVector2Array()
var line_blast_status_label: Label
var mega_laser_status_label: Label
var mega_pinch_touches: Dictionary = {}
var mega_pinch_active: bool = false
var mega_pinch_start_distance: float = 0.0
var mega_pinch_target_screen: Vector2 = Vector2.ZERO
var mega_laser_countdown: float = 0.0
var camera_rig: Node3D
var camera: Camera3D
var environment_objects: Array[Node3D] = []
var enemy_ships: Array[Dictionary] = []
var enemy_projectiles: Array[Dictionary] = []
var enemy_rng := RandomNumberGenerator.new()
var crashed: bool = false
var finished: bool = false
var campaign_stage: int = 0
var spawned_boss_stages: Dictionary = {}
var campaign_status_label: Label
var campaign_gates: Array[Dictionary] = []
var launched: bool = false
var launch_timer: float = 0.0
var launch_start_position: Vector3 = Vector3.ZERO
var launch_overlay: Control
var launch_selectors: Array[OptionButton] = []
var carrier_deck: Node3D
var crash_overlay: Control
var win_overlay: Control
var finish_gate: Node3D
var minimap_viewport: SubViewport
var minimap_camera_rig: Node3D
var minimap_markers: Array[MeshInstance3D] = []
var minimap_container: Control
var minimap_touch_index: int = -1
var minimap_last_touch: Vector2 = Vector2.ZERO
var maneuver_slots: Array[Button] = []
var maneuver_slot_values: Array[String] = ["", "", ""]

var velocity: Vector3 = Vector3(0.0, 0.0, -CRUISE_SPEED)
var current_speed: float = CRUISE_SPEED
var arcade_velocity: Vector2 = Vector2.ZERO
var throttle: float = 0.5
var fuel: float = MAX_FUEL
var boost_timer: float = 0.0
var brake_timer: float = 0.0
var brake_pitch: float = 0.0
var brake_flames: Array[MeshInstance3D] = []
var boost_flames: Array[MeshInstance3D] = []
var maneuver_camera_start_position: Vector3 = Vector3.ZERO
var maneuver_camera_start_basis: Basis = Basis.IDENTITY
var maneuver_camera_base_position: Vector3 = Vector3(0.0, 5.2, 12.5)
var maneuver_path_scale: float = 0.70

var steering_touch_index: int = -1
var steering_touch_origin: Vector2 = Vector2.ZERO
var touch_steering: Vector2 = Vector2.ZERO

var speed_label: Label
var flight_label: Label
var hint_label: Label
var throttle_label: Label
var speed_upgrade_button: Button
var speed_upgrade_stage: int = 0
var maneuvering_speed_button: Button
var maneuvering_speed_stage: int = 0
var special_speed_button: Button
var special_speed_stage: int = 0
var evasive_controls: VBoxContainer
const DODGE_DURATION: float = 0.82
const DODGE_DISTANCE: float = 22.0
var dodge_direction: float = 0.0
const SWOOP_DURATION: float = 0.725
const SWOOP_DISTANCE: float = 22.0
const SWOOP_BANK_ANGLE: float = 0.85
const SWOOP_DROP_DEPTH: float = 7.0
const PURSUIT_REVERSAL_DURATION: float = 0.95
const PURSUIT_REVERSAL_RADIUS: float = 9.0
var named_maneuver: String = ""
var named_maneuver_timer: float = 0.0
var named_maneuver_duration: float = 1.5
var named_maneuver_start_position: Vector3 = Vector3.ZERO
var named_maneuver_start_rotation: Quaternion = Quaternion.IDENTITY
var named_maneuver_start_forward: Vector3 = Vector3.FORWARD
var named_maneuver_start_up: Vector3 = Vector3.UP
var named_maneuver_start_right: Vector3 = Vector3.RIGHT
var aerobatics_panel: VBoxContainer
var swoop_direction: float = 0.0
var swoop_start_rotation: Quaternion = Quaternion.IDENTITY
var swoop_last_vertical_offset: float = 0.0
var swoop_controls: VBoxContainer
var joystick_base: Panel
var joystick_knob: Panel
var joystick_caption: Label

class TargetingReticle extends Control:
	var reticle_radius: float = 237.0
	var is_locked: bool = false
	func _draw() -> void:
		var tint := Color(0.18, 0.92, 1.0, 0.88) if not is_locked else Color(1.0, 0.62, 0.18, 0.98)
		for quadrant in range(4):
			var start_angle := float(quadrant) * PI * 0.5 + 0.22
			var end_angle := float(quadrant) * PI * 0.5 + 1.35
			draw_arc(size * 0.5, reticle_radius, start_angle, end_angle, 18, tint, 3.0, true)

class AreaGestureOverlay extends Control:
	var points: PackedVector2Array = PackedVector2Array()
	var blast_points: PackedVector2Array = PackedVector2Array()
	var drawing: bool = false
	var blast_timer: float = 0.0
	func show_blast(path: PackedVector2Array) -> void:
		blast_points = path.duplicate()
		blast_timer = 0.24
		queue_redraw()
		set_process(true)
	func _process(delta: float) -> void:
		if blast_timer > 0.0:
			blast_timer = maxf(0.0, blast_timer - delta)
			queue_redraw()
		else:
			blast_points = PackedVector2Array()
			set_process(false)
			queue_redraw()
	func _draw() -> void:
		if blast_points.size() >= 2 and blast_timer > 0.0:
			var fade := clampf(blast_timer / 0.24, 0.0, 1.0)
			draw_polyline(blast_points, Color(0.08, 0.62, 1.0, 0.30 * fade), 24.0, true)
			draw_polyline(blast_points, Color(0.35, 0.92, 1.0, 0.95 * fade), 8.0, true)
			for point_index in range(0, blast_points.size(), 3):
				draw_circle(blast_points[point_index], 5.0 * fade, Color(0.8, 1.0, 1.0, 0.9 * fade))
		if points.size() >= 2:
			draw_polyline(points, Color(0.2, 0.9, 1.0, 0.95), 4.0, true)
		if drawing and points.size() >= 3:
			draw_circle(points[0], 5.0, Color(1.0, 0.8, 0.25, 0.95))

class ManeuverDragButton extends Button:
	var maneuver_id: String = ""
	var source_slot: int = -1

	func _get_drag_data(_at_position: Vector2) -> Variant:
		var payload := {"maneuver": maneuver_id, "source_slot": source_slot}
		var preview := Label.new()
		preview.text = text
		preview.add_theme_font_size_override("font_size", 14)
		set_drag_preview(preview)
		return payload

class ManeuverSlotButton extends Button:
	var slot_index: int = -1
	var maneuver_id: String = ""
	var drop_handler: Callable

	func _get_drag_data(_at_position: Vector2) -> Variant:
		if maneuver_id == "":
			return null
		var payload := {"maneuver": maneuver_id, "source_slot": slot_index}
		var preview := Label.new()
		preview.text = text
		preview.add_theme_font_size_override("font_size", 14)
		set_drag_preview(preview)
		return payload

	func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
		return data is Dictionary and data.has("maneuver") and data.has("source_slot")

	func _drop_data(_at_position: Vector2, data: Variant) -> void:
		if drop_handler.is_valid():
			drop_handler.call(data, slot_index)

func _ready() -> void:
	_setup_environment()
	_build_ship()
	_build_camera()
	_build_weapon_display()
	_build_hud()
	_build_minimap()
	_build_launch_overlay(get_node("FlightHUD").get_child(0) as Control)
	_build_carrier_deck()
	_update_hud()

func _process(delta: float) -> void:
	if crashed or finished:
		return
	if not launched:
		if launch_timer > 0.0:
			_update_launch_animation(delta)
		return
	_update_campaign_progress()
	_update_area_strike_cooldown(delta)
	_update_mega_laser_countdown(delta)
	_update_flight(delta)
	if _check_meteor_collisions() or _check_campaign_gate_collisions():
		return
	if _check_finish_line():
		return
	_update_environment()
	_update_enemy_fleet(delta)
	_update_enemy_projectiles(delta)
	_update_weapon(delta)
	_update_minimap()
	_update_camera(delta)
	_update_hud()

func _setup_environment() -> void:
	var world_environment := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.012, 0.025, 0.09)
	sky_material.sky_horizon_color = Color(0.08, 0.16, 0.28)
	sky_material.ground_bottom_color = Color(0.005, 0.008, 0.02)
	sky_material.ground_horizon_color = Color(0.04, 0.08, 0.14)
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.36, 0.48, 0.75)
	environment.ambient_light_energy = 0.55
	world_environment.environment = environment
	add_child(world_environment)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35.0, -25.0, 0.0)
	sun.light_energy = 1.5
	add_child(sun)
	_build_finish_gate()

	var rng := RandomNumberGenerator.new()
	rng.seed = 45821
	_build_campaign_gates()
	for i in range(300 + METEOR_COUNT):
		var object := MeshInstance3D.new()
		if i < 300:
			var star_mesh := SphereMesh.new()
			star_mesh.radius = rng.randf_range(0.12, 0.32)
			star_mesh.height = star_mesh.radius * 2.0
			object.mesh = star_mesh
			var star_material := StandardMaterial3D.new()
			star_material.albedo_color = Color(0.55, 0.76, 1.0)
			star_material.emission_enabled = true
			star_material.emission = Color(0.22, 0.42, 0.8)
			object.material_override = star_material
		else:
			var rock_mesh := SphereMesh.new()
			rock_mesh.radius = rng.randf_range(1.2, 4.0)
			rock_mesh.height = rock_mesh.radius * rng.randf_range(1.4, 2.0)
			object.mesh = rock_mesh
			var rock_material := StandardMaterial3D.new()
			rock_material.albedo_color = Color(0.14, 0.19, 0.27) if i % 2 == 0 else Color(0.19, 0.16, 0.23)
			rock_material.roughness = 0.95
			object.material_override = rock_material
		if i < 300:
			object.position = Vector3(rng.randf_range(-360.0, 360.0), rng.randf_range(-220.0, 220.0), rng.randf_range(-2200.0, 100.0))
		else:
			# Every meteor begins inside the forward-flight tunnel.
			# Staggered obstacle bands make the doubled tunnel a demanding gauntlet.
			var meteor_number := i - 300
			var band := meteor_number / 24
			var meteor_z := -300.0 - float(band) * 150.0 - rng.randf_range(0.0, 65.0)
			var meteor_x := rng.randf_range(-TUNNEL_HALF_WIDTH + 7.0, TUNNEL_HALF_WIDTH - 7.0)
			var meteor_y := rng.randf_range(-TUNNEL_HALF_HEIGHT + 6.0, TUNNEL_HALF_HEIGHT - 6.0)
			object.position = Vector3(meteor_x, meteor_y, meteor_z)
		object.rotation = Vector3(rng.randf_range(-PI, PI), rng.randf_range(-PI, PI), rng.randf_range(-PI, PI))
		add_child(object)
		environment_objects.append(object)
	_spawn_enemy_fleet()

func _spawn_enemy_fleet() -> void:
	enemy_rng.randomize()
	for enemy_index in range(24):
		var enemy_type := enemy_index % 3
		var enemy := Node3D.new()
		enemy.name = "EnemyScout" if enemy_type == 0 else ("EnemyStriker" if enemy_type == 1 else "EnemyHeavy")
		var body_color := Color(0.95, 0.28, 0.18) if enemy_type == 0 else (Color(1.0, 0.62, 0.12) if enemy_type == 1 else Color(0.72, 0.25, 1.0))
		var body_size := Vector3(2.2, 0.65, 3.2) if enemy_type == 0 else (Vector3(3.4, 1.0, 4.2) if enemy_type == 1 else Vector3(4.8, 1.5, 5.5))
		var body := _make_box(Vector3.ZERO, body_size, body_color)
		enemy.add_child(body)
		var nose := _make_box(Vector3(0.0, 0.0, -body_size.z * 0.55), Vector3(body_size.x * 0.42, body_size.y * 0.65, 1.0), body_color.lightened(0.25))
		enemy.add_child(nose)
		for side in [-1.0, 1.0]:
			var wing := _make_box(Vector3(side * body_size.x * 0.75, 0.0, 0.35), Vector3(body_size.x * 0.85, 0.16, 1.3), body_color.darkened(0.25))
			enemy.add_child(wing)
		var glow := MeshInstance3D.new()
		var glow_mesh := SphereMesh.new()
		glow_mesh.radius = 0.42 if enemy_type == 0 else (0.65 if enemy_type == 1 else 0.9)
		glow_mesh.height = glow_mesh.radius * 2.0
		glow.mesh = glow_mesh
		glow.position = Vector3(0.0, 0.0, body_size.z * 0.55)
		var glow_material := StandardMaterial3D.new()
		glow_material.albedo_color = Color(0.2, 0.85, 1.0)
		glow_material.emission_enabled = true
		glow_material.emission = Color(0.1, 0.65, 1.0) * 2.8
		glow.material_override = glow_material
		enemy.add_child(glow)
		add_child(enemy)
		var band := enemy_index / 3
		var offset := Vector3(enemy_rng.randf_range(-82.0, 82.0), enemy_rng.randf_range(-48.0, 48.0), 0.0)
		enemy.global_position = Vector3(offset.x, offset.y, -220.0 - float(band) * 390.0 - enemy_rng.randf_range(0.0, 110.0))
		enemy.look_at(ship.global_position if is_instance_valid(ship) else Vector3.ZERO, Vector3.UP)
		var fire_interval := 3.2 if enemy_type == 0 else (4.4 if enemy_type == 1 else 5.8)
		enemy_ships.append({"node": enemy, "type": enemy_type, "offset": offset, "fire_timer": enemy_rng.randf_range(0.8, fire_interval), "interval": fire_interval, "standoff": enemy_rng.randf_range(88.0, 118.0), "health": 100.0})

func _update_enemy_fleet(delta: float) -> void:
	for enemy_data in enemy_ships:
		var enemy: Node3D = enemy_data["node"]
		if not is_instance_valid(enemy) or not enemy.visible:
			continue
		var offset: Vector3 = enemy_data["offset"]
		var desired_position := ship.global_position + Vector3(offset.x, offset.y, -float(enemy_data["standoff"]))
		desired_position.x = clampf(desired_position.x, -TUNNEL_HALF_WIDTH + 12.0, TUNNEL_HALF_WIDTH - 12.0)
		desired_position.y = clampf(desired_position.y, -TUNNEL_HALF_HEIGHT + 10.0, TUNNEL_HALF_HEIGHT - 10.0)
		# Fast approach, then smooth station-keeping at a fixed distance ahead.
		enemy.global_position = enemy.global_position.move_toward(desired_position, 72.0 * delta)
		enemy.look_at(ship.global_position, Vector3.UP)
		enemy_data["fire_timer"] = float(enemy_data["fire_timer"]) - delta
		if float(enemy_data["fire_timer"]) <= 0.0:
			_launch_enemy_projectile(enemy, int(enemy_data["type"]))
			enemy_data["fire_timer"] = float(enemy_data["interval"]) * enemy_rng.randf_range(0.85, 1.15)

func _launch_enemy_projectile(enemy: Node3D, enemy_type: int) -> void:
	if not is_instance_valid(enemy) or not is_instance_valid(ship):
		return
	var bolt := MeshInstance3D.new()
	bolt.name = "EnemyEnergyBolt"
	var bolt_mesh := SphereMesh.new()
	bolt_mesh.radius = 0.85 if enemy_type == 0 else (1.15 if enemy_type == 1 else 1.55)
	bolt_mesh.height = bolt_mesh.radius * 2.0
	bolt.mesh = bolt_mesh
	var bolt_material := StandardMaterial3D.new()
	bolt_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bolt_material.albedo_color = Color(1.0, 0.28, 0.2) if enemy_type == 0 else (Color(1.0, 0.65, 0.12) if enemy_type == 1 else Color(0.85, 0.3, 1.0))
	bolt_material.emission_enabled = true
	bolt_material.emission = bolt_material.albedo_color * 3.0
	bolt.material_override = bolt_material
	add_child(bolt)
	bolt.global_position = enemy.global_position + (-enemy.global_basis.z * 4.0)
	var aim_point := ship.global_position + Vector3(randf_range(-8.0, 8.0), randf_range(-5.0, 5.0), 0.0)
	var projectile_speed := 15.0 if enemy_type == 0 else (12.0 if enemy_type == 1 else 9.0)
	var direction := (aim_point - bolt.global_position).normalized()
	enemy_projectiles.append({"node": bolt, "velocity": direction * projectile_speed, "lifetime": 16.0})

func _update_enemy_projectiles(delta: float) -> void:
	for projectile_data in enemy_projectiles:
		var bolt: Node3D = projectile_data["node"]
		if not is_instance_valid(bolt):
			continue
		var projectile_velocity: Vector3 = projectile_data["velocity"]
		bolt.global_position += projectile_velocity * delta
		projectile_data["lifetime"] = float(projectile_data["lifetime"]) - delta
		if bolt.global_position.distance_to(ship.global_position) <= 5.2:
			_trigger_crash()
			return
		if float(projectile_data["lifetime"]) <= 0.0 or bolt.global_position.distance_to(ship.global_position) > 420.0:
			bolt.queue_free()
			projectile_data["node"] = null
	for projectile_index in range(enemy_projectiles.size() - 1, -1, -1):
		if not is_instance_valid(enemy_projectiles[projectile_index]["node"]):
			enemy_projectiles.remove_at(projectile_index)


func _update_campaign_progress() -> void:
	var distance := maxf(0.0, -ship.global_position.z)
	var next_stage := clampi(int(distance / STAGE_LENGTH), 0, CAMPAIGN_STAGE_COUNT - 1)
	var stage_names := ["OUTER REACH", "SHATTERED BELT", "NEBULA RUN", "GRAVITY WELLS", "FRACTURE CORRIDOR", "WARFRONT", "DARK SECTOR", "CORE ASSAULT"]
	if next_stage > campaign_stage:
		campaign_stage = next_stage
		if is_instance_valid(campaign_status_label):
			campaign_status_label.text = "STAGE %d / %d  ·  %s" % [campaign_stage + 1, CAMPAIGN_STAGE_COUNT, stage_names[campaign_stage]]
		if campaign_stage >= 1 and not spawned_boss_stages.has(campaign_stage):
			spawned_boss_stages[campaign_stage] = true
			_spawn_campaign_boss(campaign_stage)
	if is_instance_valid(campaign_status_label):
		campaign_status_label.tooltip_text = "CAMPAIGN PROGRESS %d%%" % int((distance / FINISH_DISTANCE) * 100.0)

func _build_campaign_gates() -> void:
	for stage_index in range(CAMPAIGN_STAGE_COUNT):
		for gate_index in range(3):
			var gate := Node3D.new()
			gate.name = "Stage%dNarrowGate%d" % [stage_index + 1, gate_index + 1]
			gate.position = Vector3(0.0, 0.0, -float(stage_index) * STAGE_LENGTH - 720.0 - float(gate_index) * 760.0)
			var opening_width := maxf(25.0, 78.0 - float(stage_index) * 6.5)
			var opening_height := maxf(17.0, 48.0 - float(stage_index) * 4.0)
			var gate_color := Color(0.08, 0.38, 0.62)
			var parts := [
				[Vector3(-(opening_width + TUNNEL_HALF_WIDTH) * 0.5, 0.0, 0.0), Vector3(TUNNEL_HALF_WIDTH - opening_width, TUNNEL_HALF_HEIGHT * 2.0, 5.0)],
				[Vector3((opening_width + TUNNEL_HALF_WIDTH) * 0.5, 0.0, 0.0), Vector3(TUNNEL_HALF_WIDTH - opening_width, TUNNEL_HALF_HEIGHT * 2.0, 5.0)],
				[Vector3(0.0, (opening_height + TUNNEL_HALF_HEIGHT) * 0.5, 0.0), Vector3(opening_width, TUNNEL_HALF_HEIGHT - opening_height, 5.0)],
				[Vector3(0.0, -(opening_height + TUNNEL_HALF_HEIGHT) * 0.5, 0.0), Vector3(opening_width, TUNNEL_HALF_HEIGHT - opening_height, 5.0)]
			]
			for part in parts:
				var beam := _make_box(part[0], part[1], gate_color)
				var material := beam.material_override as StandardMaterial3D
				material.emission_enabled = true
				material.emission = Color(0.03, 0.28, 0.62) * 1.8
				gate.add_child(beam)
			add_child(gate)
			campaign_gates.append({"node": gate, "width": opening_width, "height": opening_height})

func _spawn_campaign_boss(stage_index: int) -> void:
	var boss := Node3D.new()
	boss.name = "CampaignBossStage%d" % (stage_index + 1)
	var boss_color := Color(0.68, 0.16, 0.92) if stage_index % 2 == 1 else Color(0.95, 0.22, 0.16)
	boss.add_child(_make_box(Vector3.ZERO, Vector3(15.0, 5.0, 19.0), boss_color))
	for side in [-1.0, 1.0]:
		boss.add_child(_make_box(Vector3(side * 13.0, 0.0, 2.0), Vector3(13.0, 1.1, 8.0), boss_color.darkened(0.25)))
		boss.add_child(_make_box(Vector3(side * 7.0, -0.2, -10.0), Vector3(2.0, 2.0, 5.0), Color(0.95, 0.65, 0.15)))
	var core := MeshInstance3D.new()
	var core_mesh := SphereMesh.new()
	core_mesh.radius = 3.2
	core_mesh.height = 6.4
	core.mesh = core_mesh
	core.position = Vector3(0.0, 0.0, -10.5)
	var core_material := StandardMaterial3D.new()
	core_material.albedo_color = Color(0.15, 0.9, 1.0)
	core_material.emission_enabled = true
	core_material.emission = Color(0.05, 0.65, 1.0) * 3.0
	core.material_override = core_material
	boss.add_child(core)
	add_child(boss)
	boss.global_position = ship.global_position + Vector3(0.0, 0.0, -150.0)
	boss.look_at(ship.global_position, Vector3.UP)
	enemy_ships.append({"node": boss, "type": 2, "offset": Vector3.ZERO, "fire_timer": 1.5, "interval": maxf(2.8, 5.8 - float(stage_index) * 0.25), "standoff": 150.0, "health": 1000.0, "boss": true, "stage": stage_index})
	if is_instance_valid(campaign_status_label):
		campaign_status_label.text = "BOSS INCOMING  ·  SECTOR %d" % (stage_index + 1)

func _build_finish_gate() -> void:
	finish_gate = Node3D.new()
	finish_gate.name = "FinishGate"
	finish_gate.position = Vector3(0.0, 0.0, -FINISH_DISTANCE)
	add_child(finish_gate)
	for ring_index in range(2):
		var ring := MeshInstance3D.new()
		var ring_mesh := TorusMesh.new()
		ring_mesh.inner_radius = 66.0
		ring_mesh.outer_radius = 70.0
		ring.mesh = ring_mesh
		ring.rotation.x = PI * 0.5
		ring.position.z = -float(ring_index) * 12.0
		var ring_material := StandardMaterial3D.new()
		ring_material.albedo_color = Color(1.0, 0.72, 0.18)
		ring_material.emission_enabled = true
		ring_material.emission = Color(1.0, 0.48, 0.06) * 2.4
		ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ring.material_override = ring_material
		finish_gate.add_child(ring)

func _build_ship() -> void:
	ship = Node3D.new()
	ship.name = "PlayerShip"
	add_child(ship)

	var body := _make_box(Vector3.ZERO, Vector3(1.45, 0.55, 3.2), Color(0.68, 0.82, 0.95))
	body.name = "Fuselage"
	ship.add_child(body)
	var nose := _make_box(Vector3(0.0, 0.02, -1.95), Vector3(0.78, 0.43, 1.15), Color(0.26, 0.68, 0.87))
	ship.add_child(nose)
	var left_wing := _make_box(Vector3(-1.65, -0.02, 0.35), Vector3(2.25, 0.16, 1.05), Color(0.17, 0.42, 0.71))
	left_wing.rotation.z = -0.06
	ship.add_child(left_wing)
	var right_wing := _make_box(Vector3(1.65, -0.02, 0.35), Vector3(2.25, 0.16, 1.05), Color(0.17, 0.42, 0.71))
	right_wing.rotation.z = 0.06
	ship.add_child(right_wing)
	var fin := _make_box(Vector3(0.0, 0.55, 0.9), Vector3(0.18, 0.72, 0.85), Color(0.22, 0.49, 0.67))
	ship.add_child(fin)
	for side in [-1.0, 1.0]:
		var engine := _make_box(Vector3(side * 0.48, 0.0, 1.8), Vector3(0.32, 0.32, 0.5), Color(0.08, 0.72, 1.0))
		var engine_material := engine.material_override as StandardMaterial3D
		engine_material.emission_enabled = true
		engine_material.emission = Color(0.02, 0.45, 0.9)
		ship.add_child(engine)

	# Fixed nose gun; its barrel points along local -Z.
	gun_pivot = Node3D.new()
	gun_pivot.name = "NoseGunPivot"
	gun_pivot.position = Vector3(0.0, 0.16, -2.25)
	ship.add_child(gun_pivot)
	var gun_mount := _make_box(Vector3.ZERO, Vector3(0.42, 0.28, 0.48), Color(0.12, 0.2, 0.3))
	gun_pivot.add_child(gun_mount)
	gun_barrel = _make_box(Vector3(0.0, 0.0, -0.48), Vector3(0.16, 0.16, 0.9), Color(0.22, 0.82, 1.0))
	var barrel_material := gun_barrel.material_override as StandardMaterial3D
	barrel_material.emission_enabled = true
	barrel_material.emission = Color(0.04, 0.62, 1.0)
	gun_pivot.add_child(gun_barrel)

	for side in [-1.0, 1.0]:
		# Downward-facing retro-thruster plume, shown only while braking.
		var flame := MeshInstance3D.new()
		var flame_mesh := CylinderMesh.new()
		flame_mesh.top_radius = 0.09
		flame_mesh.bottom_radius = 0.30
		flame_mesh.height = 1.35
		flame.mesh = flame_mesh
		var flame_material := StandardMaterial3D.new()
		flame_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		flame_material.albedo_color = Color(0.20, 0.78, 1.0, 0.88)
		flame_material.emission_enabled = true
		flame_material.emission = Color(0.12, 0.62, 1.0) * 2.2
		flame_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		flame.material_override = flame_material
		flame.position = Vector3(side * 0.48, -0.98, 0.15)
		flame.visible = false
		ship.add_child(flame)
		brake_flames.append(flame)

		var boost_flame := MeshInstance3D.new()
		var boost_mesh := CylinderMesh.new()
		boost_mesh.top_radius = 0.10
		boost_mesh.bottom_radius = 0.42
		boost_mesh.height = 2.6
		boost_flame.mesh = boost_mesh
		boost_flame.rotation.x = PI * 0.5
		var boost_material := StandardMaterial3D.new()
		boost_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		boost_material.albedo_color = Color(0.18, 0.72, 1.0, 0.92)
		boost_material.emission_enabled = true
		boost_material.emission = Color(0.08, 0.52, 1.0) * 3.0
		boost_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		boost_flame.material_override = boost_material
		boost_flame.position = Vector3(side * 0.48, 0.0, 3.15)
		boost_flame.visible = false
		ship.add_child(boost_flame)
		boost_flames.append(boost_flame)

func _make_box(position: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.42
	material.roughness = 0.34
	instance.material_override = material
	instance.position = position
	return instance

func _build_camera() -> void:
	camera_rig = Node3D.new()
	camera_rig.name = "ChaseCameraRig"
	add_child(camera_rig)
	camera = Camera3D.new()
	camera.name = "ChaseCamera"
	camera.position = Vector3(0.0, 5.2, 12.5)
	camera.current = true
	camera.fov = 68.0
	camera_rig.add_child(camera)

func _update_flight(delta: float) -> void:
	var steering := _get_steering_input()
	var roll_input := 0.0
	if Input.is_key_pressed(KEY_Q):
		roll_input -= 1.0
	if Input.is_key_pressed(KEY_E):
		roll_input += 1.0

	if Input.is_key_pressed(KEY_R):
		throttle = minf(1.0, throttle + delta * 0.42)
	if Input.is_key_pressed(KEY_F):
		throttle = maxf(0.0, throttle - delta * 0.42)
	if Input.is_key_pressed(KEY_SPACE):
		brake_timer = 0.12
	brake_timer = maxf(0.0, brake_timer - delta)
	boost_timer = maxf(0.0, boost_timer - delta)

	if named_maneuver_timer > 0.0:
		_update_named_maneuver(delta)

	var effective_max_speed := _get_effective_max_speed()
	var target_speed := lerpf(MIN_SPEED, effective_max_speed, throttle)
	if boost_timer > 0.0 and fuel > 0.0:
		target_speed = effective_max_speed * BOOST_SPEED_MULTIPLIER
	if brake_timer > 0.0 or fuel <= 0.0:
		target_speed = 0.0

	var brake_pitch_target := 0.58 if brake_timer > 0.0 else 0.0
	brake_pitch = move_toward(brake_pitch, brake_pitch_target, 2.8 * delta)
	for flame in brake_flames:
		flame.visible = brake_timer > 0.0
	for flame in boost_flames:
		flame.visible = boost_timer > 0.0 and fuel > 0.0

	var deceleration := BRAKE_DECELERATION if brake_timer > 0.0 or fuel <= 0.0 else ACCELERATION
	current_speed = move_toward(current_speed, target_speed, deceleration * delta)

	if named_maneuver_timer <= 0.0:
		# Star Fox-style on-rails movement: the ship moves directly through a
		# bounded screen-space flight area while forward travel remains automatic.
		# Banking while steering tightens the screen-space turn, echoing
		# Star Fox's separate bank controls without changing forward heading.
		var turn_assist := 1.35 if absf(roll_input) > 0.1 and absf(steering.x) > 0.1 else 1.0
		var target_screen_velocity := Vector2(
			steering.x * MAX_LATERAL_SPEED * (1.0 + 0.2 * float(maneuvering_speed_stage)) * turn_assist,
			steering.y * MAX_VERTICAL_SPEED * (1.0 + 0.2 * float(maneuvering_speed_stage))
		)
		var screen_acceleration := SCREEN_ACCELERATION if steering.length_squared() > 0.001 else SCREEN_DECELERATION
		arcade_velocity = arcade_velocity.move_toward(target_screen_velocity, screen_acceleration * delta)

		var position := ship.global_position
		position.x += arcade_velocity.x * delta
		position.y += arcade_velocity.y * delta
		position.x = clampf(position.x, -TUNNEL_HALF_WIDTH, TUNNEL_HALF_WIDTH)
		position.y = clampf(position.y, -TUNNEL_HALF_HEIGHT, TUNNEL_HALF_HEIGHT)
		if absf(position.x) >= TUNNEL_HALF_WIDTH:
			arcade_velocity.x = 0.0
		if absf(position.y) >= TUNNEL_HALF_HEIGHT:
			arcade_velocity.y = 0.0
		position.z -= current_speed * delta
		ship.global_position = position

		# Bank and pitch communicate movement, but never steer the flight corridor.
		var bank_angle := clampf(-steering.x * MAX_VISUAL_BANK + roll_input * 0.42, -0.85, 0.85)
		var pitch_angle := -steering.y * MAX_VISUAL_PITCH + brake_pitch
		var visual_rotation := Quaternion(Vector3.FORWARD, bank_angle) * Quaternion(Vector3.RIGHT, pitch_angle)
		ship.global_basis = Basis(visual_rotation)
	else:
		# Keep the maneuver's authored path and attitude independent of normal steering.
		arcade_velocity = arcade_velocity.move_toward(Vector2.ZERO, SCREEN_DECELERATION * delta)

	velocity = Vector3(arcade_velocity.x, arcade_velocity.y, -current_speed)
	_enforce_forward_tunnel()
	if named_maneuver_timer <= 0.0:
		_auto_level_ship()

	var fuel_rate := 0.035 + throttle * 0.12
	if boost_timer > 0.0:
		fuel_rate += 0.9
	fuel = maxf(0.0, fuel - fuel_rate * delta)

func _enforce_forward_tunnel() -> void:
	# Fixed forward corridor: clamp the ship inside an invisible elliptical tunnel.
	var position := ship.global_position
	position.x = clampf(position.x, -TUNNEL_HALF_WIDTH, TUNNEL_HALF_WIDTH)
	position.y = clampf(position.y, -TUNNEL_HALF_HEIGHT, TUNNEL_HALF_HEIGHT)
	ship.global_position = position

	# The on-rails flight path remains forward; authored maneuvers may
	# temporarily point the nose elsewhere without being forcibly redirected.
	if named_maneuver_timer > 0.0:
		return
	var forward := -ship.global_basis.z.normalized()
	var corridor_forward := Vector3(0.0, 0.0, -1.0)
	if forward.dot(corridor_forward) < MIN_FORWARD_ALIGNMENT:
		var corrected_forward := forward.slerp(corridor_forward, 0.12).normalized()
		var correction := Quaternion(forward, corrected_forward)
		ship.global_basis = Basis(correction) * ship.global_basis

func _auto_level_ship() -> void:
	# The camera stays world-up; this only stabilizes the ship's underside.
	# Authored aerobatics are allowed to roll freely, then normal flight levels out.
	if named_maneuver_timer > 0.0:
		return
	var forward := -ship.global_basis.z.normalized()
	var projected_ground_up := Vector3.UP - forward * Vector3.UP.dot(forward)
	if projected_ground_up.length_squared() < 0.0001:
		return
	var desired_up := projected_ground_up.normalized()
	var current_up := ship.global_basis.y.normalized()
	var roll_error := current_up.signed_angle_to(desired_up, forward)
	var correction_weight := 1.0 - exp(-AUTO_LEVEL_RATE * get_process_delta_time())
	var correction := Quaternion(forward, roll_error * correction_weight)
	ship.global_basis = Basis(correction) * ship.global_basis

func _get_steering_input() -> Vector2:
	if steering_touch_index >= 0:
		return touch_steering.limit_length()
	var x := 0.0
	var y := 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		y += 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		y -= 1.0
	return Vector2(x, y).limit_length()

func _update_environment() -> void:
	for object_index in range(environment_objects.size()):
		var object := environment_objects[object_index]
		if not is_instance_valid(object):
			continue
		if not object.visible:
			continue
		var relative := object.global_position - ship.global_position
		if object_index < 300:
			if relative.z > 85.0:
				object.global_position = Vector3(randf_range(-360.0, 360.0), randf_range(-220.0, 220.0), ship.global_position.z - randf_range(800.0, 2200.0))
			continue
		var outside_bounds := absf(relative.x) > TUNNEL_HALF_WIDTH or absf(relative.y) > TUNNEL_HALF_HEIGHT or relative.z > 85.0 or relative.z < -(TUNNEL_LENGTH + 150.0)
		if outside_bounds:
			var meteor_number := object_index - 300
			var band := meteor_number / 24
			var spawn_z := -randf_range(250.0, TUNNEL_LENGTH - 50.0)
			if meteor_number % 3 == 0:
				spawn_z = -300.0 - float(band) * 150.0 - randf_range(0.0, 65.0)
			object.global_position = ship.global_position + Vector3(randf_range(-TUNNEL_HALF_WIDTH + 7.0, TUNNEL_HALF_WIDTH - 7.0), randf_range(-TUNNEL_HALF_HEIGHT + 6.0, TUNNEL_HALF_HEIGHT - 6.0), spawn_z)

func _update_camera(delta: float) -> void:
	# Chase the ship's position and heading, but derive camera-up from world-up.
	# A barrel roll can rotate the ship without rolling the player's viewpoint.
	var forward := -ship.global_basis.z.normalized()
	# Braking pitches the ship for visual feedback, but the chase camera ignores
	# that temporary nose movement so the horizon and viewing angle stay steady.
	var camera_forward := forward
	if named_maneuver_timer <= 0.0 and brake_pitch > 0.001:
		var ship_right := ship.global_basis.x.normalized()
		camera_forward = (Quaternion(ship_right, -brake_pitch) * forward).normalized()
	var camera_up := Vector3.UP - camera_forward * Vector3.UP.dot(camera_forward)
	if camera_up.length_squared() < 0.0001:
		camera_up = Vector3.FORWARD - camera_forward * Vector3.FORWARD.dot(camera_forward)
	camera_up = camera_up.normalized()
	var desired_basis := Basis.looking_at(camera_forward, camera_up)
	if named_maneuver_timer > 0.0:
		camera_rig.global_position = maneuver_camera_start_position
		camera_rig.global_basis = maneuver_camera_start_basis
		var zoom_progress := sin(PI * (1.0 - named_maneuver_timer / named_maneuver_duration))
		camera.position = maneuver_camera_base_position * (1.0 + zoom_progress)
	else:
		var follow_weight := 1.0 - exp(-8.0 * delta)
		camera_rig.global_position = camera_rig.global_position.lerp(ship.global_position, follow_weight)
		camera_rig.global_basis = camera_rig.global_basis.slerp(desired_basis, follow_weight)
		camera.position = maneuver_camera_base_position
		camera.look_at(ship.global_position + camera_forward * 18.0, camera_up)
	camera.fov = lerpf(68.0, 82.0, clampf(current_speed / (_get_effective_max_speed() * BOOST_SPEED_MULTIPLIER), 0.0, 1.0))

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "FlightHUD"
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# This HUD root covers the entire screen. It must not consume empty-space
	# touches, or _unhandled_input can never receive meteor-selection taps.
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	speed_label = _make_label("", 22)
	speed_label.position = Vector2(22.0, 18.0)
	speed_label.size = Vector2(360.0, 34.0)
	root.add_child(speed_label)

	flight_label = _make_label("", 17)
	flight_label.position = Vector2(22.0, 58.0)
	flight_label.size = Vector2(390.0, 60.0)
	root.add_child(flight_label)

	throttle_label = _make_label("", 17)
	throttle_label.position = Vector2(22.0, 124.0)
	throttle_label.size = Vector2(300.0, 30.0)
	root.add_child(throttle_label)

	hint_label = _make_label("DRAG STICK TO STEER  ·  Q/E ROLL  ·  R/F THROTTLE  ·  SPACE BRAKE  ·  SHIFT BOOST", 13)
	hint_label.position = Vector2(22.0, -62.0)
	hint_label.anchor_top = 1.0
	hint_label.anchor_bottom = 1.0
	hint_label.size = Vector2(650.0, 54.0)
	root.add_child(hint_label)

	_build_joystick(root)
	_add_hud_button_left(root, "−", Vector2(40.0, -320.0), _decrease_throttle)
	_add_hud_button_left(root, "+", Vector2(145.0, -320.0), _increase_throttle)
	_add_hud_button_near_stick(root, "BOOST", Vector2(190.0, -54.0), _activate_boost)
	_add_hud_button_near_stick(root, "BRAKE", Vector2(190.0, 6.0), _activate_brake)
	_add_speed_upgrade_button(root)
	_add_aerobatics_menu(root)
	_add_maneuver_slots(root)
	_build_area_gesture_overlay(root)
	campaign_status_label = _make_label("STAGE 1 / 8  ·  OUTER REACH", 14)
	campaign_status_label.position = Vector2(-220.0, 94.0)
	campaign_status_label.anchor_left = 0.5
	campaign_status_label.anchor_right = 0.5
	campaign_status_label.anchor_top = 0.0
	campaign_status_label.anchor_bottom = 0.0
	campaign_status_label.size = Vector2(440.0, 24.0)
	campaign_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(campaign_status_label)
	_build_targeting_reticle(root)
	_build_crash_overlay(root)
	_build_win_overlay(root)

func _build_carrier_deck() -> void:
	carrier_deck = Node3D.new()
	carrier_deck.name = "CarrierLaunchDeck"
	carrier_deck.position = Vector3(0.0, -4.0, 30.0)
	add_child(carrier_deck)
	var platform := _make_box(Vector3(0.0, -1.8, 0.0), Vector3(54.0, 3.6, 116.0), Color(0.12, 0.19, 0.27))
	platform.name = "FlightDeck"
	carrier_deck.add_child(platform)
	var runway := _make_box(Vector3(0.0, 0.12, -1.0), Vector3(17.0, 0.18, 108.0), Color(0.22, 0.31, 0.39))
	carrier_deck.add_child(runway)
	for side in [-1.0, 1.0]:
		var edge := _make_box(Vector3(side * 25.5, 0.35, 0.0), Vector3(1.0, 0.35, 112.0), Color(0.08, 0.72, 0.9))
		var edge_material := edge.material_override as StandardMaterial3D
		edge_material.emission_enabled = true
		edge_material.emission = Color(0.02, 0.42, 0.72)
		carrier_deck.add_child(edge)
	for stripe_index in range(9):
		var stripe := _make_box(Vector3(0.0, 0.24, 43.0 - float(stripe_index) * 11.0), Vector3(1.0, 0.08, 4.0), Color(0.82, 0.9, 0.96))
		carrier_deck.add_child(stripe)
	var launch_arrow := _make_box(Vector3(0.0, 0.25, -48.0), Vector3(4.0, 0.12, 8.0), Color(0.12, 0.85, 1.0))
	carrier_deck.add_child(launch_arrow)

func _build_launch_overlay(parent: Control) -> void:
	launch_overlay = Control.new()
	launch_overlay.name = "LaunchPreparation"
	launch_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	launch_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(launch_overlay)
	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.008, 0.025, 0.055, 0.78)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	launch_overlay.add_child(backdrop)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	launch_overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560.0, 430.0)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.018, 0.065, 0.11, 0.97)
	panel_style.border_color = Color(0.12, 0.72, 0.95, 1.0)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(14)
	panel.add_theme_stylebox_override("panel", panel_style)
	center.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	content.add_theme_constant_override("margin_left", 22)
	content.add_theme_constant_override("margin_right", 22)
	content.add_theme_constant_override("margin_top", 18)
	content.add_theme_constant_override("margin_bottom", 18)
	panel.add_child(content)
	var title := _make_label("CARRIER FLIGHT DECK", 27)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(title)
	var subtitle := _make_label("CONFIGURE THREE HOT BUTTONS BEFORE LAUNCH", 14)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(subtitle)
	var choices := ["BARREL ROLL", "AILERON ROLL", "SCISSORS", "HIGH YO-YO", "LOW YO-YO", "PUGACHEV'S COBRA", "SNAP ROLL"]
	var defaults := ["BARREL ROLL", "HIGH YO-YO", "PUGACHEV'S COBRA"]
	for slot_index in range(3):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		content.add_child(row)
		var label := _make_label("HOT BUTTON  " + str(slot_index + 1), 15)
		label.custom_minimum_size = Vector2(145.0, 44.0)
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(label)
		var selector := OptionButton.new()
		selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		selector.custom_minimum_size = Vector2(300.0, 44.0)
		for maneuver_name in choices:
			selector.add_item(maneuver_name)
		selector.select(choices.find(defaults[slot_index]))
		selector.item_selected.connect(_on_launch_selection_changed)
		row.add_child(selector)
		launch_selectors.append(selector)
	var launch_button := Button.new()
	launch_button.text = "LAUNCH"
	launch_button.custom_minimum_size = Vector2(240.0, 62.0)
	launch_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	launch_button.add_theme_font_size_override("font_size", 25)
	launch_button.pressed.connect(_begin_launch)
	content.add_child(launch_button)
	var note := _make_label("Your three selections become the on-screen quick controls.", 12)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(note)
	_on_launch_selection_changed(0)

func _on_launch_selection_changed(_index: int) -> void:
	for i in range(launch_selectors.size()):
		var selected := launch_selectors[i].get_item_text(launch_selectors[i].selected)
		maneuver_slot_values[i] = selected
	_refresh_maneuver_slots()

func _begin_launch() -> void:
	if launched or launch_timer > 0.0:
		return
	_on_launch_selection_changed(0)
	launch_overlay.visible = false
	if is_instance_valid(minimap_container):
		minimap_container.visible = false
	launch_start_position = ship.global_position
	launch_timer = 2.4

func _update_launch_animation(delta: float) -> void:
	launch_timer = maxf(0.0, launch_timer - delta)
	var progress := 1.0 - launch_timer / 2.4
	var eased := progress * progress * (3.0 - 2.0 * progress)
	ship.global_position = launch_start_position + Vector3(0.0, 1.8 * sin(progress * PI), -82.0 * eased)
	ship.rotation.z = sin(progress * PI * 2.0) * 0.035
	camera_rig.global_position = ship.global_position
	camera_rig.global_basis = Basis.IDENTITY
	camera.look_at(ship.global_position + Vector3(0.0, 2.0, -18.0), Vector3.UP)
	if launch_timer <= 0.0:
		ship.rotation = Vector3.ZERO
		launched = true
		if is_instance_valid(carrier_deck):
			carrier_deck.queue_free()

func _build_win_overlay(parent: Control) -> void:
	win_overlay = Control.new()
	win_overlay.name = "WinOverlay"
	win_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	win_overlay.visible = false
	win_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(win_overlay)
	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.015, 0.035, 0.07, 0.90)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	win_overlay.add_child(backdrop)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	win_overlay.add_child(center)
	var title := Label.new()
	title.text = "YOU WIN"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 52)
	title.add_theme_color_override("font_color", Color(1.0, 0.82, 0.28))
	center.add_child(title)

func _build_weapon_display() -> void:
	weapon_beam = MeshInstance3D.new()
	weapon_beam.name = "NoseGunTracer"
	var beam_mesh := BoxMesh.new()
	beam_mesh.size = Vector3(0.075, 0.075, 1.0)
	weapon_beam.mesh = beam_mesh
	var beam_material := StandardMaterial3D.new()
	beam_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_material.albedo_color = Color(0.25, 0.92, 1.0)
	beam_material.emission_enabled = true
	beam_material.emission = Color(0.12, 0.8, 1.0) * 3.0
	weapon_beam.material_override = beam_material
	weapon_beam.visible = false
	add_child(weapon_beam)

func _build_area_gesture_overlay(parent: Control) -> void:
	area_gesture_overlay = AreaGestureOverlay.new()
	area_gesture_overlay.name = "AreaStrikeGesture"
	area_gesture_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	area_gesture_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area_gesture_overlay.visible = true
	parent.add_child(area_gesture_overlay)
	area_status_label = _make_label("DRAW A CIRCLE TO AREA STRIKE  ·  15s COOLDOWN", 12)
	area_status_label.position = Vector2(-250.0, 18.0)
	area_status_label.anchor_left = 0.5
	area_status_label.anchor_right = 0.5
	area_status_label.anchor_top = 0.0
	area_status_label.anchor_bottom = 0.0
	area_status_label.size = Vector2(500.0, 28.0)
	area_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	area_status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(area_status_label)
	line_blast_status_label = _make_label("LINE BLAST  ·  SWIPE ACROSS METEORS", 11)
	line_blast_status_label.position = Vector2(-250.0, 47.0)
	line_blast_status_label.anchor_left = 0.5
	line_blast_status_label.anchor_right = 0.5
	line_blast_status_label.anchor_top = 0.0
	line_blast_status_label.anchor_bottom = 0.0
	line_blast_status_label.size = Vector2(500.0, 22.0)
	line_blast_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line_blast_status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(line_blast_status_label)
	mega_laser_status_label = _make_label("MEGA LASER  ·  PINCH TWO FINGERS INWARD", 11)
	mega_laser_status_label.position = Vector2(-250.0, 68.0)
	mega_laser_status_label.anchor_left = 0.5
	mega_laser_status_label.anchor_right = 0.5
	mega_laser_status_label.anchor_top = 0.0
	mega_laser_status_label.anchor_bottom = 0.0
	mega_laser_status_label.size = Vector2(500.0, 22.0)
	mega_laser_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mega_laser_status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(mega_laser_status_label)

func _toggle_area_strike_mode() -> void:
	if not launched or crashed or finished or area_strike_cooldown > 0.0:
		return
	area_strike_armed = not area_strike_armed
	if is_instance_valid(area_strike_button):
		area_strike_button.text = "AREA STRIKE  ·  DRAW" if area_strike_armed else "AREA STRIKE"
	if is_instance_valid(area_status_label):
		area_status_label.text = "DRAW A CLOSED CIRCLE AROUND TARGETS" if area_strike_armed else "AREA STRIKE  ·  READY"
	if is_instance_valid(area_gesture_overlay):
		area_gesture_overlay.visible = area_strike_armed
		area_gesture_overlay.queue_redraw()

func _get_current_pinch_distance() -> float:
	if mega_pinch_touches.size() < 2:
		return 0.0
	var pinch_ids := mega_pinch_touches.keys()
	return (mega_pinch_touches[pinch_ids[0]] as Vector2).distance_to(mega_pinch_touches[pinch_ids[1]] as Vector2)

func _update_mega_laser_countdown(delta: float) -> void:
	if mega_laser_countdown <= 0.0:
		return
	mega_laser_countdown = maxf(0.0, mega_laser_countdown - delta)
	if is_instance_valid(mega_laser_status_label):
		mega_laser_status_label.text = "MEGA LASER  ·  FIRING IN %.1f" % mega_laser_countdown
	if mega_laser_countdown <= 0.0:
		_fire_mega_laser()

func _fire_mega_laser() -> void:
	if not is_instance_valid(camera):
		return
	var ray_origin := camera.project_ray_origin(mega_pinch_target_screen)
	var ray_direction := camera.project_ray_normal(mega_pinch_target_screen).normalized()
	var targets: Array[Node3D] = []
	for object_index in range(300, environment_objects.size()):
		var meteor := environment_objects[object_index]
		if not is_instance_valid(meteor) or not meteor.visible:
			continue
		var to_meteor := meteor.global_position - ray_origin
		var along_ray := to_meteor.dot(ray_direction)
		if along_ray <= 0.0:
			continue
		var closest_point := ray_origin + ray_direction * along_ray
		var meteor_mesh := meteor.mesh as SphereMesh
		var meteor_radius := meteor_mesh.radius if meteor_mesh != null else 3.0
		if meteor.global_position.distance_to(closest_point) <= meteor_radius + 13.0:
			targets.append(meteor)
	for enemy_data in enemy_ships:
		var enemy: Node3D = enemy_data["node"]
		if not is_instance_valid(enemy) or not enemy.visible:
			continue
		var to_enemy := enemy.global_position - ray_origin
		var along_enemy := to_enemy.dot(ray_direction)
		if along_enemy > 0.0 and enemy.global_position.distance_to(ray_origin + ray_direction * along_enemy) <= 24.0:
			targets.append(enemy)
	for meteor in targets:
		if active_target == meteor:
			active_target = null
		_destroy_combat_target(meteor)
	if is_instance_valid(area_gesture_overlay):
		var viewport_center := get_viewport().get_visible_rect().size * 0.5
		area_gesture_overlay.show_blast(PackedVector2Array([viewport_center, mega_pinch_target_screen]))
	if is_instance_valid(mega_laser_status_label):
		mega_laser_status_label.text = "MEGA LASER  ·  %d TARGETS DESTROYED" % targets.size()

func _complete_line_blast() -> void:
	if area_gesture_points.size() < 2:
		return
	var path_length := 0.0
	for point_index in range(1, area_gesture_points.size()):
		path_length += area_gesture_points[point_index - 1].distance_to(area_gesture_points[point_index])
	if path_length < 80.0:
		return
	if is_instance_valid(area_gesture_overlay):
		area_gesture_overlay.show_blast(area_gesture_points)
	var targets: Array[Node3D] = []
	for object_index in range(300, environment_objects.size()):
		var meteor := environment_objects[object_index]
		if not is_instance_valid(meteor) or not meteor.visible or camera.is_position_behind(meteor.global_position):
			continue
		var projected := camera.unproject_position(meteor.global_position)
		var closest_distance := INF
		for point_index in range(1, area_gesture_points.size()):
			var start_point := area_gesture_points[point_index - 1]
			var end_point := area_gesture_points[point_index]
			var segment := end_point - start_point
			var segment_length_sq := segment.length_squared()
			var along := 0.0
			if segment_length_sq > 0.001:
				along = clampf((projected - start_point).dot(segment) / segment_length_sq, 0.0, 1.0)
			var nearest_point := start_point + segment * along
			closest_distance = minf(closest_distance, projected.distance_to(nearest_point))
		if closest_distance <= 27.0:
			targets.append(meteor)
	for enemy_data in enemy_ships:
		var enemy: Node3D = enemy_data["node"]
		if not is_instance_valid(enemy) or not enemy.visible or camera.is_position_behind(enemy.global_position):
			continue
		var projected_enemy := camera.unproject_position(enemy.global_position)
		var nearest := INF
		for point_index in range(1, area_gesture_points.size()):
			var segment := area_gesture_points[point_index] - area_gesture_points[point_index - 1]
			var along := 0.0
			if segment.length_squared() > 0.001:
				along = clampf((projected_enemy - area_gesture_points[point_index - 1]).dot(segment) / segment.length_squared(), 0.0, 1.0)
			nearest = minf(nearest, projected_enemy.distance_to(area_gesture_points[point_index - 1] + segment * along))
		if nearest <= 36.0:
			targets.append(enemy)
	for meteor in targets:
		if active_target == meteor:
			active_target = null
		_destroy_combat_target(meteor)
	if is_instance_valid(line_blast_status_label):
		line_blast_status_label.text = "LINE BLAST  ·  %d TARGETS HIT" % targets.size()

func _complete_area_strike() -> void:
	if area_strike_cooldown > 0.0:
		return
	if area_gesture_points.size() < 12:
		if is_instance_valid(area_status_label):
			area_status_label.text = "AREA STRIKE  ·  DRAW A LARGER CIRCLE"
		return
	var bounds := Rect2(area_gesture_points[0], Vector2.ZERO)
	for point in area_gesture_points:
		bounds = bounds.expand(point)
	var center := bounds.get_center()
	var radius := (bounds.size.x + bounds.size.y) * 0.25
	var closure_distance := area_gesture_points[0].distance_to(area_gesture_points[area_gesture_points.size() - 1])
	var path_length := 0.0
	for point_index in range(1, area_gesture_points.size()):
		path_length += area_gesture_points[point_index - 1].distance_to(area_gesture_points[point_index])
	if radius < 28.0 or closure_distance > maxf(64.0, radius * 0.65) or path_length < radius * 3.2:
		if is_instance_valid(area_status_label):
			area_status_label.text = "AREA STRIKE  ·  CLOSE THE CIRCLE"
		return
	var targets: Array[Node3D] = []
	for object_index in range(300, environment_objects.size()):
		var meteor := environment_objects[object_index]
		if not is_instance_valid(meteor) or not meteor.visible:
			continue
		if camera.is_position_behind(meteor.global_position):
			continue
		var projected := camera.unproject_position(meteor.global_position)
		if projected.distance_to(center) <= radius:
			targets.append(meteor)
	for enemy_data in enemy_ships:
		var enemy: Node3D = enemy_data["node"]
		if is_instance_valid(enemy) and enemy.visible and not camera.is_position_behind(enemy.global_position):
			if camera.unproject_position(enemy.global_position).distance_to(center) <= radius:
				targets.append(enemy)
	for meteor in targets:
		_launch_area_missile(meteor)
	area_strike_cooldown = AREA_STRIKE_COOLDOWN
	if is_instance_valid(area_status_label):
		area_status_label.text = "AREA STRIKE  ·  %d TARGETS MARKED  ·  15.0s" % targets.size()

func _launch_area_missile(meteor: Node3D) -> void:
	if not is_instance_valid(meteor) or not meteor.visible:
		return
	var missile := MeshInstance3D.new()
	missile.name = "AreaStrikeMissile"
	var missile_mesh := SphereMesh.new()
	missile_mesh.radius = 0.72
	missile_mesh.height = 1.9
	missile.mesh = missile_mesh
	var missile_material := StandardMaterial3D.new()
	missile_material.albedo_color = Color(0.2, 0.9, 1.0)
	missile_material.emission_enabled = true
	missile_material.emission = Color(0.08, 0.65, 1.0) * 3.0
	missile.material_override = missile_material
	add_child(missile)
	var target_position := meteor.global_position
	var launch_offset := camera.global_basis.y * 24.0 + camera.global_basis.x * randf_range(-8.0, 8.0)
	missile.global_position = target_position + launch_offset
	missile.look_at(target_position, Vector3.UP)
	var tween := create_tween()
	tween.tween_property(missile, "global_position", target_position, 0.48).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.tween_callback(Callable(self, "_area_missile_impact").bind(meteor, missile))

func _area_missile_impact(meteor: Node3D, missile: Node3D) -> void:
	if is_instance_valid(missile):
		missile.queue_free()
	if is_instance_valid(meteor) and meteor.visible:
		if active_target == meteor:
			active_target = null
		_destroy_combat_target(meteor)

func _build_targeting_reticle(parent: Control) -> void:
	target_reticle = TargetingReticle.new()
	target_reticle.name = "NoseGunTargetingEnvelope"
	target_reticle.size = Vector2(498.0, 498.0)
	target_reticle.position = Vector2(-249.0, -249.0)
	target_reticle.anchor_left = 0.5
	target_reticle.anchor_right = 0.5
	target_reticle.anchor_top = 0.5
	target_reticle.anchor_bottom = 0.5
	target_reticle.visible = false
	target_reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(target_reticle)
	weapon_status_label = _make_label("NOSE GUN  ·  TAP A METEOR TO LOCK", 12)
	weapon_status_label.anchor_left = 0.5
	weapon_status_label.anchor_right = 0.5
	weapon_status_label.anchor_top = 0.5
	weapon_status_label.anchor_bottom = 0.5
	weapon_status_label.offset_left = -210.0
	weapon_status_label.offset_right = 210.0
	weapon_status_label.offset_top = 257.0
	weapon_status_label.offset_bottom = 281.0
	weapon_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	weapon_status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(weapon_status_label)

func _build_crash_overlay(parent: Control) -> void:
	crash_overlay = Control.new()
	crash_overlay.name = "CrashOverlay"
	crash_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	crash_overlay.visible = false
	crash_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(crash_overlay)

	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.015, 0.025, 0.055, 0.90)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	crash_overlay.add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	crash_overlay.add_child(center)

	var content := VBoxContainer.new()
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 24)
	content.custom_minimum_size = Vector2(320.0, 150.0)
	center.add_child(content)

	var title := Label.new()
	title.text = "YOU CRASHED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", Color(1.0, 0.34, 0.28))
	content.add_child(title)

	var retry := Button.new()
	retry.text = "TRY AGAIN"
	retry.custom_minimum_size = Vector2(220.0, 62.0)
	retry.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	retry.add_theme_font_size_override("font_size", 24)
	retry.pressed.connect(_restart_run)
	content.add_child(retry)

func _select_target_at_screen_position(screen_position: Vector2) -> void:
	if not is_instance_valid(camera) or not is_instance_valid(target_reticle):
		return
	var viewport_center := get_viewport().get_visible_rect().size * 0.5
	var best_target: Node3D = null
	var best_distance := INF
	var forward := -ship.global_basis.z.normalized()
	for object_index in range(300, environment_objects.size()):
		var meteor := environment_objects[object_index]
		if not is_instance_valid(meteor) or not meteor.visible:
			continue
		# Selection is based on what the player actually tapped on screen.
		# Do not apply the gun's forward firing arc here: a meteor can be
		# selected anywhere inside the reticle and remain locked while out of range.
		var projected := camera.unproject_position(meteor.global_position)
		if not camera.is_position_behind(meteor.global_position) and projected.distance_to(viewport_center) <= 237.0:
			var meteor_mesh := meteor.mesh as SphereMesh
			# A generous touch hit area makes small/distant meteors selectable.
			var hit_radius := clampf((meteor_mesh.radius if meteor_mesh != null else 3.0) * 10.5, 30.0, 63.0)
			var tap_distance := projected.distance_to(screen_position)
			if tap_distance <= hit_radius and tap_distance < best_distance:
				best_distance = tap_distance
				best_target = meteor
	for enemy_data in enemy_ships:
		var enemy: Node3D = enemy_data["node"]
		if not is_instance_valid(enemy) or not enemy.visible:
			continue
		var enemy_position := enemy.global_position
		if camera.is_position_behind(enemy_position):
			continue
		var projected_enemy := camera.unproject_position(enemy_position)
		var enemy_hit_radius := 82.0 if bool(enemy_data.get("boss", false)) else 48.0
		var enemy_distance := projected_enemy.distance_to(screen_position)
		if projected_enemy.distance_to(viewport_center) <= 237.0 and enemy_distance <= enemy_hit_radius and enemy_distance < best_distance:
			best_distance = enemy_distance
			best_target = enemy
	active_target = best_target
	if is_instance_valid(target_reticle):
		target_reticle.is_locked = is_instance_valid(active_target)
		target_reticle.queue_redraw()

func _update_weapon(delta: float) -> void:
	if is_instance_valid(target_reticle):
		target_reticle.visible = true
	if not is_instance_valid(active_target) or not active_target.visible:
		active_target = null
		weapon_fire_timer = 0.0
		if is_instance_valid(weapon_beam):
			weapon_beam.visible = false
		if is_instance_valid(target_reticle):
			target_reticle.is_locked = false
			target_reticle.queue_redraw()
		if is_instance_valid(weapon_status_label):
			weapon_status_label.text = "NOSE GUN  ·  TAP A METEOR TO LOCK"
		return

	# The barrel stays fixed. The player aims by flying; the selected target
	# remains locked while outside the envelope, but firing pauses until it returns.
	var to_target := active_target.global_position - gun_pivot.global_position
	var distance := to_target.length()
	var forward := -ship.global_basis.z.normalized()
	var inside_forward_arc := distance > 0.1 and forward.dot(to_target.normalized()) >= cos(deg_to_rad(18.0))
	var projected := camera.unproject_position(active_target.global_position)
	var inside_screen_envelope := not camera.is_position_behind(active_target.global_position) and projected.distance_to(get_viewport().get_visible_rect().size * 0.5) <= 237.0
	var target_id := active_target.get_instance_id()
	var health := float(meteor_health.get(target_id, _get_combat_target_max_health(active_target)))
	if not inside_forward_arc or not inside_screen_envelope:
		if is_instance_valid(weapon_beam):
			weapon_beam.visible = false
		if is_instance_valid(weapon_status_label):
			weapon_status_label.text = "TARGET LOCKED  ·  OUT OF RANGE  ·  HULL %d%%" % int(ceil(health))
		return

	# Continuous automatic fire and continuous damage while the target is in range.
	health = maxf(0.0, health - 85.0 * delta)
	meteor_health[target_id] = health
	var muzzle := gun_barrel.to_global(Vector3(0.0, 0.0, -0.52))
	weapon_beam.global_position = (muzzle + active_target.global_position) * 0.5
	weapon_beam.look_at(active_target.global_position, Vector3.UP)
	weapon_beam.scale = Vector3.ONE
	weapon_beam.scale.z = distance
	weapon_beam.visible = true
	if is_instance_valid(weapon_status_label):
		weapon_status_label.text = "FIRING  ·  TARGET HULL %d%%" % int(ceil(health))
	if health <= 0.0:
		meteor_health.erase(target_id)
		_destroy_combat_target(active_target)
		active_target = null
		if is_instance_valid(weapon_beam):
			weapon_beam.visible = false
		if is_instance_valid(target_reticle):
			target_reticle.is_locked = false
			target_reticle.queue_redraw()
		if is_instance_valid(weapon_status_label):
			weapon_status_label.text = "TARGET DESTROYED  ·  TAP ANOTHER METEOR"

func _get_combat_target_max_health(target: Node3D) -> float:
	for enemy_data in enemy_ships:
		if enemy_data["node"] == target:
			return float(enemy_data.get("health", 100.0))
	return 100.0

func _destroy_combat_target(target: Node3D) -> void:
	if not is_instance_valid(target):
		return
	for enemy_data in enemy_ships:
		if enemy_data["node"] == target:
			target.visible = false
			meteor_health.erase(target.get_instance_id())
			if bool(enemy_data.get("boss", false)) and is_instance_valid(campaign_status_label):
				campaign_status_label.text = "BOSS DEFEATED  ·  SECTOR CLEARED"
			return
	_destroy_meteor(target)

func _destroy_meteor(meteor: Node3D) -> void:
	if not is_instance_valid(meteor):
		return
	var burst_position := meteor.global_position
	meteor.visible = false
	var effect := Node3D.new()
	effect.name = "MeteorDestructionBurst"
	add_child(effect)
	effect.global_position = burst_position
	var tween := create_tween()
	tween.set_parallel(true)
	for shard_index in range(8):
		var shard := MeshInstance3D.new()
		var shard_mesh := BoxMesh.new()
		var shard_size := randf_range(0.7, 1.5)
		shard_mesh.size = Vector3.ONE * shard_size
		shard.mesh = shard_mesh
		var shard_material := StandardMaterial3D.new()
		shard_material.albedo_color = Color(1.0, 0.38 + randf_range(0.0, 0.28), 0.08)
		shard_material.emission_enabled = true
		shard_material.emission = Color(1.0, 0.22, 0.035) * 2.2
		shard_material.roughness = 0.7
		shard.material_override = shard_material
		effect.add_child(shard)
		var direction := Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized()
		tween.tween_property(shard, "position", direction * randf_range(5.0, 11.0), 0.58).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween.tween_property(shard, "scale", Vector3.ZERO, 0.58).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(Callable(self, "_finish_meteor_destruction").bind(meteor, effect))

func _finish_meteor_destruction(meteor: Node3D, effect: Node3D) -> void:
	if is_instance_valid(effect):
		effect.queue_free()
	if not is_instance_valid(meteor) or not is_instance_valid(ship):
		return
	meteor.global_position = ship.global_position + Vector3(
		randf_range(-TUNNEL_HALF_WIDTH + 7.0, TUNNEL_HALF_WIDTH - 7.0),
		randf_range(-TUNNEL_HALF_HEIGHT + 6.0, TUNNEL_HALF_HEIGHT - 6.0),
		-randf_range(250.0, TUNNEL_LENGTH - 50.0)
	)
	meteor_health[meteor.get_instance_id()] = 100.0
	meteor.visible = true

func _check_meteor_collisions() -> bool:
	if crashed or finished or not is_instance_valid(ship):
		return crashed
	for object_index in range(300, environment_objects.size()):
		var meteor := environment_objects[object_index]
		if not is_instance_valid(meteor) or not meteor.visible:
			continue
		# A forgiving spherical collision envelope around the ship and each meteor.
		var meteor_mesh := meteor.mesh as SphereMesh
		var meteor_radius := meteor_mesh.radius if meteor_mesh != null else 3.0
		if meteor.global_position.distance_to(ship.global_position) <= 4.5 + meteor_radius:
			_trigger_crash()
			return true
	return false


func _check_campaign_gate_collisions() -> bool:
	for gate_data in campaign_gates:
		var gate: Node3D = gate_data["node"]
		if not is_instance_valid(gate) or not gate.visible:
			continue
		var relative := ship.global_position - gate.global_position
		if absf(relative.z) <= 5.5:
			if absf(relative.x) > float(gate_data["width"]) * 0.5 - 2.0 or absf(relative.y) > float(gate_data["height"]) * 0.5 - 2.0:
				_trigger_crash()
				return true
	return false

func _check_finish_line() -> bool:
	if finished or not is_instance_valid(ship):
		return finished
	if ship.global_position.z <= -FINISH_DISTANCE:
		_trigger_win()
		return true
	return false

func _trigger_win() -> void:
	finished = true
	boost_timer = 0.0
	brake_timer = 0.0
	for flame in boost_flames:
		flame.visible = false
	for flame in brake_flames:
		flame.visible = false
	if is_instance_valid(win_overlay):
		win_overlay.visible = true

func _trigger_crash() -> void:
	crashed = true
	boost_timer = 0.0
	brake_timer = 0.0
	for flame in boost_flames:
		flame.visible = false
	for flame in brake_flames:
		flame.visible = false
	if is_instance_valid(crash_overlay):
		crash_overlay.visible = true
	for projectile_data in enemy_projectiles:
		var bolt: Node3D = projectile_data["node"]
		if is_instance_valid(bolt):
			bolt.visible = false

func _restart_run() -> void:
	get_tree().reload_current_scene()

func _add_speed_upgrade_button(parent: Control) -> void:
	speed_upgrade_button = _make_speed_stage_button(parent, "SPEED UP  0/5", -260.0, _increase_max_speed)
	speed_upgrade_button.name = "ForwardSpeedUpgrade"
	maneuvering_speed_button = _make_speed_stage_button(parent, "MANEUVER  0/5", -84.0, _increase_maneuvering_speed)
	maneuvering_speed_button.name = "ManeuveringSpeedUpgrade"
	special_speed_button = _make_speed_stage_button(parent, "SPECIAL  0/5", 92.0, _increase_special_speed)
	special_speed_button.name = "SpecialManeuverSpeedUpgrade"

func _make_speed_stage_button(parent: Control, button_text: String, left_offset: float, callback: Callable) -> Button:
	var button := Button.new()
	button.text = button_text
	button.custom_minimum_size = Vector2(168.0, 48.0)
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_color", Color(0.88, 0.96, 1.0))
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.12, 0.22, 0.94)
	style.border_color = Color(0.2, 0.82, 1.0, 1.0)
	style.set_border_width_all(2)
	style.set_corner_radius_all(9)
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", style)
	button.add_theme_stylebox_override("pressed", style)
	button.add_theme_stylebox_override("disabled", style)
	button.pressed.connect(callback)
	button.anchor_left = 0.5
	button.anchor_right = 0.5
	button.offset_left = left_offset
	button.offset_right = left_offset + 168.0
	button.offset_top = 18.0
	button.offset_bottom = 66.0
	parent.add_child(button)
	return button

func _get_effective_max_speed() -> float:
	return BASE_MAX_SPEED * (1.0 + 0.2 * float(speed_upgrade_stage))

func _get_effective_maneuvering_speed_multiplier() -> float:
	return 1.0 + 0.2 * float(maneuvering_speed_stage)

func _get_effective_special_speed_multiplier() -> float:
	return 1.0 + 0.2 * float(special_speed_stage)

func _increase_max_speed() -> void:
	if speed_upgrade_stage < SPEED_UP_STAGES:
		speed_upgrade_stage += 1

func _increase_maneuvering_speed() -> void:
	if maneuvering_speed_stage < MANEUVERING_SPEED_STAGES:
		maneuvering_speed_stage += 1

func _increase_special_speed() -> void:
	if special_speed_stage < SPECIAL_SPEED_STAGES:
		special_speed_stage += 1

func _make_evasive_button(button_text: String) -> Button:
	var button := Button.new()
	button.text = button_text
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_color", Color(0.88, 0.96, 1.0))
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.12, 0.22, 0.94)
	style.border_color = Color(0.2, 0.82, 1.0, 1.0)
	style.set_border_width_all(2)
	style.set_corner_radius_all(9)
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", style)
	button.add_theme_stylebox_override("pressed", style)
	return button

func _add_aerobatics_menu(parent: Control) -> void:
	aerobatics_panel = VBoxContainer.new()
	aerobatics_panel.name = "AerobaticsMenu"
	aerobatics_panel.anchor_left = 1.0
	aerobatics_panel.anchor_right = 1.0
	aerobatics_panel.anchor_top = 0.0
	aerobatics_panel.anchor_bottom = 0.0
	aerobatics_panel.offset_left = -222.0
	aerobatics_panel.offset_right = -18.0
	aerobatics_panel.offset_top = 18.0
	aerobatics_panel.offset_bottom = 74.0
	parent.add_child(aerobatics_panel)
	var toggle := _make_evasive_button("AEROBATICS  +")
	toggle.custom_minimum_size = Vector2(204.0, 48.0)
	toggle.pressed.connect(_toggle_aerobatics_menu)
	aerobatics_panel.add_child(toggle)
	var scroll := ScrollContainer.new()
	scroll.name = "ManeuverScroll"
	scroll.custom_minimum_size = Vector2(204.0, 430.0)
	scroll.visible = false
	aerobatics_panel.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 5)
	scroll.add_child(list)
	var maneuvers := ["BARREL ROLL", "AILERON ROLL", "SCISSORS", "HIGH YO-YO", "LOW YO-YO", "PUGACHEV'S COBRA", "SNAP ROLL"]
	for maneuver_name in maneuvers:
		var button := ManeuverDragButton.new()
		button.maneuver_id = maneuver_name
		button.text = _get_maneuver_heading_icon(maneuver_name) + "  " + maneuver_name
		_style_maneuver_button(button)
		button.custom_minimum_size = Vector2(194.0, 42.0)
		button.pressed.connect(_start_named_maneuver.bind(maneuver_name))
		list.add_child(button)

func _style_maneuver_button(button: Button) -> void:
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_color", Color(0.88, 0.96, 1.0))
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.12, 0.22, 0.94)
	style.border_color = Color(0.2, 0.82, 1.0, 1.0)
	style.set_border_width_all(2)
	style.set_corner_radius_all(9)
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", style)
	button.add_theme_stylebox_override("pressed", style)

func _add_maneuver_slots(parent: Control) -> void:
	var caption := _make_label("HOT BUTTONS  ·  YOUR THREE SELECTED MANEUVERS", 12)
	caption.anchor_left = 0.5
	caption.anchor_right = 0.5
	caption.anchor_top = 1.0
	caption.anchor_bottom = 1.0
	caption.offset_left = -270.0
	caption.offset_right = 270.0
	caption.offset_top = -112.0
	caption.offset_bottom = -88.0
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(caption)
	for i in range(3):
		var slot := ManeuverSlotButton.new()
		slot.slot_index = i
		slot.drop_handler = Callable(self, "_handle_maneuver_drop")
		slot.text = "＋ EMPTY SLOT"
		slot.custom_minimum_size = Vector2(174.0, 48.0)
		_style_maneuver_button(slot)
		slot.anchor_left = 0.5
		slot.anchor_right = 0.5
		slot.anchor_top = 1.0
		slot.anchor_bottom = 1.0
		slot.offset_left = -270.0 + float(i) * 180.0
		slot.offset_right = -102.0 + float(i) * 180.0
		slot.offset_top = -82.0
		slot.offset_bottom = -34.0
		slot.pressed.connect(_press_maneuver_slot.bind(i))
		parent.add_child(slot)
		maneuver_slots.append(slot)

func _refresh_maneuver_slots() -> void:
	for i in range(maneuver_slots.size()):
		var maneuver_name: String = maneuver_slot_values[i]
		var slot := maneuver_slots[i] as ManeuverSlotButton
		slot.maneuver_id = maneuver_name
		if maneuver_name == "":
			slot.text = "＋ EMPTY SLOT"
		else:
			slot.text = _get_maneuver_heading_icon(maneuver_name) + "  " + maneuver_name

func _press_maneuver_slot(slot_index: int) -> void:
	if slot_index >= 0 and slot_index < maneuver_slot_values.size() and maneuver_slot_values[slot_index] != "":
		_start_named_maneuver(maneuver_slot_values[slot_index])

func _handle_maneuver_drop(data: Dictionary, target_slot: int) -> void:
	var maneuver_name: String = str(data.get("maneuver", ""))
	var source_slot: int = int(data.get("source_slot", -1))
	if maneuver_name == "" or target_slot < 0 or target_slot >= maneuver_slot_values.size():
		return
	if source_slot >= 0 and source_slot < maneuver_slot_values.size() and source_slot != target_slot:
		maneuver_slot_values[source_slot] = ""
	maneuver_slot_values[target_slot] = maneuver_name
	_refresh_maneuver_slots()

func _build_minimap() -> void:
	var layer := get_node_or_null("FlightHUD") as CanvasLayer
	if layer == null:
		return
	var root := layer.get_child(0) as Control
	minimap_container = Panel.new()
	minimap_container.name = "Rotatable3DMiniMap"
	minimap_container.visible = true
	minimap_container.position = Vector2(22.0, 170.0)
	minimap_container.size = Vector2(224.0, 176.0)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.015, 0.045, 0.09, 0.88)
	panel_style.border_color = Color(0.18, 0.72, 0.95, 0.95)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(8)
	minimap_container.add_theme_stylebox_override("panel", panel_style)
	root.add_child(minimap_container)
	var title := _make_label("3D SECTOR MAP  ·  DRAG TO ROTATE", 11)
	title.position = Vector2(8.0, 5.0)
	title.size = Vector2(208.0, 20.0)
	minimap_container.add_child(title)
	var viewport_container := SubViewportContainer.new()
	viewport_container.position = Vector2(5.0, 26.0)
	viewport_container.size = Vector2(210.0, 144.0)
	viewport_container.stretch = true
	minimap_container.add_child(viewport_container)
	minimap_viewport = SubViewport.new()
	minimap_viewport.size = Vector2i(420, 288)
	minimap_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	minimap_viewport.transparent_bg = true
	viewport_container.add_child(minimap_viewport)
	var map_world := Node3D.new()
	minimap_viewport.add_child(map_world)
	var map_light := DirectionalLight3D.new()
	map_light.rotation_degrees = Vector3(-45.0, -25.0, 0.0)
	map_world.add_child(map_light)
	minimap_camera_rig = Node3D.new()
	minimap_camera_rig.position = Vector3(0.0, 95.0, 520.0)
	map_world.add_child(minimap_camera_rig)
	var map_camera := Camera3D.new()
	map_camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	map_camera.fov = 62.0
	map_camera.current = true
	minimap_camera_rig.add_child(map_camera)
	map_camera.look_at(Vector3.ZERO, Vector3.UP)
	var ship_marker := MeshInstance3D.new()
	var ship_marker_mesh := BoxMesh.new()
	ship_marker_mesh.size = Vector3(9.0, 4.0, 20.0)
	ship_marker.mesh = ship_marker_mesh
	var ship_marker_material := StandardMaterial3D.new()
	ship_marker_material.albedo_color = Color(0.2, 0.95, 1.0)
	ship_marker_material.emission_enabled = true
	ship_marker_material.emission = Color(0.05, 0.55, 0.9)
	ship_marker.material_override = ship_marker_material
	map_world.add_child(ship_marker)
	for i in range(METEOR_COUNT):
		var marker := MeshInstance3D.new()
		var marker_mesh := SphereMesh.new()
		marker_mesh.radius = 2.5
		marker_mesh.height = 5.0
		marker.mesh = marker_mesh
		var marker_material := StandardMaterial3D.new()
		marker_material.albedo_color = Color(0.72, 0.78, 0.88)
		marker_material.emission_enabled = true
		marker_material.emission = Color(0.16, 0.24, 0.38)
		marker.material_override = marker_material
		map_world.add_child(marker)
		minimap_markers.append(marker)

func _update_minimap() -> void:
	if minimap_markers.is_empty() or not is_instance_valid(ship):
		return
	var meteor_index := 0
	for object_index in range(300, environment_objects.size()):
		if meteor_index >= minimap_markers.size():
			break
		var object := environment_objects[object_index]
		if not is_instance_valid(object) or not object.visible:
			minimap_markers[meteor_index].visible = false
			meteor_index += 1
			continue
		var local_offset := ship.global_basis.inverse() * (object.global_position - ship.global_position)
		minimap_markers[meteor_index].visible = true
		minimap_markers[meteor_index].position = Vector3(local_offset.x * 0.34, local_offset.y * 0.34, -local_offset.z * 0.20)
		meteor_index += 1
	while meteor_index < minimap_markers.size():
		minimap_markers[meteor_index].visible = false
		meteor_index += 1

func _get_maneuver_heading_icon(maneuver_name: String) -> String:
	# Arrow is relative to the ship's starting heading: up = same, down = reciprocal.
	if maneuver_name in ["IMMELMANN TURN", "SPLIT-S", "CHANDELLE", "WINGOVER", "HERBST", "REVERSE HALF-CUBAN EIGHT", "HAMMERHEAD TURN"]:
		return "↓"
	if maneuver_name == "VERTICAL ROLL":
		return "↘"
	return "↑"

func _toggle_aerobatics_menu() -> void:
	var scroll := aerobatics_panel.get_node_or_null("ManeuverScroll") as ScrollContainer
	if scroll:
		scroll.visible = not scroll.visible
		(aerobatics_panel.get_child(0) as Button).text = "AEROBATICS  -" if scroll.visible else "AEROBATICS  +"

func _start_named_maneuver(maneuver_name: String) -> void:
	if named_maneuver_timer > 0.0:
		return
	named_maneuver = maneuver_name
	named_maneuver_start_position = ship.global_position
	named_maneuver_start_rotation = ship.quaternion
	named_maneuver_start_forward = -ship.global_basis.z.normalized()
	named_maneuver_start_up = ship.global_basis.y.normalized()
	named_maneuver_start_right = ship.global_basis.x.normalized()
	named_maneuver_duration = 2.0
	if maneuver_name in ["BARREL ROLL", "AILERON ROLL"]:
		# Both rolls now share the same timing: barrel roll slowed by 25%,
		# with the aileron roll brought up to match.
		named_maneuver_duration = (2.0 / 3.0) * 1.25
	elif maneuver_name in ["SNAP ROLL", "PUGACHEV'S COBRA"]:
		named_maneuver_duration = 1.25
	elif maneuver_name in ["KULBIT", "FLAT SPIN", "TAIL SLIDE"]:
		named_maneuver_duration = 2.5
	elif maneuver_name in ["CHANDELLE", "WINGOVER", "SCISSORS"]:
		named_maneuver_duration = 2.8
	elif maneuver_name in ["HIGH YO-YO", "LOW YO-YO"]:
		named_maneuver_duration = 2.8 / 1.25
	# Special-speed stages accelerate the authored maneuver animation itself.
	named_maneuver_duration /= _get_effective_special_speed_multiplier()
	maneuver_camera_start_position = camera_rig.global_position
	maneuver_camera_start_basis = camera_rig.global_basis
	maneuver_camera_base_position = camera.position
	maneuver_path_scale = 0.70
	camera_rig.global_position = maneuver_camera_start_position
	camera_rig.global_basis = maneuver_camera_start_basis
	named_maneuver_timer = named_maneuver_duration

func _start_barrel_roll() -> void:
	_start_named_maneuver("BARREL ROLL")

func _update_named_maneuver(delta: float) -> void:
	var next_timer := maxf(0.0, named_maneuver_timer - delta)
	var t := 1.0 - next_timer / named_maneuver_duration
	var smooth_t := t * t * (3.0 - 2.0 * t)
	var side := 0.0
	var vertical := 0.0
	var forward_offset := 0.0
	var pitch := 0.0
	var yaw := 0.0
	var roll := 0.0
	match named_maneuver:
		"IMMELMANN TURN":
			# Ascending half-loop, followed by a half-roll to upright on the reciprocal heading.
			forward_offset = 18.0 * sin(PI * t)
			vertical = 18.0 * (1.0 - cos(PI * t))
			pitch = PI * t
			roll = PI * clampf((t - 0.72) / 0.28, 0.0, 1.0)
		"SPLIT-S":
			# Half-roll to inverted, then a descending half-loop to reciprocal upright flight.
			var roll_phase := clampf(t / 0.28, 0.0, 1.0)
			roll = PI * roll_phase
			var loop_phase := clampf((t - 0.28) / 0.72, 0.0, 1.0)
			forward_offset = 18.0 * sin(PI * loop_phase)
			vertical = -18.0 * (1.0 - cos(PI * loop_phase))
			pitch = PI * loop_phase
		"BARREL ROLL":
			# Forward-moving corkscrew: the flight path itself circles while the fuselage rolls.
			forward_offset = 24.0 * t
			side = 6.0 * (1.0 - cos(TAU * t))
			vertical = 3.0 * sin(TAU * t)
			roll = TAU * t
		"AILERON ROLL":
			forward_offset = 28.0 * t
			roll = TAU * t
		"LOOP":
			# A forward-progressing loop; the ship never travels backward along the corridor.
			forward_offset = 34.0 * t
			vertical = 18.0 * sin(TAU * t)
			pitch = TAU * t
		"SCISSORS":
			# Repeated crossing arcs; a second reference aircraft is needed for full tactical context.
			forward_offset = 22.0 * t
			side = 8.0 * sin(4.0 * PI * t)
			yaw = 0.45 * sin(4.0 * PI * t)
			roll = 0.35 * sin(4.0 * PI * t)
		"HIGH YO-YO":
			# Elevated offset arc, then a smooth return toward the notional reference line.
			forward_offset = 24.0 * t
			side = 10.0 * sin(PI * t)
			vertical = 12.0 * sin(PI * t)
			yaw = 0.55 * sin(PI * t)
			roll = -0.5 * sin(PI * t)
		"LOW YO-YO":
			forward_offset = 25.0 * t
			side = 12.0 * sin(PI * t)
			vertical = -8.0 * sin(PI * t)
			yaw = -0.6 * sin(PI * t)
			roll = 0.45 * sin(PI * t)
		"CHANDELLE":
			# Broad climbing turn: bank builds early and progressively rolls out as heading changes.
			forward_offset = 12.0 * t
			vertical = 22.0 * smooth_t
			yaw = PI * smooth_t
			roll = -0.65 * sin(PI * t)
			pitch = 0.55 * sin(PI * t)
		"WINGOVER":
			# Climb to a crest, sweep the nose through a reciprocal heading, then descend to entry height.
			vertical = 17.0 * sin(PI * t)
			forward_offset = 8.0 * sin(PI * t)
			yaw = PI * smooth_t
			roll = 0.9 * sin(PI * t)
			pitch = 0.45 * sin(TAU * t)
		"PUGACHEV'S COBRA":
			# Restore the original compact pitch-up and recovery motion.
			forward_offset = 7.0 * t
			pitch = 2.25 * pow(maxf(0.0, sin(PI * t)), 0.55)
			vertical = 2.0 * sin(PI * t)
		"HERBST":
			# Post-stall-style pitch-up and rapid vector/heading reversal; visual approximation only.
			vertical = 8.0 * sin(PI * t)
			side = 5.0 * sin(PI * t)
			pitch = 1.5 * sin(PI * t)
			yaw = PI * smooth_t
		"KULBIT":
			# Compact, tight-radius somersault rather than the broad standard loop.
			forward_offset = 5.0 * sin(TAU * t)
			vertical = 5.0 * (1.0 - cos(TAU * t))
			pitch = TAU * t
		"TAIL SLIDE":
			# Vertical rise, brief backward drift, nose-over, then return to level flight.
			if t < 0.35:
				var climb := t / 0.35
				vertical = 20.0 * climb
				pitch = -PI * 0.5 * climb
			elif t < 0.55:
				var slide := (t - 0.35) / 0.20
				vertical = 20.0 - 2.0 * slide
				forward_offset = -3.0 * slide
				pitch = -PI * 0.5 + PI * slide
			else:
				var recover := (t - 0.55) / 0.45
				vertical = 18.0 * (1.0 - recover)
				forward_offset = -3.0 * (1.0 - recover)
				pitch = PI * 0.5 * (1.0 - recover)
		"REVERSE HALF-CUBAN EIGHT":
			# Climb on a diagonal, roll through inverted, then curve down to level flight.
			if t < 0.42:
				forward_offset = 12.0 * t
				vertical = 18.0 * t
				pitch = -0.55 * t
				roll = PI * (t / 0.42)
			else:
				var finish := (t - 0.42) / 0.58
				forward_offset = 5.0 + 13.0 * sin(PI * finish * 0.5)
				vertical = 7.6 * (1.0 - finish) - 7.0 * sin(PI * finish * 0.5)
				pitch = -0.55 * (1.0 - finish)
				roll = PI * (1.0 - finish)
				yaw = PI * finish
		"VERTICAL ROLL":
			forward_offset = 3.0 * t
			vertical = 22.0 * t
			pitch = -1.35 * t
			roll = TAU * t
		"FLAT SPIN":
			# Descending, near-level autorotation with a controlled visual rollout.
			vertical = -11.0 * t
			side = 2.5 * sin(TAU * 2.0 * t)
			yaw = TAU * 2.0 * t
			pitch = 0.16 * (1.0 - smooth_t)
			roll = 0.12 * sin(TAU * 2.0 * t)
		"HAMMERHEAD TURN":
			# Vertical climb, pivot at the crest, vertical downline, then a quarter-loop exit.
			if t < 0.35:
				var climb := t / 0.35
				vertical = 20.0 * climb
				pitch = -PI * 0.5 * climb
			elif t < 0.52:
				vertical = 20.0
				pitch = -PI * 0.5
				yaw = PI * ((t - 0.35) / 0.17)
			elif t < 0.80:
				var dive := (t - 0.52) / 0.28
				vertical = 20.0 * (1.0 - dive)
				pitch = -PI * 0.5 + PI * dive
				yaw = PI
			else:
				var recover := (t - 0.80) / 0.20
				forward_offset = 6.0 * sin(PI * 0.5 * recover)
				vertical = -6.0 * (1.0 - cos(PI * 0.5 * recover))
				pitch = PI * 0.5 * (1.0 - recover)
				yaw = PI
		"SNAP ROLL":
			forward_offset = 18.0 * t
			var snap_phase := clampf(t / 0.48, 0.0, 1.0)
			roll = TAU * snap_phase
			yaw = 0.35 * sin(PI * snap_phase)
			pitch = 0.3 * sin(PI * snap_phase)
	var path_scale := 1.0 if named_maneuver == "PUGACHEV'S COBRA" else maneuver_path_scale
	var offset := (named_maneuver_start_forward * forward_offset + named_maneuver_start_up * vertical + named_maneuver_start_right * side) * path_scale
	ship.global_position = named_maneuver_start_position + offset
	var rotation_delta := Quaternion(Vector3.RIGHT, pitch) * Quaternion(Vector3.UP, yaw) * Quaternion(Vector3.FORWARD, roll)
	ship.quaternion = named_maneuver_start_rotation * rotation_delta
	named_maneuver_timer = next_timer
	if named_maneuver_timer <= 0.0:
		named_maneuver = ""
		camera.position = maneuver_camera_base_position

func _build_joystick(parent: Control) -> void:
	joystick_caption = _make_label("FLIGHT STICK", 11)
	joystick_caption.anchor_top = 0.5
	joystick_caption.anchor_bottom = 0.5
	joystick_caption.offset_left = 52.0
	joystick_caption.offset_right = 163.0
	joystick_caption.offset_top = -88.0
	joystick_caption.offset_bottom = -68.0
	joystick_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(joystick_caption)

	joystick_base = Panel.new()
	joystick_base.name = "TouchFlightStick"
	joystick_base.anchor_top = 0.5
	joystick_base.anchor_bottom = 0.5
	joystick_base.offset_left = 40.0
	joystick_base.offset_right = 175.0
	joystick_base.offset_top = -67.5
	joystick_base.offset_bottom = 67.5
	var base_style := StyleBoxFlat.new()
	base_style.bg_color = Color(0.025, 0.09, 0.16, 0.48)
	base_style.border_color = Color(0.25, 0.72, 0.92, 0.9)
	base_style.set_border_width_all(3)
	base_style.set_corner_radius_all(68)
	joystick_base.add_theme_stylebox_override("panel", base_style)
	parent.add_child(joystick_base)

	var axis_hint := _make_label("PITCH", 11)
	axis_hint.position = Vector2(42.0, 5.0)
	axis_hint.size = Vector2(50.0, 14.0)
	axis_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	joystick_base.add_child(axis_hint)
	var turn_hint := _make_label("TURN", 11)
	turn_hint.position = Vector2(44.0, 116.0)
	turn_hint.size = Vector2(46.0, 14.0)
	turn_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	joystick_base.add_child(turn_hint)

	joystick_knob = Panel.new()
	joystick_knob.name = "FlightStickKnob"
	joystick_knob.position = Vector2(45.75, 45.75)
	joystick_knob.size = Vector2(43.5, 43.5)
	var knob_style := StyleBoxFlat.new()
	knob_style.bg_color = Color(0.12, 0.58, 0.82, 0.95)
	knob_style.border_color = Color(0.72, 0.94, 1.0, 1.0)
	knob_style.set_border_width_all(2)
	knob_style.set_corner_radius_all(22)
	joystick_knob.add_theme_stylebox_override("panel", knob_style)
	joystick_base.add_child(joystick_knob)

func _make_label(text_value: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color(0.82, 0.94, 1.0))
	label.add_theme_color_override("font_shadow_color", Color(0.01, 0.03, 0.08, 0.95))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	return label

func _add_hud_button(parent: Control, text_value: String, bottom_right_offset: Vector2, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text_value
	button.custom_minimum_size = Vector2(122.0, 48.0)
	button.add_theme_font_size_override("font_size", 15)
	button.add_theme_color_override("font_color", Color(0.88, 0.96, 1.0))
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.12, 0.22, 0.92)
	style.border_color = Color(0.16, 0.68, 0.85, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(9)
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", style)
	button.add_theme_stylebox_override("pressed", style)
	button.pressed.connect(callback)
	button.anchor_left = 1.0
	button.anchor_right = 1.0
	button.anchor_top = 1.0
	button.anchor_bottom = 1.0
	button.offset_left = bottom_right_offset.x
	button.offset_right = bottom_right_offset.x + 122.0
	button.offset_top = bottom_right_offset.y
	button.offset_bottom = bottom_right_offset.y + 48.0
	parent.add_child(button)
	return button

func _add_hud_button_near_stick(parent: Control, text_value: String, center_offset: Vector2, callback: Callable) -> void:
	var button := Button.new()
	button.text = text_value
	button.custom_minimum_size = Vector2(122.0, 48.0)
	button.add_theme_font_size_override("font_size", 15)
	button.add_theme_color_override("font_color", Color(0.88, 0.96, 1.0))
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.12, 0.22, 0.92)
	style.border_color = Color(0.16, 0.68, 0.85, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(9)
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", style)
	button.add_theme_stylebox_override("pressed", style)
	button.pressed.connect(callback)
	button.anchor_left = 0.0
	button.anchor_right = 0.0
	button.anchor_top = 0.5
	button.anchor_bottom = 0.5
	button.offset_left = center_offset.x
	button.offset_right = center_offset.x + 122.0
	button.offset_top = center_offset.y
	button.offset_bottom = center_offset.y + 48.0
	parent.add_child(button)

func _add_hud_button_left(parent: Control, text_value: String, bottom_left_offset: Vector2, callback: Callable) -> void:
	var button := Button.new()
	button.text = text_value
	button.custom_minimum_size = Vector2(96.0, 44.0)
	button.add_theme_font_size_override("font_size", 22)
	button.add_theme_color_override("font_color", Color(0.88, 0.96, 1.0))
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.12, 0.22, 0.92)
	style.border_color = Color(0.16, 0.68, 0.85, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(9)
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", style)
	button.add_theme_stylebox_override("pressed", style)
	button.pressed.connect(callback)
	button.anchor_left = 0.0
	button.anchor_right = 0.0
	button.anchor_top = 0.5
	button.anchor_bottom = 0.5
	button.offset_left = bottom_left_offset.x
	button.offset_right = bottom_left_offset.x + 96.0
	button.offset_top = bottom_left_offset.y + 400.0
	button.offset_bottom = bottom_left_offset.y + 444.0
	parent.add_child(button)

func _update_area_strike_cooldown(delta: float) -> void:
	if area_strike_cooldown <= 0.0:
		return
	area_strike_cooldown = maxf(0.0, area_strike_cooldown - delta)
	if is_instance_valid(area_strike_button):
		area_strike_button.disabled = area_strike_cooldown > 0.0
		area_strike_button.text = "AREA STRIKE  %.1f" % area_strike_cooldown if area_strike_cooldown > 0.0 else "AREA STRIKE"
	if is_instance_valid(area_status_label):
		area_status_label.text = "AREA STRIKE  ·  COOLDOWN %.1fs" % area_strike_cooldown if area_strike_cooldown > 0.0 else "DRAW A CIRCLE TO AREA STRIKE  ·  READY"

func _update_hud() -> void:
	if not is_instance_valid(speed_label):
		return
	speed_label.text = "SPEED  %03d" % int(current_speed)
	var fuel_state := "FUEL  %d%%" % int(fuel)
	if fuel <= 0.0:
		fuel_state += "  ·  ENGINE OUT / GLIDING"
	elif fuel < 20.0:
		fuel_state += "  ·  LOW"
	flight_label.text = fuel_state + "\n" + ("VELOCITY  X %+.1f   Y %+.1f   Z %+.1f" % [velocity.x, velocity.y, velocity.z])
	throttle_label.text = "THROTTLE  %d%%   ·   MAX %03d" % [int(throttle * 100.0), int(_get_effective_max_speed())]
	if is_instance_valid(speed_upgrade_button):
		speed_upgrade_button.text = "SPEED UP  %d/5" % speed_upgrade_stage
		speed_upgrade_button.disabled = speed_upgrade_stage >= SPEED_UP_STAGES
	if is_instance_valid(maneuvering_speed_button):
		maneuvering_speed_button.text = "MANEUVER  %d/5" % maneuvering_speed_stage
		maneuvering_speed_button.disabled = maneuvering_speed_stage >= MANEUVERING_SPEED_STAGES
	if is_instance_valid(special_speed_button):
		special_speed_button.text = "SPECIAL  %d/5" % special_speed_stage
		special_speed_button.disabled = special_speed_stage >= SPECIAL_SPEED_STAGES
	if is_instance_valid(area_strike_button) and area_strike_cooldown > 0.0:
		area_strike_button.disabled = true
		area_strike_button.text = "AREA STRIKE  %.1f" % area_strike_cooldown

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			if minimap_touch_index < 0 and is_instance_valid(minimap_container) and minimap_container.get_global_rect().has_point(touch.position):
				minimap_touch_index = touch.index
				minimap_last_touch = touch.position
				get_viewport().set_input_as_handled()
			elif steering_touch_index < 0 and is_instance_valid(joystick_base) and joystick_base.get_global_rect().has_point(touch.position):
				steering_touch_index = touch.index
				steering_touch_origin = joystick_base.global_position + joystick_base.size * 0.5
				touch_steering = Vector2.ZERO
				joystick_knob.position = Vector2(45.75, 45.75)
				get_viewport().set_input_as_handled()
		else:
			if touch.index == minimap_touch_index:
				minimap_touch_index = -1
				get_viewport().set_input_as_handled()
			elif touch.index == steering_touch_index:
				steering_touch_index = -1
				touch_steering = Vector2.ZERO
				joystick_knob.position = Vector2(61.0, 61.0)
				get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == minimap_touch_index:
			var map_delta := drag.position - minimap_last_touch
			minimap_last_touch = drag.position
			minimap_camera_rig.rotate_y(-map_delta.x * 0.008)
			minimap_camera_rig.rotate_object_local(Vector3.RIGHT, -map_delta.y * 0.008)
			get_viewport().set_input_as_handled()
		elif drag.index == steering_touch_index:
			var drag_delta := drag.position - steering_touch_origin
			var stick_offset := drag_delta.limit_length(46.5)
			joystick_knob.position = Vector2(67.5, 67.5) + stick_offset - joystick_knob.size * 0.5
			if drag_delta.length() < 7.5:
				touch_steering = Vector2.ZERO
			else:
				touch_steering = Vector2(drag_delta.x, -drag_delta.y) / 46.5
				touch_steering = touch_steering.limit_length()
			get_viewport().set_input_as_handled()
	elif event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		var key := (event as InputEventKey).keycode
		if key == KEY_SHIFT:
			_activate_boost()
		elif key == KEY_B:
			_start_barrel_roll()

func _unhandled_input(event: InputEvent) -> void:
	if not launched or crashed or finished:
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			mega_pinch_touches[touch.index] = touch.position
			if mega_pinch_touches.size() >= 2:
				if not mega_pinch_active:
					var pinch_ids := mega_pinch_touches.keys()
					mega_pinch_start_distance = (mega_pinch_touches[pinch_ids[0]] as Vector2).distance_to(mega_pinch_touches[pinch_ids[1]] as Vector2)
					mega_pinch_active = true
					area_gesture_touch_index = -1
					area_gesture_points = PackedVector2Array()
					if is_instance_valid(area_gesture_overlay):
						area_gesture_overlay.points = PackedVector2Array()
						area_gesture_overlay.drawing = false
						area_gesture_overlay.queue_redraw()
				get_viewport().set_input_as_handled()
				return
			if area_gesture_touch_index < 0:
				area_gesture_touch_index = touch.index
			area_gesture_points = PackedVector2Array([touch.position])
			if is_instance_valid(area_gesture_overlay):
				area_gesture_overlay.points = area_gesture_points
				area_gesture_overlay.drawing = true
				area_gesture_overlay.queue_redraw()
			get_viewport().set_input_as_handled()
		elif not touch.pressed and mega_pinch_active:
			var pinch_valid := mega_pinch_start_distance - _get_current_pinch_distance() >= 45.0
			if mega_pinch_touches.size() >= 2:
				var pinch_ids_at_release := mega_pinch_touches.keys()
				mega_pinch_target_screen = ((mega_pinch_touches[pinch_ids_at_release[0]] as Vector2) + (mega_pinch_touches[pinch_ids_at_release[1]] as Vector2)) * 0.5
			elif mega_pinch_touches.size() == 1:
				mega_pinch_target_screen = mega_pinch_touches[mega_pinch_touches.keys()[0]]
			mega_pinch_touches.erase(touch.index)
			mega_pinch_active = false
			mega_pinch_touches.clear()
			if pinch_valid and mega_laser_countdown <= 0.0:
				mega_laser_countdown = 5.0
				if is_instance_valid(mega_laser_status_label):
					mega_laser_status_label.text = "MEGA LASER  ·  CHARGING 5.0"
			get_viewport().set_input_as_handled()
			return
		elif not touch.pressed and touch.index == area_gesture_touch_index:
			mega_pinch_touches.erase(touch.index)
			area_gesture_points.append(touch.position)
			var gesture_distance := 0.0
			for point_index in range(1, area_gesture_points.size()):
				gesture_distance += area_gesture_points[point_index - 1].distance_to(area_gesture_points[point_index])
			if area_gesture_points.size() >= 4 and gesture_distance >= 48.0:
				var bounds := Rect2(area_gesture_points[0], Vector2.ZERO)
				for gesture_point in area_gesture_points:
					bounds = bounds.expand(gesture_point)
				var gesture_radius := (bounds.size.x + bounds.size.y) * 0.25
				var closure_distance := area_gesture_points[0].distance_to(area_gesture_points[area_gesture_points.size() - 1])
				if gesture_radius >= 28.0 and closure_distance <= maxf(64.0, gesture_radius * 0.65):
					_complete_area_strike()
				else:
					_complete_line_blast()
			else:
				_select_target_at_screen_position(touch.position)
			area_gesture_touch_index = -1
			if is_instance_valid(area_gesture_overlay):
				area_gesture_overlay.drawing = false
				area_gesture_overlay.points = PackedVector2Array()
				area_gesture_overlay.queue_redraw()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if mega_pinch_active and mega_pinch_touches.has(drag.index):
			mega_pinch_touches[drag.index] = drag.position
			var pinch_ids := mega_pinch_touches.keys()
			mega_pinch_target_screen = ((mega_pinch_touches[pinch_ids[0]] as Vector2) + (mega_pinch_touches[pinch_ids[1]] as Vector2)) * 0.5
			get_viewport().set_input_as_handled()
			return
		if drag.index == area_gesture_touch_index:
			if area_gesture_points.is_empty() or area_gesture_points[area_gesture_points.size() - 1].distance_to(drag.position) >= 5.0:
				area_gesture_points.append(drag.position)
				if is_instance_valid(area_gesture_overlay):
					area_gesture_overlay.points = area_gesture_points
					area_gesture_overlay.queue_redraw()
			get_viewport().set_input_as_handled()

func _increase_throttle() -> void:
	throttle = minf(1.0, throttle + 0.1)

func _decrease_throttle() -> void:
	throttle = maxf(0.0, throttle - 0.1)

func _activate_boost() -> void:
	if fuel > 0.0:
		boost_timer = 1.8

func _activate_brake() -> void:
	brake_timer = 1.15
