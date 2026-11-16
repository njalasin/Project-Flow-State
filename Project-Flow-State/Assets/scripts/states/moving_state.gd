##
## Moving State Script
## This script is the state that processes when the player is accelerating on the x or z axis
##

extends PlayerState

func _on_moving_state_entered():
	player_controller.state_chart.send_event("onWalking")

func _on_moving_state_physics_processing(delta: float) -> void:
	if player_controller._input_dir.length() == 0 and player_controller.velocity.length() < 0.5:
		player_controller.state_chart.send_event("onIdle")
		
	if Input.is_action_pressed("sprint") and player_controller.is_on_floor():
		player_controller.state_chart.send_event("onSprinting")
