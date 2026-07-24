extends CanvasLayer

var player: Node2D = null
var health_bar: ProgressBar = null
var energy_bar: ProgressBar = null
var evolutions_label: Label = null

func _ready():
	# Find the progress bars and labels
	health_bar = $HealthBarContainer/ProgressBar
	energy_bar = $EnergyBarContainer/ProgressBar
	
	# Try to find evolutions label if it exists
	if has_node("EvolutionsLabel"):
		evolutions_label = $EvolutionsLabel
	
	# Find player once during ready
	player = get_tree().root.get_child(0).find_child("Carlos", true, false)
	
	print("Health bar found: ", health_bar != null)
	print("Energy bar found: ", energy_bar != null)
	print("Evolutions label found: ", evolutions_label != null)
	print("Player found: ", player != null)

func _process(_delta):
	if not player or not health_bar or not energy_bar:
		return
	
	# Update health bar
	health_bar.value = (player.current_health / player.max_health) * 100
	
	# Update energy bar
	energy_bar.value = (player.current_evolution_energy / player.max_evolution_energy) * 100
	
	# Update evolutions count if label exists
	if evolutions_label:
		evolutions_label.text = "Evolutions: %d" % player.get_stored_evolutions_count()
