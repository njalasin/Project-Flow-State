##
## Enemy Grunt Script
## This is the script that all "Grunt" enemies use for logic and AI
##

class_name EnemyGrunt extends EnemyBase

# Movement
@export var follow_speed: float = 3.0  # Max speed (units/sec) while chasing the player
@export var acceleration: float = 15.0 # How quickly the grunt speeds up toward its target velocity
@export var deceleration: float = 20.0 # How quickly the grunt slows down when it should stop

# Node references
@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D               # Handles pathfinding and avoidance
@onready var state_chart: StateChart = $StateChart                           # State machine driving AI behavior (idle/follow)
@onready var health_component = $HealthComponent                             # Tracks health and emits `died`
@onready var animation_player: AnimationPlayer = $GruntModel/AnimationPlayer # Direct clip playback on the model
@onready var anim_tree: AnimationTree = $AnimationTree                       # Blend trees / animation state machine

var target: Node3D                                     # The object this grunt chases
var anim_tree_state: AnimationNodeStateMachinePlayback # Used to switch animation states (e.g. "Follow")

# Called when the node enters the scene tree for the first time.
func _ready():
	
	super._ready() # Run the EnemyBase setup first

	target = get_tree().get_first_node_in_group("player") # Find Player (the first node in the "player" group)
	
	# Connect Signals
	health_component.died.connect(_on_health_component_died)   # Remove the grunt when health hits zero
	nav_agent.velocity_computed.connect(_on_velocity_computed) # Receive avoidance-adjusted velocity
	
	anim_tree_state = anim_tree["parameters/playback"] # Grab the playback object so we can travel between animation states
	
	await get_tree().process_frame                                             # Wait one frame so the AnimationTree is fully initialized, then start the idle
	anim_tree["parameters/Idle/TimeSeek/seek_request"] = randf_range(0.0, 1.0) # animation at a random point so groups of grunts don't animate in sync

func _physics_process(delta: float) -> void:
	# Apply gravity
	if not is_on_floor():
		velocity.y -= 20.0 * delta
		
	move_and_slide() # Move using the current velocity and handle collisions
	update_blends()  # Keep the animation blend in sync with movement speed

# Called when the grunt is alerted to the player; switches the state chart to the follow state
func on_triggered() -> void:
	state_chart.send_event("toFollow")

# Remove the grunt from the scene when it dies
func _on_health_component_died() -> void:
	queue_free()

# Called by NavigationAgent3D after it computes an avoidance-safe velocity.
# Smoothly steers the grunt's horizontal velocity toward it.
func _on_velocity_computed(safe_velocity: Vector3) -> void:
	
	# Keep the current vertical velocity so gravity isn't overwritten
	var target_velocity = Vector3(safe_velocity.x, velocity.y, safe_velocity.z)
	
	# Accelerate if there's meaningful movement, otherwise decelerate to a stop
	var accel = acceleration if safe_velocity.length() > 0.01 else deceleration
	velocity.x = move_toward(velocity.x, target_velocity.x, accel * get_physics_process_delta_time())
	velocity.z = move_toward(velocity.z, target_velocity.z, accel * get_physics_process_delta_time())

# Runs every physics frame while the StateChart is in the "follow" state
func _on_follow_state_physics_processing(delta):
	
	# Make sure the follow animation is playing
	if anim_tree_state.get_current_node() != "Follow":
		anim_tree_state.travel("Follow")
	
	# Nothing to chase if the player wasn't found
	if not target:
		return
	
	# Tell the navigation agent where to go (the player's current position)
	nav_agent.target_position = target.global_position
	
	# If we've reached the destination, stop moving and play the idle fighting animation
	if nav_agent.is_navigation_finished():
		nav_agent.velocity = Vector3.ZERO
		if animation_player and animation_player.current_animation != "Fighting Idle":
			animation_player.play("Fighting Idle")
		return
	
	# Get the next waypoint along the path and the direction toward it
	var next_pos = nav_agent.get_next_path_position()
	var direction = (next_pos - global_position).normalized()
	
	# Give the agent our desired velocity; with avoidance on, it returns a safe version
	# through the velocity_computed signal (handled in _on_velocity_computed)
	nav_agent.velocity = direction * follow_speed
	
	# If avoidance is off, no signal will fire, so apply movement directly
	if not nav_agent.avoidance_enabled:
		var target_velocity_x = direction.x * follow_speed
		var target_velocity_z = direction.z * follow_speed
		
		velocity.x = move_toward(velocity.x, target_velocity_x, acceleration * delta)
		velocity.z = move_toward(velocity.z, target_velocity_z, deceleration * delta)
	
	# Smoothly rotate to face the movement direction
	if direction.length() > 0.01:
		var target_rotation = atan2(direction.x, direction.z)
		rotation.y = lerp_angle(rotation.y, target_rotation, 5.0 * delta)

# Triggered when something enters the detection area; alerts the grunt if it's the player
func _on_detection_area_body_entered(body):
	
	if body.is_in_group("player"):
		on_triggered()

# Updates the animation blend between idle and chase based on current speed
func update_blends() -> void:
	
	var move_amount = velocity.length()
	
	# Normalize speed to a 0-1 range (0 = standing still, 1 = full follow speed)
	move_amount = remap(move_amount, 0.0, follow_speed, 0.0, 1.0)
	anim_tree["parameters/Follow/IdleChaseBlend/blend_position"] = move_amount
