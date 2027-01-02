extends RefCounted
## A small numeric grammar shared by both editors. No object access, scripts,
## assignment or calls outside the functions below and explicitly linked curves.
const PRECEDENCE := {"==":1, "!=":1, "<":1, ">":1, "<=":1, ">=":1,
	"+":2, "-":2, "*":3, "/":3, "^":5}
const FUNCTIONS := {"min":2,"max":2,"clamp":3,"abs":1,"sqrt":1,"log":1,"exp":1,
	"round":1,"ceil":1,"floor":1,"pow":2,"lerp":3,"if":3}
const MAX_TERMS := 96
var tokens := []
var at := 0
var problem := ""
var variables := {}
var links := []
var called := []
var nodes := 0


static func parameters(source: String) -> Dictionary:
	var values := {}
	if source.strip_edges():
		for entry in source.split(","):
			var pair := entry.split("=")
			var key := pair[0].strip_edges()
			if pair.size() != 2 or not key.is_valid_ascii_identifier() or key in FUNCTIONS or key == "x" or key in values or (key.begins_with("f") and key.substr(1).is_valid_int()):
				return {"error":"Use unique parameter names, for example rate=2, bonus=5. The input x is reserved."}
			var number := pair[1].strip_edges()
			if not number.is_valid_float() or not is_finite(number.to_float()): return {"error":"Enter a finite default for " + key}
			values[key] = number.to_float()
	if values.size() > 12: return {"error":"Use at most 12 parameters."}
	return {"values":values, "error":""}


static func settings(values: Dictionary) -> String:
	var result := []
	for key in values: result.append(key + "=" + String.num(values[key], 14))
	return ", ".join(result)


func parse(source: String, names: Dictionary, calls: Array) -> Dictionary:
	if source.length() > 240: return {"error":"Expressions may contain up to 240 characters."}
	tokens.clear()
	at = 0
	nodes = 0
	problem = ""
	called.clear()
	variables = names
	links = calls
	var pattern := RegEx.new()
	pattern.compile(r"\s+|(?:\d+\.?\d*|\.\d+)(?:[eE][+-]?\d+)?|[A-Za-z_][A-Za-z_0-9]*|>=|<=|==|!=|.")
	for part in pattern.search_all(source):
		var token := part.get_string()
		if token.strip_edges(): tokens.append(token)
	if tokens.is_empty(): return {"error":"Enter an expression, for example x * rate."}
	if tokens.size() > 180: return {"error":"Too many terms."}
	var tree := _read(0, 0)
	if not problem and _peek(): problem = "Unexpected token: " + _peek()
	return {"error":problem,"tree":tree,"calls":called.duplicate()}


func _peek() -> String:
	return tokens[at] if at < tokens.size() else ""


func _read(minimum: int, depth: int) -> Dictionary:
	if problem: return {}
	if depth > 24 or nodes >= MAX_TERMS:
		problem = "Simplify this expression or split it into smaller formulas."
		return {}
	nodes += 1
	var op := _peek()
	at += 1
	var tree := {"op":op,"args":[]}
	if op == "(":
		tree = _read(0, depth + 1)
		if not problem and _peek() != ")": problem = "Missing closing parenthesis."
		at += 1
	elif op in ["-", "+"]:
		tree.op = "neg" if op == "-" else "pos"
		tree.args.append(_read(4, depth + 1))
	elif _peek() == "(":
		var arity: int = FUNCTIONS.get(op, -1)
		if op.begins_with("f") and op.substr(1).is_valid_int():
			var index := op.substr(1).to_int() - 1
			if index >= 0 and index < links.size():
				tree.link = links[index]
				called.append(links[index])
				arity = 1
		if arity < 0:
			problem = "Unknown function or missing reference: " + op
			return {}
		at += 1
		for i in arity:
			if i:
				if _peek() != ",": problem = "Check the arguments to " + op
				at += 1
			tree.args.append(_read(0, depth + 1))
		if not problem and _peek() != ")": problem = "Expected %d arguments and a closing parenthesis for %s." % [arity,op]
		at += 1
	elif op.is_valid_float():
		if not is_finite(op.to_float()): problem = "Numbers must be finite."
	elif op != "x" and op not in variables:
		problem = "Unknown input: " + op if op else "Expected a number or input."
	while not problem and PRECEDENCE.get(_peek(), -1) >= minimum:
		var symbol := _peek()
		at += 1
		var right := _read(PRECEDENCE[symbol] + (0 if symbol == "^" else 1), depth + 1)
		tree = {"op":symbol,"args":[tree,right]}
	return tree


static func expression(tree: Dictionary) -> String:
	var op: String = tree.op
	var children: Array = tree.args
	if children.is_empty(): return op
	if op in PRECEDENCE: return "(" + expression(children[0]) + " " + op + " " + expression(children[1]) + ")"
	if op in ["neg","pos"]: return ("-" if op == "neg" else "+") + "(" + expression(children[0]) + ")"
	var parts := []
	for child in children: parts.append(expression(child))
	return op + "(" + ", ".join(parts) + ")"


static func evaluate(program: Dictionary, x: float, overrides := {}, explain := false) -> Dictionary:
	if program.error: return {"error":program.error}
	var state := {"error":"", "steps":[], "left":1024, "explain":explain}
	for key in overrides:
		if key not in program.defaults: return {"error":"Unknown parameter " + key}
	var args: Dictionary = program.defaults.merged(overrides, true)
	state.value = _call(program, args, x, state)
	return state


static func _call(program: Dictionary, inputs: Dictionary, x: float, state: Dictionary) -> float:
	var values := inputs.duplicate()
	values.x = x
	for key in values:
		if typeof(values[key]) not in [TYPE_FLOAT, TYPE_INT] or not is_finite(values[key]):
			state.error = "Missing or non-numeric input " + key
			return 0
		var limits: Array = program.bounds.get(key, [])
		if limits and (values[key] < limits[0] or values[key] > limits[1]):
			state.error = "%s must be between %s and %s." % [key, limits[0], limits[1]]
			return 0
	return _eval(program.tree, program, values, state)


static func _eval(tree: Dictionary, program: Dictionary, values: Dictionary, state: Dictionary) -> float:
	if state.error: return 0
	state.left -= 1
	if state.left < 0:
		state.error = "Too many nested calculations."
		return 0
	var op: String = tree.op
	if not tree.args: return op.to_float() if op.is_valid_float() else float(values[op])
	var nums := []
	for i in tree.args.size():
		if op == "if" and ((i == 1 and nums[0] == 0) or (i == 2 and nums[0] != 0)):
			nums.append(null)
			continue
		nums.append(_eval(tree.args[i], program, values, state))
		if state.error: return 0
	var a: float = nums[0]
	var b: float = nums[1] if nums.size() > 1 and nums[1] != null else 0.0
	var n := 0.0
	match op:
		"neg": n = -a
		"pos": n = a
		"+": n = a + b
		"-": n = a - b
		"*": n = a * b
		"/":
			if b == 0: state.error = "Division by zero. Check the divisor."
			else: n = a / b
		"^","pow": n = pow(a,b)
		"max": n = maxf(a,b)
		"min": n = minf(a,b)
		"clamp":
			if b > nums[2]: state.error = "Minimum exceeds maximum."
			else: n = clampf(a,b,nums[2])
		"lerp": n = lerpf(a,b,nums[2])
		"abs": n = absf(a)
		"round": n = roundf(a)
		"floor": n = floorf(a)
		"ceil": n = ceilf(a)
		"sqrt": n = sqrt(a)
		"log": n = log(a)
		"exp": n = exp(a)
		"==": n = float(a == b)
		"!=": n = float(a != b)
		">": n = float(a > b)
		"<": n = float(a < b)
		">=": n = float(a >= b)
		"<=": n = float(a <= b)
		"if": n = nums[1] if a != 0 else nums[2]
		_:
			var child: Dictionary = program.children[tree.link]
			n = _call(child, child.defaults, a, state)
	if not is_finite(n): state.error = "Undefined or non-finite result in " + op
	if state.explain and not state.error:
		var line := str(a) + " " + op + " " + str(b) if op in PRECEDENCE else op + "(" + ", ".join(nums.map(func(v): return str(v) if v != null else "skipped")) + ")"
		state.steps.append(line + " = " + str(n))
	return n
