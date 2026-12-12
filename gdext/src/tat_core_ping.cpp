// TatCorePing — minimal native probe class for Spike S1.
// ## Port-only: clean-room spike proving godot-cpp 4.7 GDExtension loads and
// calls into Godot 4.7.2; no shipped UE5.5 counterpart (probe only).
#include "tat_core_ping.hpp"

#include <godot_cpp/core/class_db.hpp>

void TatCorePing::_bind_methods() {
	ClassDB::bind_method(D_METHOD("ping"), &TatCorePing::ping);
	ClassDB::bind_method(D_METHOD("cpp_standard"), &TatCorePing::cpp_standard);
}

String TatCorePing::ping() const {
	return "pong";
}

int64_t TatCorePing::cpp_standard() const {
	return static_cast<int64_t>(__cplusplus);
}
