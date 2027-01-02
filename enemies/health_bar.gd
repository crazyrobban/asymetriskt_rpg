extends ProgressBar
## The same target summary follows the selected opponent in practice and co-op.

const Enemy := preload("res://enemies/melee_enemy.gd")
const Style := preload("res://interface/style.gd")


func _ready() -> void:
	get_node("/root/Preferences").fit_window(self, Vector2(1280, 0))
	$Frame.draw.connect(_backdrop)


func _backdrop() -> void:
	Style.panel($Frame, Rect2(Vector2.ZERO, $Frame.size))
	Style.mark($Frame, Style.Mark.TARGET, Vector2(31, 26), 30)


func display(enemy: Enemy, caption: Label, player: CharacterBody3D) -> void:
	visible = enemy != null and enemy.health > 0
	caption.visible = visible
	if not visible:
		return
	max_value = enemy.max_health
	value = enemy.health
	caption.text = "%s   ·   %d / %d" % [enemy.display_name, enemy.health, enemy.max_health]
	var distance := player.global_position.distance_to(enemy.global_position)
	var status := "%.1f m" % distance
	var hint := enemy.combat_hint()
	if enemy.in_stasis:
		status += "   ·   Stasis"
	elif enemy.state == Enemy.State.PRONE:
		status += "   ·   Prone"
	elif enemy.state == Enemy.State.GUARD:
		status += "   ·   Guarding"
	elif enemy.state == Enemy.State.BACKSTEP:
		status += "   ·   Dodging"
	elif hint:
		status += "   ·   " + hint
	elif enemy.get("helmet_on") != null:
		status += "   ·   " + ("Helmet on" if enemy.get("helmet_on") else "Head exposed")
	elif enemy.bleed_ticks:
		status += "   ·   Bleeding"
	$Status.text = status
	$Trauma.visible = enemy.trauma_units > 0
	$Threshold.visible = $Trauma.visible
	if $Trauma.visible:
		var trauma := enemy.trauma_units / 100.0
		$Trauma.size.x = (size.x - 4.0) * minf(1.0, trauma / max_value)
		$Threshold.text = "Trauma   %.2f" % trauma
