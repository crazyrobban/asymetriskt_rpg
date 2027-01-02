extends SceneTree
## Inspect the imported armatures, including the poses used at impact.
## This does not depend on rendering or on the Blender source files.

const Roster := preload("res://levels/road_practice/roster.gd")
const Enemy := preload("res://enemies/road/road_enemy.gd")
const Wolf := preload("res://enemies/road/dire_wolf.gd")
const Motion := preload("res://enemies/road/motion.gd")

var failed := false
var subject := ""


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error("%s / %s" % [subject, message])
		failed = true


func run() -> void:
	var world := Node3D.new()
	root.add_child(world)
	current_scene = world
	var meshes := []
	var surfaces := []
	for entry: Dictionary in Roster.FOES:
		var actor: Enemy = entry.scene.instantiate()
		world.add_child(actor)
		actor.set_physics_process(false)
		subject = actor.display_name
		var m := actor.motion
		var skin: MeshInstance3D = m.rig.get_node("Skin")
		check(skin.skin != null and m.rig.get_bone_count() >= 18, "expected a skinned character")
		check(not meshes.has(skin.mesh), "another opponent uses the same model")
		meshes.append(skin.mesh)
		check(not surfaces.has(m.finish), "a flinch would be shared between actors")
		surfaces.append(m.finish)
		var clips := [Motion.IDLE, Motion.RUN, Motion.ATTACK, Motion.ALTERNATE, Motion.HIT, Motion.FALL]
		if actor is Wolf:
			clips.append_array([Motion.SLEEP, Motion.POUNCE, Motion.WALK])
		for clip: StringName in clips:
			check(m.player.has_animation(clip), "missing " + clip)
			if not m.player.has_animation(clip):
				continue
			var action := m.player.get_animation(clip)
			check(action.get_track_count() >= m.rig.get_bone_count() / 2, "empty " + clip)
			var loop: bool = clip in [Motion.IDLE, Motion.RUN, Motion.SLEEP, Motion.WALK]
			check((action.loop_mode == Animation.LOOP_LINEAR) == loop, "wrong playback mode for " + clip)
			if loop:
				check_loop(actor, clip, action.length)
		check_reaction(m)
		check_contact(actor)
		var first_windup := actor.windup
		actor.choose_strike(true)
		check(actor.windup != first_windup, "second attack uses the first timing")
		check_contact(actor)
		m.idle(0.2)
		m.fall(m.fall_length)
		var down := position(m.rig, "Head")
		m.fall(0.0)
		var rise := position(m.rig, "Head") - down
		check(rise.y > 0.05 and rise.length() > 0.2, "sweep failed to rise")
		if entry == Roster.FOES[Roster.Kind.GOBLIN]:
			var imp := preload("res://enemies/demon_imp.tscn").instantiate()
			var shape: CapsuleShape3D = imp.get_node("Collision").shape
			check(absf(actor.body_height - shape.height) < 0.06, "expected imp-sized body")
			check(absf(actor.body_radius - shape.radius) < 0.06, "expected imp-sized footprint")
			imp.free()
		actor.free()
	await preload("res://tests/audio_cleanup.gd").drain(self)
	if not failed:
		print("PASS: five rigs, wolf sleep and pounce, loop seams, feet, weapon contacts, recoil and recovery")
	quit(1 if failed else 0)


func position(rig: Skeleton3D, bone: StringName) -> Vector3:
	return rig.get_bone_global_pose(rig.find_bone(bone)).origin


func check_loop(actor: Enemy, clip: StringName, duration: float) -> void:
	var m := actor.motion
	var player := m.player
	player.play(clip, 0)
	player.advance(0.0)
	var first: Array[Transform3D] = []
	for i in m.rig.get_bone_count():
		first.append(m.rig.get_bone_global_pose(i))
	var head := position(m.rig, "Head")
	var foot := position(m.rig, "Foot.L")
	var previous := foot
	var lift := 0.0
	var breathing := 0.0
	var plants := 0
	var frames := roundi(duration * Motion.FPS)
	for frame in range(1, frames + 1):
		# Inspect the actual last sample, before the loop wraps.
		player.seek(minf(frame / Motion.FPS, duration - 0.00001), true)
		var now := position(m.rig, "Foot.L")
		var travel := (now - previous) * Motion.FPS
		var speed := Wolf.WALK_SPEED if clip == Motion.WALK else actor.chase_speed
		if absf(travel.z - speed) < 0.08 and absf(travel.y) < 0.12:
			plants += 1
		previous = now
		lift = maxf(lift, now.y - foot.y)
		breathing = maxf(breathing, head.distance_to(position(m.rig, "Head")))
	for i in first.size():
		var final := m.rig.get_bone_global_pose(i)
		check(first[i].origin.distance_to(final.origin) < 0.001, "jump in " + clip)
		check(first[i].basis.get_rotation_quaternion().angle_to(
				final.basis.get_rotation_quaternion()) < 0.003, "twist in " + clip)
	if clip == Motion.SLEEP:
		check(head.y < 0.53 and breathing > 0.002 and lift < 0.01, "wolf should rest and breathe")
	elif clip == Motion.IDLE:
		check(breathing > 0.008 and lift < 0.01, "idle should breathe with feet grounded")
	else:
		check(lift > 0.035 and plants > 0, "feet should lift and plant at " + clip + " speed")


func check_reaction(m: Motion) -> void:
	m.player.play(Motion.IDLE, 0)
	m.player.advance(0.0)
	var foot := position(m.rig, "Foot.L")
	var head := position(m.rig, "Head")
	m.flinch(0.0)
	m.expression(0.106)
	m._process_modification_with_delta(0.0)
	check(position(m.rig, "Foot.L").distance_to(foot) < 0.001, "recoil lifted a planted foot")
	check(position(m.rig, "Head").distance_to(head) > 0.02, "no visible hit reaction")
	m.expression(0.7)
	check(not m.active, "recoil never finished")


func check_contact(actor: Enemy) -> void:
	var m := actor.motion
	var rig := m.rig
	check(actor.windup > 0.0 and actor.windup < m.swing_length, "invalid contact time")
	m.player.play(m.swing, 0.0)
	m.player.seek(actor.windup - 1.0 / Motion.FPS, true)
	var draw := position(rig, "Nock") if actor.has_signal("fired") else Vector3.ZERO
	m.attack(actor.windup, actor.windup)
	var head := position(rig, "Head")
	m.flinch(1.0)
	m.expression(0.12)
	m._process_modification_with_delta(0.0)
	check(head.distance_to(position(rig, "Head")) < 0.001, "hit reaction moved the contact pose")
	m.settle()
	if actor.has_signal("fired"):
		var tip := rig.get_bone_global_pose(rig.find_bone("Arrow"))
		check(draw.distance_to(position(rig, "Nock")) > 0.3, "bowstring did not snap forward")
		check(tip.basis.x.length() < 0.001 and tip.origin.z < -1.0, "arrow still held at release")
	elif not m.blade_tip.is_zero_approx():
		var hand := rig.find_bone("Hand.R")
		var pose := rig.get_bone_global_pose(hand)
		pose.basis *= rig.get_bone_global_rest(hand).basis.inverse()
		var point := pose * m.blade_tip
		check(absf(point.x) < 0.23 and -point.z > actor.attack_distance, "blade misses at contact")
	else:
		var jaw := rig.find_bone("Jaw")
		var bite := rig.get_bone_pose_rotation(jaw)
		m.player.seek(actor.windup - 1.0 / Motion.FPS, true)
		check(bite.angle_to(rig.get_bone_pose_rotation(jaw)) > 0.32, "jaw did not close on the bite")
		check(head.z < -0.5 * actor.attack_distance, "beast did not extend toward prey")
