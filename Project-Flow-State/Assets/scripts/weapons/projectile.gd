##
## Projectile Script
## This script allows projectiles to be fired from any weapon and handles when they appear and disappear
##
##

class_name Projectile extends Area3D

const CRIT_SHAPE := "Crit Collider"
const BODY_SHAPE := "Body Collider"

var velocity : Vector3
var damage : float
var crit_damage : float
var _hit := false

func _ready() -> void:
	body_shape_entered.connect(_on_body_shape_entered)
	get_tree().create_timer(3.0).timeout.connect(queue_free)

func _physics_process(delta: float) -> void:
	global_position += velocity * delta

func setup(vel: Vector3, dmg: float, crit_dmg: float) -> void:
	velocity = vel
	damage = dmg
	crit_damage = crit_dmg

func _on_body_shape_entered(body_rid: RID, body: Node3D, body_shape_index: int, local_shape_index: int) -> void:
	if _hit:  # Several shapes can overlap in the same frame; only count one hit
		return

	var shape_name := _get_shape_name(body, body_shape_index)

	# Ignore anything that isn't one of the enemy hitboxes (walls, floors, etc.)
	# but still remove the projectile on impact.
	var is_crit := shape_name == CRIT_SHAPE
	var is_body := shape_name == BODY_SHAPE

	if not is_crit and not is_body:
		_hit = true
		queue_free()
		return

	_hit = true
	print("Projectile hit: ", body.name, " | Shape: ", shape_name, " at ", global_position)
	_spawn_impact_marker(global_position)

	var health_component = body.get_node_or_null("HealthComponent")
	if health_component and health_component.has_method("take_damage"):
		health_component.take_damage(crit_damage if is_crit else damage, self)

	queue_free()

func _get_shape_name(body: Node3D, shape_index: int) -> String:
	if not body is CollisionObject3D:
		return ""
	var owner_id: int = body.shape_find_owner(shape_index)
	var shape_node := body.shape_owner_get_owner(owner_id) as Node
	return shape_node.name if shape_node else ""

func _spawn_impact_marker(position: Vector3) -> void:
	var marker = MeshInstance3D.new()
	var box = BoxMesh.new()
	box.size = Vector3(0.1, 0.1, 0.1)
	marker.mesh = box

	var material = StandardMaterial3D.new()
	material.albedo_color = Color.RED
	marker.set_surface_override_material(0, material)

	get_tree().current_scene.add_child(marker)
	marker.global_position = position

	get_tree().create_timer(2.0).timeout.connect(marker.queue_free)
