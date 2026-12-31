##
## Airborne State Script
## This script is to be attached to a state machine and act as the state in which the player is
## either falling or jumping
##

extends PlayerState

func _on_airborne_state_physics_processing(delta: float) -> void:
	if player_controller.is_on_floor():
		if player_controller.check_fall_speed():
			player_controller.camera_effects.add_fall_kick(2.0)
		player_controller.state_chart.send_event("onIdle")
	else:
		player_controller._current_fall_velocity = player_controller.velocity.y
