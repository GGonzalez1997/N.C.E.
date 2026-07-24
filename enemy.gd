extends CharacterBody2D

@export var speed = 150
@export var jump_force = -400
@export var gravity = 800
@export var detection_range = 300
@export var attack_range = 80
@export var attack_cooldown = 1.5
@export var health = 50.0
@export var attack_damage = 5.0
@export var hit_knockback = 150
@export var invincibility_duration = 0.3

var player: Node2D = null
var facing_right = true
var is_attacking = false
var is_invincible = false
var attack_timer = 0.0
var current_health = 0.0

func _ready():
	current_health = health
	add_to_group("enemy")
	# Find the player in the scene
	player = get_tree().root.get_child(0).find_child("Carlos", true, false)
	if player:
		print("Enemy found player: %s" % player.name)

func _physics_process(delta):
	if not player:
		return
	
	var distance_to_player = global_position.distance_to(player.global_position)
	
	# Update attack cooldown
	if attack_timer > 0:
		attack_timer -= delta
	
	# Chase player if in range
	if distance_to_player < detection_range:
		var direction = sign(player.global_position.x - global_position.x)
		velocity.x = direction * speed
		facing_right = direction > 0
		$Sprite2D.flip_h = !facing_right
		
		# Attack if close enough and cooldown is ready
		if distance_to_player < attack_range and attack_timer <= 0 and not is_attacking:
			perform_attack()
	else:
		velocity.x = 0
	
	# Gravity
	if not is_on_floor():
		velocity.y += gravity * delta
	
	move_and_slide()

func perform_attack():
	is_attacking = true
	attack_timer = attack_cooldown
	print("%s attacked!" % name)
	
	# Visual feedback - flash sprite
	$Sprite2D.modulate = Color.YELLOW
	
	# Deal damage to player after a short delay
	await get_tree().create_timer(0.2).timeout
	if player and player.has_method("take_damage"):
		player.take_damage(attack_damage)
		# Apply knockback
		if player.has_method("apply_knockback"):
			var knockback_direction = -1 if facing_right else 1
			player.apply_knockback(knockback_direction * hit_knockback)
	
	await get_tree().create_timer(0.1).timeout
	$Sprite2D.modulate = Color.WHITE
	is_attacking = false

func take_damage(damage: float):
	if is_invincible:
		print("%s: Damage blocked! (invincible)" % name)
		return
	
	current_health -= damage
	print("%s took %.1f damage! Health: %.1f / %.1f" % [name, damage, current_health, health])
	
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

func apply_knockback(knockback_force: float):
	velocity.x = knockback_force

func die():
	print("%s died!" % name)
	queue_free()
