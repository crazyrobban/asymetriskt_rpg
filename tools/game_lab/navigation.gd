extends RefCounted
## Menu ordering only. Unlisted kinds remain valid in files and references.
const DEDICATED := ["Characters"]
const GROUPS := {
	"Equipment": ["Weapons", "Weapon types", "Armour", "Armour types", "Materials", "Accessories", "Consumables"],
	"Abilities": ["Skills", "Movesets", "Animations", "Proficiency", "Skill pools"],
	"Mechanics": ["Effects", "Groups", "Stacking groups", "Selections", "Conditions", "Triggers", "Combat rules"],
	"Calculations": ["Formulas"],
	"General": ["Stats", "Stat sets", "Tags", "Resource pools", "Progression"],
	"Characters": ["Races", "Classes", "Subclasses", "Traits", "Perks"],
	"Intelligence": ["Behaviour", "Personalities", "Strategies", "Perception"]
}


## One per editor session. Pinning affects automatic navigation only.
## Opening a panel manually never changes the saved preference.
class Panels:
	var library_pinned := false
	var list_pinned := false

	static func mode(library: bool, entries: bool) -> int:
		if entries: return 0 if library else 1
		return 3 if library else 2

	func after_category() -> int:
		return mode(library_pinned,true)

	func after_selection() -> int:
		return mode(library_pinned,list_pinned)


## A fixed hit area with a rotated caption. The button and its focus rectangle
## stay upright so pointer, keyboard and accessibility use the same bounds.
class PanelStrip extends Button:
	const STEP := 34
	var caption: Label
	var arrow: Label

	func setup(host, slot: int, toggle: Callable) -> void:
		host.put(host,self,Rect2(slot*STEP,56,STEP-2,602))
		focus_mode = Control.FOCUS_ALL
		pressed.connect(toggle)
		add_theme_stylebox_override("normal",host.style(host.PANEL,4,0))
		add_theme_stylebox_override("hover",host.style(Color("335064"),4,0))
		add_theme_stylebox_override("pressed",host.style(host.ACTIVE,4,0))
		caption = host.label(self,Rect2(0,size.y,size.y,size.x),"",15,host.INK)
		caption.rotation_degrees = -90
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		arrow = host.label(self,Rect2(0,6,size.x,30),"",24,host.MINT)
		arrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		for child in [caption,arrow]: child.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hide()

	func update_label(expanded: bool, show_text: String, hide_text: String) -> void:
		caption.text = hide_text if expanded else show_text
		accessibility_name = caption.text
		arrow.text = "‹" if expanded else "›"
