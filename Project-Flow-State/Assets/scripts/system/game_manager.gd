##
## Game Manager Script
## This is a small script that allows for development shortcuts
##
##

class_name GameManager extends Node

@export var enemyToSpawn: PackedScene
@export var enemyToSpawn2: PackedScene

func _ready() -> void:
	await get_tree().create_timer(10.0).timeout
	spawn_enemies(enemyToSpawn, enemyToSpawn2)

func _physics_process(delta) -> void:
	pass

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("dev_exit"):
		get_tree().quit()
	if event.is_action_pressed("dev_reload"):
		get_tree().reload_current_scene()
	if event.is_action_pressed("test"):
		spawn_enemies(enemyToSpawn, enemyToSpawn2)

func spawn_enemies(enemy, enemy2) -> void:
	for i in 5:
			var instance = enemy.instantiate()
			var instance2 = enemy2.instantiate()
			
			# Pick random X and Z coordinates
			var random_x = randf_range(-10.0, 10.0)
			var random_z = randf_range(-10.0, 10.0)
			instance.position = Vector3(random_x, 0.0, random_z)
			instance2.position = Vector3(random_x, 0.0, random_z)
			
			await get_tree().create_timer(0.5).timeout
			var rand_enemy = randi_range(1,2)
			if rand_enemy == 1:
				add_child(instance)
			elif rand_enemy ==2:
				add_child(instance2)
