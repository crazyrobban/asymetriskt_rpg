extends Node3D
## Temporary hand-held light for the solo cave prototype.

var light: OmniLight3D


func _ready() -> void:
	name = "Torch"
	var shaft := MeshInstance3D.new()
	var wood := CylinderMesh.new()
	wood.top_radius = 0.055
	wood.bottom_radius = 0.04
	wood.height = 0.7
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("69432b")
	wood.material = material
	shaft.mesh = wood
	shaft.position.y = 0.25
	add_child(shaft)
	var flame := MeshInstance3D.new()
	var fire := SphereMesh.new()
	fire.radius = 0.11
	fire.height = 0.3
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color("ff9f35")
	glow.emission_enabled = true
	glow.emission = Color("ff8c26")
	glow.emission_energy_multiplier = 2.0
	fire.material = glow
	flame.mesh = fire
	flame.position.y = 0.7
	add_child(flame)
	light = OmniLight3D.new()
	light.position.y = 0.75
	light.light_color = Color("ffbb79")
	light.light_energy = 4.0
	light.omni_range = 16.0
	add_child(light)
	hide()
