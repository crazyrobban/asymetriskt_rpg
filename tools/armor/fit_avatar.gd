@tool
extends EditorScenePostImport
## Bake fitted layers into the imported scene alongside their original linings.

const Forms := preload("res://tools/armor/forms.gd")
const Jerkin := preload("res://tools/armor/jerkin.gd")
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
	var mantle := Mantle.new()
	mantle.cut(rig)
	mantle.bake(rig, "LeatherMantle")
	return scene
