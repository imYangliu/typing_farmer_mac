class_name FarmActor
extends CharacterBody3D
const Harvest = preload("res://scripts/harvest_timing.gd")
const Sprite = preload("res://scripts/farmer_sprite.gd")
var appearance: FarmerSprite
var caption: Label3D
var work_progress: float = -1.0
var work_direction: Vector3 = Vector3.ZERO
var interaction_remaining: float = 0.0
var phase: float:
	get: return appearance.phase

func setup(is_worker: bool, title: String) -> void:
	collision_layer = 0
	collision_mask = 2
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var capsule = CollisionShape3D.new()
	var shape_ = CapsuleShape3D.new()
	shape_.radius = 0.22
	shape_.height = 0.7
	capsule.shape = shape_
	capsule.position.y = 0.38
	add_child(capsule)
	appearance = Sprite.new()
	add_child(appearance)
	appearance.setup(is_worker)
	caption = Label3D.new()
	caption.text = title
	caption.font_size = 24
	caption.pixel_size = 0.008
	caption.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	caption.modulate = Color("d4e4b4") if is_worker else Color("f5e6b8")
	caption.outline_size = 6
	caption.position.y = 2.0
	add_child(caption)

func animate_sprite(delta: float, traveled: Vector3) -> void:
	var pose: float = work_progress
	if interaction_remaining > 0:
		interaction_remaining = maxf(0,interaction_remaining-delta) if traveled.length() < .05 else 0
		if interaction_remaining > 0: pose = 1.0-interaction_remaining/Harvest.DURATION
	appearance.step(delta,traveled,pose,work_direction)

func interact_toward(target: Vector3) -> void:
	work_direction = target-position
	interaction_remaining = Harvest.DURATION
