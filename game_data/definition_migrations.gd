extends RefCounted
## Record format is independent of the version 7 snapshot container.
## Upgrade owned dictionaries only. Stores compare upgraded records so loading
## or saving another definition never rewrites an untouched legacy file.
const CURRENT := 12


static func upgrade(record: Dictionary) -> String:
	var version = record.get("schema_version", 0)
	if not version is int or version < 0 or version > CURRENT:
		return "Unsupported definition version %s on %s" % [version, record.get("internal_name", "unknown")]
	if version == 0:
		# Original UUID files were unversioned. Early records may use implicit
		# slot order. Preserve the observed order before Godot sorts dictionaries.
		var moves = record.get("moves", {})
		if moves is Dictionary and moves and not record.has("slot_order"):
			record.slot_order = moves.keys()
	# v2 adds optional per-entry edits. Preserve v0/v1 whole-list replacements,
	# including empty arrays and ordering. Never infer intent from today's parent.
	# v3 embeds optional local entries. Existing direct links remain unchanged.
	# v4 adds optional owner assignments and per-kind stat policies. Absent
	# policies preserve the original character defaults and effective limits.
	# v5 adds opt-in targeting selectors and draft-only work flags.
	# v6 adds optional condition expressions, tag metadata and weapon material links.
	# v7 leaves old fixed overrides intact. New scaling and stage fields are optional.
	# v8 adds optional formula links. Unlinked grants keep their original factor.
	# v9 adds selection definitions and optional links. Omitted links keep the
	# existing modifier scope and require no new resources.
	# v10 adds opt-in groups. With no matching group the old effect is unchanged.
	# v11 moves the legacy Bash assignment and its overrides, including
	# removals, without changing the skill, controller or animation IDs.
	if version < 11:
		if record.get("kind") == "Skills" and record.get("internal_name") == "bash" and record.get("fields") is Dictionary:
			record.fields.get_or_add("fits_thrust",true)
		var moves = record.get("moves",{})
		if moves is Dictionary and moves.has("bash"):
			var order = record.get("slot_order",moves.keys())
			if not order is Array or "bash" not in order: return "Invalid Bash slot order"
			if moves.has("thrust"):
				# Keep a designer's existing Thrust assignment ahead of the old default.
				order.erase("bash")
			else:
				moves.thrust = moves.bash
				order[order.find("bash")] = "thrust"
			moves.erase("bash")
			record.slot_order = order
	# v12 resolves assignment patches after UUID conversion and slot ordering.
	# Equipment links and training identities require explicit project migration.
	record.schema_version = CURRENT
	return ""
