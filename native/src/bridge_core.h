// The bridge physics of sim/bridge_sim.gd, in C++: the same 2D mass-spring
// simulation, operation for operation, so it gives the same numbers bit for
// bit (64-bit floats, the same order of operations, no fused multiply-add:
// built with -ffp-contract=off). sim/bridge_sim.gd builds the bridge, hands it
// over with setup() and copies the state back with get_state().
//
// Any change to the physics goes into both files, and tools/test_native.gd
// checks they still agree.
#pragma once

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/dictionary.hpp>

#include <cstdint>
#include <vector>

namespace godot {

class BridgeCore : public RefCounted {
	GDCLASS(BridgeCore, RefCounted)

public:
	void setup(const Dictionary &p);
	void start(bool settle, double delay);
	void step_n(int n);
	void frame();
	void run(int max_steps);
	void release();
	Dictionary get_state() const;

protected:
	static void _bind_methods();

private:
	struct Vehicle {
		double mass, wb, r, speed, follow;
	};
	struct ConvoyStep {
		std::vector<Vehicle> vehicles;
		// Where each lane's vehicles end, and whether it is the lower deck's.
		std::vector<int> ends;
		std::vector<uint8_t> low;
		bool stops;
	};

	// Constants, from bridge_sim.gd.
	double DT = 0, G = 0, PART = 0, STOP_TIME = 0, TIME_SLACK = 0, FOLLOW = 0, FAIL_PAUSE = 0, CORNER_R = 0;
	double KC = 0, CD = 0, KG = 0, CG = 0, TYRE_ZETA = 0, TYRE_CAP = 0;
	int SUB = 10;
	int DECK = 0;
	std::vector<double> EA, DENS, LIMIT, BEND_HALF;
	double ROAD_TOP = 0;
	std::vector<uint8_t> SLACK_PUSHED, SLACK_PULLED;

	// The gap and settings.
	double gap_left = 0, gap_right = 0, gap_ly = 0, gap_ry = 0;
	double node_floor = 0, wheel_floor = 0, deck2_y = 0, spawn_back = 0, spawn_front = 0, max_speed = 0, gravity_ramp = 0;
	double damp = 0.25;
	double mass_scale = 1.0;
	bool prototype = false, sync = false, wait_longest = false;

	// Terrain.
	std::vector<int> g0;
	std::vector<double> gx, gy, gnx, gny, gbox, gwheel_y, corners;
	double _cnx = 0, _cny = 0;

	// Joints.
	std::vector<double> nx, ny, nvx, nvy, nm, nfx, nfy;
	std::vector<uint8_t> nfixed;

	// Pieces.
	std::vector<int> ba, bb, btype;
	std::vector<double> bl, bstress, bk;
	std::vector<uint8_t> bbroken, bstub;

	// Stiff joints.
	bool stiff = false;
	int bays = 0;
	std::vector<int> jp, jq, jn, ja, jb, above;
	std::vector<double> jrest, jk;

	// The convoy.
	std::vector<ConvoyStep> convoy;
	int vi = -1;
	std::vector<Vehicle> group;
	int nw = 2;
	std::vector<double> lane_y = { 0 }, lane_speed = { 0 }, lane_extra = { 0 }, lane_travel = { 0 }, lane_stop = { -1 }, lane_stuck = { 0 }, drive = { 0 };
	std::vector<int> lane_to = { 2 }, lane_res = { 0 }, wlane = { 0, 0 };
	double v_start = 0;
	bool stops = false;
	std::vector<double> wx, wy, wvx, wvy, wm, wfx, wfy, wr;

	// State. result: 0 none yet, 1 held, 2 failed.
	double t = 0;
	bool done = false;
	int result = 0;
	std::vector<uint8_t> results;
	int breaks = 0;
	double peak = 0, first_break_t = -1.0, on_span_t = -1.0;
	bool settling = true;
	double end_timer = 0, start_delay = 0, fail_t = -1.0;
	bool waiting = false;
	int first_break_piece = -1;

	double _contact(int s, double x, double y, double r);
	void _push_beam(int a, int b, double length, int type, bool stub);
	void _next_vehicle();
	void step();
	double _over_road(int n) const;
	void _bend_forces();
	void _road_hits();
	void _corner_forces();
	void _snap(int i);
	double _time_limit() const;
	bool _stuck(size_t l, int from);
	double road_y(double x) const;
	void _vehicle_forces();
	void _vehicle_move();
};

} // namespace godot
