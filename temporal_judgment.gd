
class_name TemporalJudgment
extends Node2D

signal attack_finished

@export var charge_duration: float = 5.0
@export var lock_duration: float = 1.0
@export var beam_duration: float = 0.5
@export var beam_length: float = 400.0
@export var beam_width: float = 24.0
@export var time_penalty: float = 40.0

@onready var charge_line: Line2D = $ChargeLine
@onready var beam: Line2D = $Beam
@onready var hitbox: Area2D = $Hitbox
@onready var collision_shape: CollisionShape2D = $Hitbox/CollisionShape2D

var player: Node2D = null
var elapsed: float = 0.0
var is_firing: bool = false
var is_finished: bool = false
var player_hit: bool = false


func _ready() -> void:
	player = get_tree().get_first_node_in_group(
		"player"
	) as Node2D

	var points := PackedVector2Array([
		Vector2.ZERO,
		Vector2(beam_length, 0)
	])

	charge_line.points = points
	beam.points = points

	beam.width = beam_width

	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(
		beam_length,
		beam_width - 4.0
	)

	collision_shape.shape = rectangle
	collision_shape.position = Vector2(
		beam_length / 2.0, 0
	)

	charge_line.show()
	beam.hide()

	hitbox.monitoring = false
	hitbox.body_entered.connect(_on_body_entered)

	track_player()


func _process(delta: float) -> void:
	if is_finished:
		return

	elapsed += delta

	if is_firing:
		if elapsed >= beam_duration:
			finish_attack()
		return

	if elapsed < charge_duration - lock_duration:
		track_player()

	update_charge_visual()

	if elapsed >= charge_duration:
		fire_beam()


func track_player() -> void:
	if is_instance_valid(player):
		look_at(player.global_position)


func update_charge_visual() -> void:
	var progress: float = clampf(
		elapsed / charge_duration, 0.0, 1.0
	)

	charge_line.width = lerpf(2.0, 6.0, progress)

	var pulse: float = (
		sin(elapsed * (8.0 + progress * 20.0))
		+ 1.0
	) / 2.0

	charge_line.modulate.a = lerpf(0.4, 1.0, pulse)

	if elapsed >= charge_duration - lock_duration:
		charge_line.default_color = Color("#FF4444")
		charge_line.modulate.a = 1.0


func fire_beam() -> void:
	is_firing = true
	elapsed = 0.0

	charge_line.hide()
	beam.show()

	hitbox.set_deferred("monitoring", true)

	print("TEMPORAL JUDGMENT FIRED")


func _on_body_entered(body: Node2D) -> void:
	if not is_firing or is_finished or player_hit:
		return

	if not body.is_in_group("player"):
		return

	player_hit = true

	var game: Node = get_tree().current_scene

	if game.has_method("drain_time"):
		game.drain_time(time_penalty)

	print("TEMPORAL JUDGMENT HIT PLAYER")


func cancel_attack() -> void:
	finish_attack()


func finish_attack() -> void:
	if is_finished:
		return

	is_finished = true

	charge_line.hide()
	beam.hide()

	hitbox.set_deferred("monitoring", false)

	attack_finished.emit()

	queue_free()
