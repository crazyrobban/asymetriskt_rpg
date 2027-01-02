extends RefCounted
## One session per open value. Only the active method writes to the draft.
const METHODS := ["Fixed", "Range", "Scaled", "Formula"]
const LABELS := ["Fixed", "Range", "Scaling", "Formula"]
const HELP := ["Use one amount.", "Roll between two limits.", "Multiply another stat by a factor.", "Use a calculation with named inputs."]
const FIELDS := ["amount", "amount_max", "scale_stat", "scale_owner", "read_value", "formula", "arguments", "argument_sources", "count_condition"]
var saved := {}
var signs := {}
var defaults := {}


func _init(initial: Dictionary) -> void:
	for field in FIELDS: defaults[field] = initial[field]


func switch(data: Dictionary, previous: String, method: String, decrease: bool) -> void:
	if method == previous: return
	var snapshot := {}
	for field in FIELDS: snapshot[field] = data[field]
	signs[previous] = decrease
	saved[previous] = snapshot.duplicate(true)
	var values: Dictionary = saved.get(method, defaults).duplicate(true)
	if method not in saved:
		values.amount = data.amount
		if method == "Range": values.amount_max = data.amount
	data.merge(values, true)
	data.ranged = method == "Range"
	if data.ranged and decrease != signs.get(method, decrease):
		var low: float = data.amount
		data.amount = -data.amount_max
		data.amount_max = -low
	elif not data.ranged and decrease != signs.get(method, decrease):
		data.amount = -data.amount
	data.input_mode = method


static func tabs(parent: Control, rect: Rect2, active: String, changed: Callable, supported := METHODS) -> void:
	var row := HBoxContainer.new()
	row.name = "ValueMethods"
	parent.add_child(row)
	row.position = rect.position
	row.size = rect.size
	for i in METHODS.size():
		if METHODS[i] not in supported: continue
		var b := Button.new()
		b.name = METHODS[i]
		b.text = LABELS[i]
		b.tooltip_text = HELP[i]
		b.toggle_mode = true
		b.add_theme_font_size_override("font_size",14)
		b.button_pressed = active == METHODS[i]
		if b.button_pressed:
			b.add_theme_color_override("font_pressed_color",Color("72ebd1"))
			b.text = "✓  "+b.text
		b.focus_mode = Control.FOCUS_ALL
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(changed.bind(METHODS[i]))
		row.add_child(b)


static func number(parent: Control, rect: Rect2, initial: float, suffix: String, minimum: float, maximum: float, changed: Callable) -> SpinBox:
	var field := SpinBox.new()
	field.min_value = minimum
	field.max_value = maximum
	field.step = 0.000001
	field.custom_arrow_step = 0.1 if suffix=="×" else 1.0
	field.suffix = suffix
	field.value = initial
	field.value_changed.connect(changed)
	parent.add_child(field)
	field.position = rect.position
	field.size = rect.size
	return field


static func hint(data: Dictionary, method: String, unit: String, source: String) -> String:
	if method == "Range":
		if data.amount_max < data.amount: return "Maximum must be at least the minimum."
		var average: float = (data.amount + data.amount_max) / 2.0
		return "Average roll   " + String.num(absf(average) if data.operation == "Percent" and average < 0 else average, 7) + " " + unit + "    ·    All values in this range are equally likely."
	if method == "Scaled" and source:
		var factor: float = absf(data.amount)
		var verb := "removes" if data.operation == "Subtract" or data.amount < 0 else "adds"
		if data.operation not in ["Add","Subtract","Percent"]:
			return "%s × %s gives the input for this operation." % [source, String.num(data.amount,6)]
		if factor > 0 and factor < 1 and is_equal_approx(1.0 / factor, roundf(1.0 / factor)):
			var one := "point" if unit in ["pts","points"] else unit
			return "Every %d points of %s %s 1 %s." % [roundi(1.0 / factor), source, verb.trim_suffix("s"), one]
		return "Each point of %s %s %s %s." % [source, verb, String.num(factor, 6), unit]
	return ""
