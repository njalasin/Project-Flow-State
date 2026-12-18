##
## Game Manager Script
## This is a small script that allows for development shortcuts
##
##

class_name GameManager extends Node

@export var enemyToSpawn: PackedScene

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("dev_exit"):
		get_tree().quit()
	if event.is_action_pressed("dev_reload"):
		get_tree().reload_current_scene()
	if event.is_action_pressed("test"):
		for i in 5:
			var instance = enemyToSpawn.instantiate()
	
			# Pick random X and Z coordinates
			var random_x = randf_range(-10.0, 10.0)
			var random_z = randf_range(-10.0, 10.0)
			instance.position = Vector3(random_x, 0.0, random_z)
			
			await get_tree().create_timer(0.5).timeout
			add_child(instance)
