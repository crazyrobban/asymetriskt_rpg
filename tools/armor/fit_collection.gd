@tool
extends EditorScenePostImport
## Bake fitted layers into the imported scene alongside their original linings.

const Forms := preload("res://tools/armor/forms.gd")
const Jerkin := preload("res://tools/armor/jerkin.gd")
const Gear := preload("res://inventory/gear.gd")
const Livery := preload("res://player/armor/livery.gd")
const Helms := preload("res://tools/armor/helms.gd")
const Visors := preload("res://tools/armor/visors.gd")
const Hauberk := preload("res://tools/armor/hauberk.gd")
const Coat := preload("res://tools/armor/coat.gd")
const Limbs := preload("res://tools/armor/limbs.gd")
const Cuirass := preload("res://tools/armor/cuirass.gd")
const Harness := preload("res://tools/armor/plate_guards.gd")
const Relic := preload("res://tools/armor/relic_harness.gd")
const RelicGuards := preload("res://tools/armor/relic_guards.gd")
const CUTS := {
	Livery.CELESTIAL: [Relic, RelicGuards],
	Livery.INFERNAL: [Relic, RelicGuards],
	Livery.DEATH: [Relic, RelicGuards],
	Livery.NIGHTJAR: [preload("res://tools/armor/nightjar.gd"), preload("res://tools/armor/nightjar_guards.gd")],
	Livery.CUTTHROAT: [preload("res://tools/armor/cutthroat.gd"), preload("res://tools/armor/wraps.gd")],
	Livery.BRIGANDINE: [preload("res://tools/armor/brigandine.gd"), preload("res://tools/armor/half_guards.gd")],
	Livery.IRON: [Cuirass, Harness],
	Livery.STEEL: [Cuirass, Harness],
	Livery.CHAIN: [Hauberk, preload("res://tools/armor/mail_guards.gd")],
	Livery.SAMURAI: [preload("res://tools/armor/lamellar.gd"), preload("res://tools/armor/kote.gd")],
	Livery.SCALE: [preload("res://tools/armor/scale_coat.gd"), preload("res://tools/armor/scale_guards.gd")],
}
const Robes := preload("res://tools/armor/robes.gd")
const Mantle := preload("res://tools/armor/mantle.gd")
const Headpiece := preload("res://tools/armor/headpiece.gd")
const Guards := preload("res://tools/armor/guards.gd")


func _post_import(scene: Node) -> Object:
	var rig: Skeleton3D = scene.get_node("Rig/Skeleton3D")
	var forms := Forms.new(rig)
	var vest := Jerkin.new()
	vest.cut(forms)
	vest.bake(rig, "LeatherVest")
	var arm := Guards.new()
	arm.bracers(forms)
	arm.bake(rig, "LeatherBracers")
	var knee := Guards.new()
	knee.breeches(forms)
	knee.bake(rig, "LeatherKnees")
	var boot := Guards.new()
	boot.gaiters(forms)
	boot.bake(rig, "LeatherGaiters")
	var helmet := Headpiece.new()
	helmet.helm(rig)
	helmet.bake(rig, "LeatherHelm")
	var hood := Headpiece.new()
	hood.hood(rig)
	hood.bake(rig, "Hat")
	var collar := preload("res://tools/armor/travel_collar.gd").new()
	collar.cut(rig)
	collar.bake(rig, "Cape")
	var mantle := Mantle.new()
	mantle.cut(rig)
	mantle.bake(rig, "CloakYoke")
	for key: String in Gear.SETS:
		if key != "Shirt":
			_suit(rig, forms, key)
	var robe := Robes.new()
	robe.cut(forms)
	robe.bake(rig, "Robes")
	return scene


func _suit(rig: Skeleton3D, forms: Forms, key: String) -> void:
	var family: int = Livery.OUTFITS[key]
	var pieces: Array = Gear.SETS[key]
	var helm: Headpiece
	if key in Gear.RELICS:
		var mask := preload("res://tools/armor/relic_helm.gd").new()
		mask.cut(rig, family)
		helm = mask
	elif family == Livery.NIGHTJAR:
		helm = preload("res://tools/armor/nightjar_cowl.gd").new()
		helm.hood(rig)
	elif family == Livery.CUTTHROAT:
		helm = preload("res://tools/armor/masked_hood.gd").new()
		helm.hood(rig)
	else:
		var metal := Visors.new() if family in [Livery.IRON, Livery.STEEL] else Helms.new()
		metal.cut(rig, family)
		helm = metal
	helm.bake(rig, pieces[0])
	var cuts: Array = CUTS[family]
	var chest := cuts[0].new() as Coat
	if chest is Relic:
		chest.family = family
	elif chest is Cuirass:
		chest.steel = family == Livery.STEEL
	chest.cut(forms)
	chest.bake(rig, pieces[1])
	var hands := cuts[1].new(family) as Limbs
	hands.arms(forms)
	hands.bake(rig, pieces[2])
	var legs := cuts[1].new(family) as Limbs
	legs.legs(forms)
	legs.bake(rig, pieces[3])
	var feet := cuts[1].new(family) as Limbs
	feet.boots(forms)
	feet.bake(rig, pieces[4])
