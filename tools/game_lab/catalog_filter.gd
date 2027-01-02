extends RefCounted
## A query is scoped to one list. Apply all criteria to a single source before grouping.
var query := ""
var filters := {}
var choices := {}


func active() -> bool:
	return not query.strip_edges().is_empty() or not filters.is_empty()


func clear() -> void:
	filters.clear()
	query = ""


func index(records: Array) -> void:
	choices = {}
	for record in records:
		for key in record.criteria:
			var value: String = record.criteria[key]
			if value and value not in choices.get_or_add(key,[]): choices[key].append(value)
	for key in choices: choices[key].sort()


func matches(record: Dictionary) -> bool:
	for key in filters:
		if record.criteria.get(key) != filters[key]: return false
	var text := query.strip_edges()
	return not text or record.search.findn(text) >= 0
