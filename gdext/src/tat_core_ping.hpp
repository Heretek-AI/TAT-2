// TatCorePing — minimal native probe class for Spike S1.
// ## Port-only: clean-room spike proving godot-cpp 4.7 GDExtension loads and
// calls into Godot 4.7.2; no shipped UE5.5 counterpart (probe only).
#pragma once

#include <godot_cpp/classes/ref_counted.hpp>

using namespace godot;

class TatCorePing : public RefCounted {
	GDCLASS(TatCorePing, RefCounted)

protected:
	static void _bind_methods();

public:
	// Returns "pong" so GDScript/editor probes can prove the native call landed.
	String ping() const;
	// Returns the bits actually compiled in, so spikes can prove C++20.
	int64_t cpp_standard() const;
};
