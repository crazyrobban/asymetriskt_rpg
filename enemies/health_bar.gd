extends ProgressBar

const Enemy := preload("res://enemies/melee_enemy.gd")


func display(enemy: Enemy, caption: Label) -> void:
	visible = enemy != null and enemy.health > 0
	caption.visible = visible
	if not visible:
		return
	max_value = enemy.max_health
	value = enemy.health
	caption.text = "%s   ·   %d / %d" % [enemy.display_name, enemy.health, enemy.max_health]
	$Trauma.visible = enemy.trauma_units > 0
	$Threshold.visible = $Trauma.visible
	if $Trauma.visible:
		var trauma := enemy.trauma_units / 100.0
		$Trauma.size.x = (size.x - 4.0) * trauma / max_value
		$Threshold.text = "TRAUMA   %.2f" % trauma
