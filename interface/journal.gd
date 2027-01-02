extends ColorRect
## One overlay means switching pages never unpauses play, captures the pointer
## or instantiates a second copy of the character.

const Nav := preload("res://interface/navigation.gd")
const Gear := preload("res://inventory/gear.gd")
const Motes := preload("res://interface/motes.gd")
const HALL := preload("res://assets/menu/hall.png")
const BOOK := preload("res://assets/menu/book.png")

var page := Nav.Page.INVENTORY
var _light := ShaderMaterial.new()
var _player: CharacterBody3D
var _health := -1

@onready var portrait := $Portrait
@onready var navigation := $Navigation
@onready var sheet := $Character
@onready var subclasses := $Subclasses
@onready var skills := $Skills
@onready var spell_book := $SpellBook


func _ready() -> void:
	get_node("/root/Preferences").fit_window(self)
	_light.shader = preload("res://interface/backdrop.gdshader")
	$Backdrop.material = _light
	skills.preview_changed.connect(_frame_move)
	sheet.subclass_button.pressed.connect(_show_subclasses)
	subclasses.back.connect(return_to_sheet)
	subclasses.visibility_changed.connect(func(): navigation.show_back(subclasses.is_visible_in_tree()))
	portrait.get_node("Halo").hide()
	portrait.get_node("Title").hide()


func _show_subclasses() -> void:
	if not sheet.is_visible_in_tree() or page != Nav.Page.CHARACTER:
		return
	sheet.hide()
	portrait.hide()
	subclasses.display(_player)


func return_to_sheet() -> bool:
	if not subclasses.visible:
		return false
	subclasses.dismiss()
	sheet.show()
	portrait.show()
	sheet.subclass_button.display(_player.model.base_class, _player.progression)
	sheet.subclass_button.grab_focus()
	return true


func display(next: Nav.Page, player: CharacterBody3D, online: bool) -> void:
	_player = player
	page = next
	var kit := page == Nav.Page.INVENTORY
	var book := page == Nav.Page.SPELL_BOOK
	var studying := page == Nav.Page.SKILLS
	$Kit.visible = kit
	sheet.visible = page == Nav.Page.CHARACTER
	skills.visible = studying
	spell_book.visible = book
	portrait.visible = not book
	portrait.position.x = 696 if kit else 300
	$Backdrop.texture = BOOK if book else HALL
	_light.set_shader_parameter("tome", book)
	_light.set_shader_parameter("focus", 0.81 if kit else 0.5)
	$Motes.scene = Motes.Scene.BOOK if book else Motes.Scene.HALL
	$Motes.position.x = 396 if kit else 0
	$Online.visible = online
	if book:
		spell_book.display(player)
	elif not portrait.model:
		portrait.display(player.character.get("name", "Player"), player.model.base_class, player.model.appearance)
		portrait.model.rotate_y(0.25)
	show()
	navigation.activate(page)


func refresh(board: Control) -> void:
	if not visible or page == Nav.Page.SPELL_BOOK or subclasses.visible:
		return
	var model = portrait.model
	var human = model.human
	if page == Nav.Page.SKILLS:
		human.sheathed = false
		human.stow = 0.0
		skills.display(_player, model)
	elif page == Nav.Page.CHARACTER:
		sheet.display(_player, board)
	# Reset any unfinished jump, roll or guard before returning to the sheet.
	model.striking_left = false
	model.animate_motion(0.0, 0.35, false, false)
	if page != Nav.Page.SKILLS:
		portrait.inspect(_outfit_fov())


func _outfit_fov() -> float:
	var model = portrait.model
	var human = model.human
	var body := clampf(model.appearance.height * 0.146, 25.0, 31.0)
	# Let brims and crests clear the armor heading at maximum height.
	if human.equipment & Gear.SLOT_MASKS.Hat:
		body *= 1.055
	# Keep both tips in view after a half turn, including a staff in the off hand.
	if human.off_id == Gear.ITEMS.Staff:
		return 43.0
	if not human.drawn_id:
		return 39.0 if human.weapon_id & (Gear.HEAVY | Gear.STAVES) else body
	match human.weapon_id:
		Gear.ITEMS.Greatsword: return 53.0
		Gear.ITEMS.Staff, Gear.ITEMS.FireboltStaff: return 49.0
		Gear.ITEMS.Greataxe: return 45.0
		Gear.ITEMS.Sword: return 36.0 if human.off_id else 40.0
		Gear.ITEMS.Dagger: return maxf(body, 30.0)
	return 35.0


func _frame_move() -> void:
	portrait.inspect(skills.demo.field_of_view(), true, skills.demo.low_arc())


func _process(delta: float) -> void:
	if not visible:
		return
	if $Online.visible and _health != _player.health:
		_health = _player.health
		$Online.text = "Co-op is live   ·   Health  %d / %d" % [_health, _player.MAX_HEALTH]
		$Online.modulate = Color("ff9682") if _health <= 30 else Color("efc987")
	if page == Nav.Page.SKILLS:
		skills.demo.advance(portrait.model, delta)
	elif portrait.visible:
		portrait.model.animate_motion(0.0, delta, false, false)
