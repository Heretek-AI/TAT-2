class_name GameplayTags
extends RefCounted
## UE GameplayTag hierarchy (Depth-1 UE-GAS): dotted tags imply parents.
## `Status.Carrying` has_tag `Status` is true; the authored hierarchy is
## the dotted prefix chain (gas.json tags: parent = tag minus last segment).
## Unknown tags are counted, never silently accepted as known.

static var _unknown_count: int = 0
static var _known_tags: Dictionary = {}


## Port-only: port dotted-prefix tag registry over gas.json; no shipped Script counterpart
## function
static func unknown_count() -> int:
	return _unknown_count


## Port-only: port dotted-prefix tag registry over gas.json; no shipped Script counterpart
## function
static func reset_unknown_count() -> void:
	_unknown_count = 0


## Register the census tag set (gas.json "tags" keys). Empty dict leaves
## the registry open (any well-formed tag accepted, still counted on read).
## Port-only: port dotted-prefix tag registry over gas.json; no shipped Script counterpart
## function
static func register_tags(tags: Dictionary) -> void:
	_known_tags = tags.duplicate()


## Port-only: port dotted-prefix tag registry over gas.json; no shipped Script counterpart
## function
static func is_known_tag(tag: String) -> bool:
	if _known_tags.is_empty():
		return tag != "" and not tag.contains(" ")
	return _known_tags.has(tag)


## Port-only: port dotted-prefix tag registry over gas.json; no shipped Script counterpart
## function
static func has_tag(owned: Array, query: String) -> bool:
	if not is_known_tag(query):
		_unknown_count += 1
		push_warning("GameplayTags: unknown tag queried '" + query + "' (counted)")
	var q: String = query.strip_edges()
	if q.is_empty():
		return false
	for t in owned:
		var tag: String = str(t).strip_edges()
		if tag == q or tag.begins_with(q + "."):
			return true
	return false


## Port-only: port dotted-prefix tag registry over gas.json; no shipped Script counterpart
## function
static func has_all_tags(owned: Array, queries: Array) -> bool:
	for q in queries:
		if not has_tag(owned, str(q)):
			return false
	return true


## Port-only: port dotted-prefix tag registry over gas.json; no shipped Script counterpart
## function
static func has_any_tag(owned: Array, queries: Array) -> bool:
	for q in queries:
		if has_tag(owned, str(q)):
			return true
	return false


## All tags implied by one owned tag, child first: "A.B.C" -> [A.B.C, A.B, A].
## Port-only: port dotted-prefix tag registry over gas.json; no shipped Script counterpart
## function
static func expand(tag: String) -> Array:
	var out: Array = []
	var cur: String = tag.strip_edges()
	while cur != "":
		out.append(cur)
		var idx: int = cur.rfind(".")
		if idx < 0:
			break
		cur = cur.substr(0, idx)
	return out
