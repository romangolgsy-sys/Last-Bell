func _handle_movement(delta: float) -> void:
	if _is_sliding:
		return
	var input_dir := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
	)
	if input_dir.length() > 1.0:
		input_dir = input_dir.normalized()
	var direction := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
	var target_speed := walk_speed
	if _is_crouching:
		target_speed = crouch_speed
	elif _can_sprint() and Input.is_action_pressed("sprint"):
		target_speed = sprint_speed
	elif Input.is_action_pressed("move_forward"):
		target_speed = run_speed
	var inv := get_node_or_null("Inventory") as Inventory
	if inv and inv.is_overburdened():
		target_speed *= Inventory.OVERWEIGHT_SPEED_MULT
	var target_vel := direction * target_speed
	if is_on_floor():
		if target_vel.length() < 0.01:
			velocity.x = move_toward(velocity.x, 0.0, friction_ground * delta)
			velocity.z = move_toward(velocity.z, 0.0, friction_ground * delta)
		else:
			velocity.x = move_toward(velocity.x, target_vel.x, accel_ground * delta)
			velocity.z = move_toward(velocity.z, target_vel.z, accel_ground * delta)
	else:
		velocity.x = move_toward(velocity.x, target_vel.x, accel_air * air_control * delta)
		velocity.z = move_toward(velocity.z, target_vel.z, accel_air * air_control * delta)
