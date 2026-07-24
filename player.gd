extends CharacterBody2D

@export var speed = 200
@export var jump_force = -400
@export var gravity = 800

# Health
@export var max_health = 100.0

# Combat
@export var light_attack_damage = 10
@export var heavy_attack_damage = 20
@export var light_attack_duration = 0.3
@export var heavy_attack_duration = 0.4
@export var attack_cooldown = 0.2
@export var hit_knockback = 200

# Evolution Energy
@export var max_evolution_energy = 100.0
@export var shield_energy_cost = 20.0
@export var energy_regeneration_rate = 15.0
@export var shield_duration = 0.5
@export var evolution_duration = 0.5
@export var invincibility_duration = 0.3

var facing_right = true
var is_attacking = false
var is_blocking = false
var is_shielding = false
var is_using_evolution = false
var is_invincible = false
var attack_timer = 0.0
var current_evolution_energy = 0.0
var energy_regen_timer = 0.0
var absorbed_evolutions = []
var current_health = 0.0
var enemies_hit_this_attack = []

func _ready():
	current_evolution_energy = max_evolution_energy
	current_health = max_health
	add_to_group("player")
	
	# Connect attack area to detect enemies
	if $AttackArea:
		$AttackArea.area_entered.connect(_on_attack_area_entered)

func _on_attack_area_entered(area: Area2D):
	if is_attacking and area.is_in_group("enemy"):
		# Only hit each enemy once per attack
		if area not in enemies_hit_this_attack:
			var damage = heavy_attack_damage if is_attacking == "heavy" else light_attack_damage
			if area.has_method("take_damage"):
				area.take_damage(damage)
				# Apply knockback
				if area.has_method("apply_knockback"):
					var knockback_direction = 1 if facing_right else -1
					area.apply_knockback(knockback_direction * hit_knockback)
			enemies_hit_this_attack.append(area)
			print("Hit enemy: %s for %.1f damage!" % [area.name, damage])

func _physics_process(delta):
	# Only allow movement if not attacking, blocking, shielding, or using evolution
	if not is_attacking and not is_blocking and not is_shielding and not is_using_evolution:
		# Horizontal movement
		var input = Input.get_axis("ui_left", "ui_right")
		velocity.x = input * speed
		
		# Flip sprite based on direction
		if input != 0:
			facing_right = input > 0
			$Sprite2D.flip_h = !facing_right
	else:
		# Stop horizontal movement during any action
		velocity.x = 0
	
	# Gravity and jump
	if not is_on_floor():
		velocity.y += gravity * delta
	
	if Input.is_action_just_pressed("ui_accept") and is_on_floor() and not is_attacking and not is_blocking and not is_shielding and not is_using_evolution:
		velocity.y = jump_force
	
	# Block (Arrow Down)
	if Input.is_action_pressed("ui_down"):
		is_blocking = true
	else:
		is_blocking = false
	
	# Shield (S key) - Absorb projectiles
	if Input.is_action_just_pressed("shield") and not is_attacking and not is_using_evolution:
		if current_evolution_energy >= shield_energy_cost:
			current_evolution_energy -= shield_energy_cost
			energy_regen_timer = 0.5  # Delay before regen starts
			activate_shield()
		else:
			print("Not enough evolution energy!")
	
	# Use Evolution (D key)
	if Input.is_action_just_pressed("use_evolution") and not is_attacking and not is_shielding:
		if absorbed_evolutions.size() > 0 and current_evolution_energy > 0:
			use_stored_evolution()
		else:
			print("No evolutions stored or no energy!")
	
	# Light Attack (W key)
	if Input.is_action_just_pressed("light_attack") and not is_attacking and not is_blocking and not is_shielding and not is_using_evolution:
		perform_attack("light")
	
	# Heavy Attack (A key)
	if Input.is_action_just_pressed("heavy_attack") and not is_attacking and not is_blocking and not is_shielding and not is_using_evolution:
		perform_attack("heavy")
	
	# Update evolution energy regeneration
	if energy_regen_timer > 0:
		energy_regen_timer -= delta
	elif current_evolution_energy < max_evolution_energy:
		current_evolution_energy = min(current_evolution_energy + energy_regeneration_rate * delta, max_evolution_energy)
	
	move_and_slide()

func perform_attack(attack_type: String):
	var damage = light_attack_damage if attack_type == "light" else heavy_attack_damage
	var duration = light_attack_duration if attack_type == "light" else heavy_attack_duration
	
	is_attacking = attack_type
	enemies_hit_this_attack.clear()  # Reset hit list for this attack
	print("%s performed %s attack! Damage: %.1f" % [name, attack_type, damage])
	
	# Visual feedback - flash sprite
	$Sprite2D.modulate = Color.YELLOW
	
	await get_tree().create_timer(duration).timeout
	$Sprite2D.modulate = Color.WHITE
	is_attacking = false

func activate_shield():
	is_shielding = true
	$Sprite2D.modulate = Color.CYAN
	print("SHIELD ACTIVATED! Energy: %.1f / %.1f" % [current_evolution_energy, max_evolution_energy])
	
	await get_tree().create_timer(shield_duration).timeout
	$Sprite2D.modulate = Color.WHITE
	is_shielding = false

func use_stored_evolution():
	is_using_evolution = true
	var evolution = absorbed_evolutions.pop_front()
	print("Using stored evolution: %s" % evolution)
	
	# Visual feedback
	$Sprite2D.modulate = Color.MAGENTA
	
	await get_tree().create_timer(evolution_duration).timeout
	$Sprite2D.modulate = Color.WHITE
	is_using_evolution = false

func absorb_evolution(evolution_name: String):
	absorbed_evolutions.append(evolution_name)
	print("Absorbed evolution: %s (Total: %d)" % [evolution_name, absorbed_evolutions.size()])

func apply_knockback(knockback_force: float):
	velocity.x = knockback_force

func get_evolution_energy_percent() -> float:
	return current_evolution_energy / max_evolution_energy

func get_stored_evolutions_count() -> int:
	return absorbed_evolutions.size()

func take_damage(damage: float):
	if is_invincible or is_shielding:
		print("Damage blocked! (invincible or shielding)")
		return
	
	current_health -= damage
	print("Carlos took %.1f damage! Health: %.1f / %.1f" % [damage, current_health, max_health])
	
	# Invincibility frames
	become_invincible()
	
	# Visual feedback - red flash
	$Sprite2D.modulate = Color.RED
	await get_tree().create_timer(0.1).timeout
	$Sprite2D.modulate = Color.WHITE
	
	if current_health <= 0:
		die()

func become_invincible():
	is_invincible = true
	await get_tree().create_timer(invincibility_duration).timeout
	is_invincible = false

func die():
	print("Carlos died!")
	queue_free()
