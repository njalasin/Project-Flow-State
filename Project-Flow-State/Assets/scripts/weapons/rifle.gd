extends Node3D

var anim: AnimationPlayer

const MAG_SIZE := 5
var ammo := MAG_SIZE

func _ready() -> void:
	# Search everything under this node, including inside imported scenes
	var players := find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		push_error("No AnimationPlayer found. Put aurora_rifle.glb under the node that has this script.")
		set_process_unhandled_input(false)
		return
	anim = players[0]
	anim.animation_finished.connect(_on_finished)
	# Pose the rifle at rest so the flash and spent cell start hidden
	anim.play("Fire")
	anim.seek(0.0, true)
	anim.stop(true)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("fire"):
		fire()
	elif event.is_action_pressed("reload"):
		reload()

func fire() -> void:
	if anim.is_playing():
		return
	if ammo <= 0:
		reload()
		return
	ammo -= 1
	anim.play("Fire")

func reload() -> void:
	if anim.is_playing() or ammo == MAG_SIZE:
		return
	anim.play("Reload")

func _on_finished(anim_name: StringName) -> void:
	if anim_name == &"Reload":
		ammo = MAG_SIZE
