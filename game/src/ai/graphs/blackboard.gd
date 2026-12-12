extends RefCounted
## Authored blackboard runtime for `BB_NPC_Base` (dump2 `tat2.dump2.ai_graphs/1`,
## wired by `tools/parse_ai_graphs.py` -> `game/data/generated/ai/ai_graphs.json`).
##
## The shipped blackboard authors 40 typed keys, every one of them
## `instance_synced = false` (verified in the dump2 producer output). This
## class implements exactly that contract:
##
## * Typed key store: `set_value`/`get_value` validate against the authored
##   key type. Unknown keys and type mismatches are counted warnings
##   (`unknown_key_count`, `type_mismatch_count`), never silent no-ops and
##   never a crash -- a refused write leaves the previous value intact.
## * Non-synced keys are per-instance storage, initialised to the UE type
##   default (Bool false, numeric 0, Vector/Rotator zero, refs null). Two
##   blackboards built from the same definition never see each other's
##   non-synced values.
## * Synced keys (`instance_synced = true`) pass through to the shared store
##   carried in the definition dictionary (`shared_store`, a Dictionary the
##   caller supplies to share, or one minted per instance by default). No
##   `BB_NPC_Base` key takes this path; it exists so a future authored
##   blackboard with synced keys lands on a defined mechanism instead of
##   ad-hoc code, and it is pinned here by synthetic fixture only.
##
## Key types with no Godot-native equivalent (UtilityStateTarget,
## SOClaimHandle, Class) store their value verbatim and accept any write;
## that is a deliberate, documented passthrough, not a faked conversion.

# Authored key-type name -> validation category.
const _TYPE_CATEGORY := {
	"BlackboardKeyType_Bool": "bool",
	"BlackboardKeyType_Int": "int",
	"BlackboardKeyType_Float": "float",
	"BlackboardKeyType_Vector": "vector",
	"BlackboardKeyType_Rotator": "vector",
	"BlackboardKeyType_Name": "string",
	"BlackboardKeyType_Enum": "string",
	"BlackboardKeyType_SingleGameplayTag": "string",
	"BlackboardKeyType_Object": "object",
}

var _defs: Dictionary = {}  # key name -> {"type", "instance_synced", "category"}
var _values: Dictionary = {}  # per-instance (non-synced) storage
var _shared: Dictionary = {}  # synced storage (definition-carried)
var unknown_key_count: int = 0
var type_mismatch_count: int = 0


## Steam: BB_NPC_Base Keys[].KeyType UE type defaults
## (extracted/json/AI/Blackboards/BB_NPC_Base.json)
static func default_for_type(key_type: String) -> Variant:
	match _TYPE_CATEGORY.get(key_type, "any"):
		"bool":
			return false
		"int":
			return 0
		"float":
			return 0.0
		"vector":
			return Vector3.ZERO
		"string":
			return ""
		"object":
			return null
		_:
			return null


## Builds a blackboard from one generated blackboard definition:
## `{"name": ..., "keys": [{"name", "type", "instance_synced"}, ...]}`.
## If the definition carries a `shared_store` Dictionary, synced keys live
## there (share it across instances to share synced values); otherwise each
## instance mints its own.
## Steam: BB_NPC_Base Keys[] EntryName/KeyType/bInstanceSynced
## (extracted/json/AI/Blackboards/BB_NPC_Base.json)
func setup(definition: Dictionary) -> void:
	_defs.clear()
	_values.clear()
	var shared: Variant = definition.get("shared_store")
	if shared is Dictionary:
		_shared = shared
	else:
		_shared = {}
	for key in definition.get("keys", []):
		if not (key is Dictionary):
			continue
		var key_name: String = str(key.get("name", ""))
		if key_name == "":
			continue
		var key_type: String = str(key.get("type", ""))
		_defs[key_name] = {
			"type": key_type,
			"instance_synced": bool(key.get("instance_synced", false)),
			"category": _TYPE_CATEGORY.get(key_type, "any"),
		}


## Steam: BB_NPC_Base Keys[].EntryName membership lookup
## (extracted/json/AI/Blackboards/BB_NPC_Base.json)
func has_key(key_name: String) -> bool:
	return _defs.has(key_name)


## Steam: BB_NPC_Base Keys[].KeyType authored key type
## (extracted/json/AI/Blackboards/BB_NPC_Base.json)
func key_type(key_name: String) -> String:
	if not _defs.has(key_name):
		_count_unknown(key_name)
		return ""
	return str(_defs[key_name].get("type", ""))


## Steam: BB_NPC_Base Keys[].bInstanceSynced sync flag
## (extracted/json/AI/Blackboards/BB_NPC_Base.json)
func is_instance_synced(key_name: String) -> bool:
	if not _defs.has(key_name):
		_count_unknown(key_name)
		return false
	return bool(_defs[key_name].get("instance_synced", false))


## Writes `value` to an authored key. Returns false (and counts) on an
## unknown key or a type mismatch; a refused write changes nothing.
## Steam: BB_NPC_Base typed key store write (KeyType-validated)
## (extracted/json/AI/Blackboards/BB_NPC_Base.json)
func set_value(key_name: String, value: Variant) -> bool:
	if not _defs.has(key_name):
		_count_unknown(key_name)
		return false
	var def: Dictionary = _defs[key_name]
	if not _type_ok(str(def.get("category", "any")), value):
		type_mismatch_count += 1
		push_warning(
			"blackboard.gd: type mismatch writing %s into %s key '%s'"
			% [str(value), str(def.get("type", "?")), key_name]
		)
		return false
	var stored: Variant = value
	if str(def.get("category", "")) == "float" and value is int:
		stored = float(value)
	if str(def.get("category", "")) == "string" and value is StringName:
		stored = str(value)
	if bool(def.get("instance_synced", false)):
		_shared[key_name] = stored
	else:
		_values[key_name] = stored
	return true


## Reads an authored key. Unknown keys return `default_value` and count;
## known-but-unset keys return the authored type's default.
## Steam: BB_NPC_Base typed key store read with type defaults
## (extracted/json/AI/Blackboards/BB_NPC_Base.json)
func get_value(key_name: String, default_value: Variant = null) -> Variant:
	if not _defs.has(key_name):
		_count_unknown(key_name)
		return default_value
	var def: Dictionary = _defs[key_name]
	var store: Dictionary = _shared if bool(def.get("instance_synced", false)) else _values
	if store.has(key_name):
		return store[key_name]
	return default_for_type(str(def.get("type", "")))


## Port-only: port-local unknown-key/type-mismatch diagnostic counters;
## BB_NPC_Base ships key definitions only, no counter-reset counterpart.
func reset_counters() -> void:
	unknown_key_count = 0
	type_mismatch_count = 0


## Port-only: port-local unknown-key warning counter for BB_NPC_Base lookups.
func _count_unknown(key_name: String) -> void:
	unknown_key_count += 1
	push_warning("blackboard.gd: unknown blackboard key '%s'" % key_name)


## Steam: BB_NPC_Base Keys[].KeyType validation categories
## (extracted/json/AI/Blackboards/BB_NPC_Base.json)
static func _type_ok(category: String, value: Variant) -> bool:
	match category:
		"bool":
			return value is bool
		"int":
			return value is int
		"float":
			return value is int or value is float
		"vector":
			return value is Vector3
		"string":
			return value is String or value is StringName
		"object":
			return value == null or value is Object
		_:  # "any": authored types with no Godot equivalent pass through
			return true
