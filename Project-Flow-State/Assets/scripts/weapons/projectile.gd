##
## Projectile Script
## This script allows projectiles to be fired from any weapon and handles when they appear and disappear
##
##

class_name Projectile extends Area3D

const CRIT_SHAPE := "Crit Collider"
const BODY_SHAPE := "Body Collider"
const MARKER_SIZE := 0.1

var velocity : Vector3
var damage : float
var crit_damage : float
var exclude : Array[RID] = []  # Optional: bodies to ignore (e.g. the shooter)

func _ready() -> void:
	get_tree().create_timer(3.0).timeout.connect(queue_free)

func _physics_process(delta: float) -> void:
	var from := global_position
	var to := from + velocity * delta

	# Sweep from where we are to where we're about to be
	var query := PhysicsRayQueryParameters3D.create(from, to, collision_mask, exclude)
	var result := get_world_3d().direct_space_state.intersect_ray(query)

	if result.is_empty():
		global_position = to
	else:
		_on_hit(result)

func setup(vel: Vector3, dmg: float, crit_dmg: float) -> void:
	velocity = vel
	damage = dmg
	crit_damage = crit_dmg

func _on_hit(result: Dictionary) -> void:
	set_physics_process(false)  # Make sure we only hit once
	var hit_pos: Vector3 = result.position
	var hit_normal: Vector3 = result.normal
	var body: Object = result.collider

	global_position = hit_pos
	_spawn_impact_marker(hit_pos, hit_normal)

	var shape_name := _get_shape_name(body, result.shape)
	var is_crit := shape_name == CRIT_SHAPE
	var is_body := shape_name == BODY_SHAPE

	if is_crit or is_body:
		print("Projectile hit: ", body.name, " | Shape: ", shape_name, " at ", hit_pos)
		var health_component = body.get_node_or_null("HealthComponent")
		if health_component and health_component.has_method("take_damage"):
			health_component.take_damage(crit_damage if is_crit else damage, self)

	queue_free()

func _get_shape_name(body: Object, shape_index: int) -> String:
	if not body is CollisionObject3D:
		return ""
	var owner_id: int = body.shape_find_owner(shape_index)
	var shape_node := body.shape_owner_get_owner(owner_id) as Node
	return shape_node.name if shape_node else ""

func _spawn_impact_marker(pos: Vector3, normal: Vector3) -> void:
	var marker := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3.ONE * MARKER_SIZE
	marker.mesh = box

	var material := StandardMaterial3D.new()
	material.albedo_color = Color.RED
	marker.set_surface_override_material(0, material)

	get_tree().current_scene.add_child(marker)
	# Push the marker out along the surface normal so it sits on the surface, not in it
	marker.global_position = pos + normal * (MARKER_SIZE * 0.5)

	get_tree().create_timer(2.0).timeout.connect(marker.queue_free)
