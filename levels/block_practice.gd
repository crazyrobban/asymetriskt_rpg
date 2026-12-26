extends "res://levels/test_level.gd"

@onready var raider := $Raider
@onready var result: Label = $HUD/Result


func _ready() -> void:
	super()
	raider.strike.connect(_on_strike)
	$ClearResult.timeout.connect(result.hide)


func _unhandled_input(event: InputEvent) -> void:
	super(event)
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
		get_tree().reload_current_scene()


func _process(_delta: float) -> void:
	$HUD/Hint.visible = raider.state == raider.State.IDLE
	$HUD/Health.value = player.health
	$HUD/HP.text = "%d / 100" % player.health


func _on_strike(outcome: String) -> void:
	result.text = outcome
	result.modulate = Color("ffc5ab") if outcome.begins_with("-") else Color("fff0b0")
	result.show()
	if player.health == 0:
		player.set_physics_process(false)
		player.shield.hide()
		player.set_process(false)
		result.text = "Defeated   ·   R to retry"
	else:
		$ClearResult.start()
