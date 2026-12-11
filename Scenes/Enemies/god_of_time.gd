
class_name GodOfTime
extends Enemy

signal health_changed(current: int, maximum: int)
signal boss_defeated
signal beam_interrupted

@export_category("Boss Settings")
@export var time_per_hit: float = 3.0
@export var interruption_threshold: int = 8

@export_category("Sands of Time")
@export var sand_projectile_scene: PackedScene
@export var projectiles_per_volley: int = 12
@export var volley_count: int = 3
@export var volley_delay: float = 0.5
@export var volley_rotation: float = 15.0
@export var projectile_spawn_radius: float = 24.0

@export_category("Temporal Judgment")
@export var temporal_judgment_scene: PackedScene
@export var interruption_stun_duration: float = 2.0

@export_category("Attack Settings")
@export var attack_cooldown: float = 2.0
@export var initial_attack_delay: float = 2.0

@onready var health_bar: ProgressBar = (
	$BossHUD/BossHealthContainer/BossHealthBar
)

var is_charging_beam: bool = false
var interruption_damage: int = 0
var is_dead: bool = false
var is_stunned: bool = false
var was_beam_interrupted: bool = false

var active_beam: TemporalJudgment = null


func _ready() -> void:
	super._ready()

	health_changed.connect(update_health_bar)
	health_changed.emit(current_health, max_health)

	attack_loop()


func _process(_delta: float) -> void:
	if is_instance_valid(active_beam):
		if active_beam.is_firing:
			is_charging_beam = false


func attack_loop() -> void:
	await get_tree().create_timer(
		initial_attack_delay, false
	).timeout

	while not is_dead:
		await sands_of_time()

		if is_dead:
			return

		await get_tree().create_timer(
			attack_cooldown, false
		).timeout

		if is_dead:
			return

		await temporal_judgment()

		if is_dead:
			return

		if was_beam_interrupted:
			is_stunned = true

			await get_tree().create_timer(
				interruption_stun_duration, false
			).timeout

			is_stunned = false

		else:
			await get_tree().create_timer(
				attack_cooldown, false
			).timeout

func sands_of_time() -> void:
	if sand_projectile_scene == null:
		push_warning("Sand projectile scene not assigned")
		return

	print("SANDS OF TIME")

	for volley in range(volley_count):
		if is_dead:
			return

		var rotation_offset: float = deg_to_rad(
			volley_rotation * volley
		)

		for i in range(projectiles_per_volley):
			var angle: float = (
				TAU * float(i)
				/ float(projectiles_per_volley)
				+ rotation_offset
			)

			var direction := Vector2.from_angle(angle)

			spawn_sand_projectile(direction)

		if volley < volley_count - 1:
			await get_tree().create_timer(
				volley_delay, false
			).timeout


func spawn_sand_projectile(direction: Vector2) -> void:
	var projectile = sand_projectile_scene.instantiate()

	projectile.direction = direction
	projectile.shooter = self

	get_tree().current_scene.add_child(projectile)

	projectile.global_position = (
		global_position
		+ direction * projectile_spawn_radius
	)


func temporal_judgment() -> void:
	if temporal_judgment_scene == null:
		push_warning("Temporal Judgment scene not assigned")
		return

	print("TEMPORAL JUDGMENT CHARGING")

	is_charging_beam = true
	interruption_damage = 0
	was_beam_interrupted = false

	active_beam = (
		temporal_judgment_scene.instantiate()
		as TemporalJudgment
	)

	active_beam.position = Vector2.ZERO
	add_child(active_beam)

	await active_beam.attack_finished

	active_beam = null
	is_charging_beam = false
	interruption_damage = 0


func update_health_bar(current: int, maximum: int) -> void:
	health_bar.max_value = maximum
	health_bar.value = current


func take_damage(amount: int) -> void:
	if amount <= 0 or is_dead:
		return

	current_health = maxi(current_health - amount, 0)

	restore_time_on_hit()

	health_changed.emit(current_health, max_health)

	print("God of Time HP: ", current_health, "/", max_health)

	if current_health <= 0:
		die()
		return

	if is_beam_charging():
		interruption_damage += amount

		print(
			"Interruption progress: ",
			interruption_damage,
			"/",
			interruption_threshold)

		if interruption_damage >= interruption_threshold:
			interrupt_beam()


func is_beam_charging() -> bool:
	if not is_charging_beam:
		return false

	if not is_instance_valid(active_beam):
		return false

	return not active_beam.is_firing


func take_ranged_damage(amount: int) -> void:
	if is_dead:
		return

	if is_beam_charging():
		amount = 0
		print("LIGHTNING BLOCKED")
		return

	take_damage(amount)


func restore_time_on_hit() -> void:
	var game: Node = get_tree().current_scene

	if game != null and game.has_method("add_time"):
		game.add_time(time_per_hit)


func interrupt_beam() -> void:
	if not is_beam_charging():
		return

	is_charging_beam = false
	interruption_damage = 0
	was_beam_interrupted = true

	print("TEMPORAL JUDGMENT INTERRUPTED")

	beam_interrupted.emit()

	if is_instance_valid(active_beam):
		active_beam.cancel_attack()


func die() -> void:
	if is_dead:
		return

	is_dead = true
	is_charging_beam = false

	if is_instance_valid(active_beam):
		active_beam.cancel_attack()

	print("GOD OF TIME DEFEATED")

	boss_defeated.emit()

	queue_free()
