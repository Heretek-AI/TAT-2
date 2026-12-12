// TAT-2 clean-room GDExtension entry points.
// ## Port-only: registration glue for the C++17/C++20 core (Spike S1 probe);
// gameplay classes register here per milestone with ## Steam: anchors.
#include "register_types.hpp"

#include "tat_core_ping.hpp"

#include <gdextension_interface.h>
#include <godot_cpp/classes/engine.hpp>
#include <godot_cpp/classes/os.hpp>
#include <godot_cpp/core/defs.hpp>
#include <godot_cpp/godot.hpp>
#include <godot_cpp/variant/utility_functions.hpp>

using namespace godot;

// ---------------------------------------------------------------------------
// LOAD CHECK: proves Godot loads this extension and can call into it.
// Any script can call it at runtime:
//   Engine.get_singleton("PluginLoadCheck_tatcore").report()
// ---------------------------------------------------------------------------
class PluginLoadCheck_tatcore : public Object {
	GDCLASS(PluginLoadCheck_tatcore, Object)

protected:
	static void _bind_methods() {
		ClassDB::bind_method(D_METHOD("report"), &PluginLoadCheck_tatcore::report);
	}

public:
	String report() const {
		OS *os = OS::get_singleton();
		Engine *engine = Engine::get_singleton();
		const Dictionary godot_version = engine->get_version_info();
		String os_version = os->get_version_alias();
		if (os_version.is_empty()) {
			os_version = os->get_version();
		}
		const String details = (os->get_distribution_name() + " " + os_version).strip_edges();
		const String system = details.is_empty() ? os->get_name() : vformat("%s (%s)", os->get_name(), details);
		const String plugin = String(get_class_static()).trim_prefix("PluginLoadCheck_");
		const String line = vformat("Plugin successfully loaded on %s, %s, Godot %s: %s", system,
				engine->get_architecture_name(), godot_version.get("string", "?"), plugin);
		UtilityFunctions::print(line);
		return line;
	}
};

static PluginLoadCheck_tatcore *load_check = nullptr;

static bool load_check_requested() {
	OS *os = OS::get_singleton();
	return os->get_environment("GITHUB_ACTIONS") == "true" ||
			os->get_cmdline_user_args().has("--godotpp-load-check");
}

void initialize_gdextension_types(ModuleInitializationLevel p_level) {
	if (p_level != MODULE_INITIALIZATION_LEVEL_SCENE) {
		return;
	}

	GDREGISTER_CLASS(TatCorePing)

	// The load check: keep it.
	GDREGISTER_INTERNAL_CLASS(PluginLoadCheck_tatcore)
	load_check = memnew(PluginLoadCheck_tatcore);
	Engine::get_singleton()->register_singleton(PluginLoadCheck_tatcore::get_class_static(), load_check);
	if (load_check_requested()) {
		load_check->report();
	}
}

void uninitialize_gdextension_types(ModuleInitializationLevel p_level) {
	if (p_level != MODULE_INITIALIZATION_LEVEL_SCENE) {
		return;
	}
	if (load_check != nullptr) {
		Engine::get_singleton()->unregister_singleton(PluginLoadCheck_tatcore::get_class_static());
		memdelete(load_check);
		load_check = nullptr;
	}
}

extern "C" {
// Initialization
GDExtensionBool GDE_EXPORT tatcore_init(GDExtensionInterfaceGetProcAddress p_get_proc_address, GDExtensionClassLibraryPtr p_library, GDExtensionInitialization *r_initialization) {
	GDExtensionBinding::InitObject init_obj(p_get_proc_address, p_library, r_initialization);
	init_obj.register_initializer(initialize_gdextension_types);
	init_obj.register_terminator(uninitialize_gdextension_types);
	init_obj.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE);

	return init_obj.init();
}
}
