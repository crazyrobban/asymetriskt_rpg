extends "res://levels/test_level.gd"
## Local visual check only. No loot interaction or inventory changes.

@onready var chest := $LootChest


func _unhandled_input(event: InputEvent) -> void:
	if $Inventory/Screen.visible or escape_menu.visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_L:
		chest.set_open(not chest.is_open)
		get_viewport().set_input_as_handled()
