// See bridge_core.h. Each function is the one of the same name in
// sim/bridge_sim.gd, line for line; keep them that way.
#include "bridge_core.h"

#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/packed_float64_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/packed_string_array.hpp>

#include <cmath>

using namespace godot;

// Godot's minf / clampf, exactly (std::min picks the other operand on a tie).
static inline double min_d(double a, double b) { return a < b ? a : b; }
static inline double clamp_d(double v, double lo, double hi) { return v < lo ? lo : (v > hi ? hi : v); }

template <typename T, typename P>
static std::vector<T> to_vec(const P &p) {
	std::vector<T> v(p.size());
	for (int64_t i = 0; i < p.size(); i++) {
		v[i] = (T)p[i];
	}
	return v;
}

static std::vector<double> to_f(const Variant &a) { return to_vec<double>(PackedFloat64Array(a)); }
static std::vector<int> to_i(const Variant &a) { return to_vec<int>(PackedInt32Array(a)); }
static std::vector<uint8_t> to_b(const Variant &a) {
	// Arrays of bools or a PackedByteArray.
	Array arr = a;
	std::vector<uint8_t> v(arr.size());
	for (int64_t i = 0; i < arr.size(); i++) {
		v[i] = bool(arr[i]) ? 1 : 0;
	}
	return v;
}

static PackedFloat64Array pf(const std::vector<double> &v) {
	PackedFloat64Array p;
	p.resize(v.size());
	if (!v.empty()) {
		memcpy(p.ptrw(), v.data(), v.size() * sizeof(double));
	}
	return p;
}
static PackedInt32Array pi(const std::vector<int> &v) {
	PackedInt32Array p;
	p.resize(v.size());
	for (size_t i = 0; i < v.size(); i++) {
		p.set(i, v[i]);
	}
	return p;
}
static PackedByteArray pb(const std::vector<uint8_t> &v) {
	PackedByteArray p;
	p.resize(v.size());
	if (!v.empty()) {
		memcpy(p.ptrw(), v.data(), v.size());
	}
	return p;
}

void BridgeCore::_bind_methods() {
	ClassDB::bind_method(D_METHOD("setup", "params"), &BridgeCore::setup);
	ClassDB::bind_method(D_METHOD("start", "settle", "delay"), &BridgeCore::start);
	ClassDB::bind_method(D_METHOD("step_n", "n"), &BridgeCore::step_n);
	ClassDB::bind_method(D_METHOD("frame"), &BridgeCore::frame);
	ClassDB::bind_method(D_METHOD("run", "max_steps"), &BridgeCore::run);
	ClassDB::bind_method(D_METHOD("release"), &BridgeCore::release);
	ClassDB::bind_method(D_METHOD("get_state"), &BridgeCore::get_state);
}

void BridgeCore::setup(const Dictionary &p) {
	DT = p["DT"];
	G = p["G"];
	SUB = p["SUB"];
	PART = p["PART"];
	STOP_TIME = p["STOP_TIME"];
	TIME_SLACK = p["TIME_SLACK"];
	FOLLOW = p["FOLLOW"];
	FAIL_PAUSE = p["FAIL_PAUSE"];
	CORNER_R = p["CORNER_R"];
	KC = p["KC"];
	CD = p["CD"];
	KG = p["KG"];
	CG = p["CG"];
	TYRE_ZETA = p["TYRE_ZETA"];
	TYRE_CAP = p["TYRE_CAP"];
	DECK = p["DECK"];
	EA = to_f(p["EA"]);
	DENS = to_f(p["DENS"]);
	LIMIT = to_f(p["LIMIT"]);
	SLACK_PUSHED = to_b(p["SLACK_PUSHED"]);
	SLACK_PULLED = to_b(p["SLACK_PULLED"]);
	BEND_HALF = to_f(p["BEND_HALF"]);
	ROAD_TOP = p["ROAD_TOP"];

	gap_left = p["gap_left"];
	gap_right = p["gap_right"];
	gap_ly = p["gap_ly"];
	gap_ry = p["gap_ry"];
	node_floor = p["node_floor"];
	wheel_floor = p["wheel_floor"];
	deck2_y = p["deck2_y"];
	spawn_back = p["spawn_back"];
	spawn_front = p["spawn_front"];
	max_speed = p["max_speed"];
	gravity_ramp = p["gravity_ramp"];
	damp = p["damp"];
	mass_scale = p["mass_scale"];
	prototype = p["prototype"];
	sync = p["sync"];
	wait_longest = p["wait_longest"];
	settling = p["settling"];

	g0 = to_i(p["g0"]);
	gx = to_f(p["gx"]);
	gy = to_f(p["gy"]);
	gnx = to_f(p["gnx"]);
	gny = to_f(p["gny"]);
	gbox = to_f(p["gbox"]);
	gwheel_y = to_f(p["gwheel_y"]);
	corners = to_f(p["corners"]);

	nx = to_f(p["nx"]);
	ny = to_f(p["ny"]);
	nvx = to_f(p["nvx"]);
	nvy = to_f(p["nvy"]);
	nm = to_f(p["nm"]);
	nfx = to_f(p["nfx"]);
	nfy = to_f(p["nfy"]);
	nfixed = to_b(p["nfixed"]);

	ba = to_i(p["ba"]);
	bb = to_i(p["bb"]);
	btype = to_i(p["btype"]);
	bl = to_f(p["bl"]);
	bstress = to_f(p["bstress"]);
	bk = to_f(p["bk"]);
	bbroken = to_b(p["bbroken"]);
	bstub = to_b(p["bstub"]);

	stiff = p["stiff"];
	bays = p["bays"];
	jp = to_i(p["jp"]);
	jq = to_i(p["jq"]);
	jn = to_i(p["jn"]);
	ja = to_i(p["ja"]);
	jb = to_i(p["jb"]);
	jrest = to_f(p["jrest"]);
	jk = to_f(p["jk"]);
	above = to_i(p["above"]);

	// The wheels as they stand before the first vehicle (two, at rest).
	wx = to_f(p["wx"]);
	wy = to_f(p["wy"]);
	wvx = to_f(p["wvx"]);
	wvy = to_f(p["wvy"]);
	wm = to_f(p["wm"]);
	wfx = to_f(p["wfx"]);
	wfy = to_f(p["wfy"]);
	wr = to_f(p["wr"]);
	nw = p["nw"];

	// The convoy: "car", "car stop", "car+van", "car+van stop",
	// "van&low:engine+wagon" (see lanes() in bridge_sim.gd).
	Dictionary vehicles = p["vehicles"];
	Array keys = p["convoy"];
	convoy.clear();
	for (int64_t i = 0; i < keys.size(); i++) {
		PackedStringArray parts = String(keys[i]).split(" ");
		ConvoyStep cs;
		cs.stops = parts.size() > 1 && parts[1] == "stop";
		PackedStringArray groups = parts[0].split("&");
		for (int64_t l = 0; l < groups.size(); l++) {
			cs.low.push_back(groups[l].begins_with("low:") ? 1 : 0);
			PackedStringArray names = groups[l].trim_prefix("low:").split("+");
			for (int64_t j = 0; j < names.size(); j++) {
				Dictionary v = vehicles[names[j]];
				cs.vehicles.push_back({ double(v["mass"]), double(v["wb"]), double(v["r"]), double(v["speed"]),
						double(v.get("follow", FOLLOW)) });
			}
			cs.ends.push_back((int)cs.vehicles.size());
		}
		convoy.push_back(cs);
	}
}

Dictionary BridgeCore::get_state() const {
	Dictionary d;
	d["nx"] = pf(nx);
	d["ny"] = pf(ny);
	d["nvx"] = pf(nvx);
	d["nvy"] = pf(nvy);
	d["nm"] = pf(nm);
	d["nfixed"] = pb(nfixed);
	d["ba"] = pi(ba);
	d["bb"] = pi(bb);
	d["btype"] = pi(btype);
	d["bl"] = pf(bl);
	d["bstress"] = pf(bstress);
	d["bk"] = pf(bk);
	d["bbroken"] = pb(bbroken);
	d["bstub"] = pb(bstub);
	d["wx"] = pf(wx);
	d["wy"] = pf(wy);
	d["wvx"] = pf(wvx);
	d["wvy"] = pf(wvy);
	d["wm"] = pf(wm);
	d["wr"] = pf(wr);
	d["vi"] = vi;
	d["nw"] = nw;
	d["lane_y"] = pf(lane_y);
	d["lane_to"] = pi(lane_to);
	d["lane_speed"] = pf(lane_speed);
	d["lane_extra"] = pf(lane_extra);
	d["lane_travel"] = pf(lane_travel);
	d["lane_stop"] = pf(lane_stop);
	d["lane_stuck"] = pf(lane_stuck);
	d["lane_res"] = pi(lane_res);
	d["wlane"] = pi(wlane);
	d["v_start"] = v_start;
	d["stops"] = stops;
	d["t"] = t;
	d["done"] = done;
	static const char *names[] = { "", "held", "failed" };
	d["result"] = String(names[result]);
	Array res;
	for (uint8_t r : results) {
		res.push_back(String(names[r]));
	}
	d["results"] = res;
	d["breaks"] = breaks;
	d["peak"] = peak;
	d["first_break_t"] = first_break_t;
	d["first_break_piece"] = first_break_piece;
	d["on_span_t"] = on_span_t;
	d["settling"] = settling;
	d["end_timer"] = end_timer;
	d["fail_t"] = fail_t;
	d["waiting"] = waiting;
	return d;
}

double BridgeCore::_contact(int s, double x, double y, double r) {
	int b = s * 4;
	if (x < gbox[b] - r || y < gbox[b + 1] - r || x > gbox[b + 2] + r || y > gbox[b + 3] + r) {
		return 0.0;
	}
	double best = -1e9;
	for (int i = g0[s]; i < g0[s + 1]; i++) {
		double d = (x - gx[i]) * gnx[i] + (y - gy[i]) * gny[i];
		if (d >= r) {
			return 0.0;
		}
		if (d > best) {
			best = d;
			_cnx = gnx[i];
			_cny = gny[i];
		}
	}
	return r - best;
}

void BridgeCore::_push_beam(int a, int b, double length, int type, bool stub) {
	ba.push_back(a);
	bb.push_back(b);
	bl.push_back(length);
	btype.push_back(type);
	bbroken.push_back(0);
	bstub.push_back(stub ? 1 : 0);
	bstress.push_back(0.0);
	bk.push_back(EA[type]);
}

void BridgeCore::start(bool settle, double delay) {
	t = 0.0;
	done = false;
	result = 0;
	results.clear();
	breaks = 0;
	peak = 0.0;
	first_break_t = -1.0;
	first_break_piece = -1;
	fail_t = -1.0;
	on_span_t = -1.0;
	start_delay = delay;
	vi = -1;
	if (settle) {
		settling = true;
		for (int i = 0; i < 2400; i++) {
			step();
		}
		for (size_t i = 0; i < nx.size(); i++) {
			nvx[i] = 0.0;
			nvy[i] = 0.0;
		}
	}
	settling = false;
	t = 0.0;
	peak = 0.0;
	if (delay <= 0.0) {
		_next_vehicle();
	}
}

void BridgeCore::_next_vehicle() {
	vi += 1;
	const ConvoyStep &cs = convoy[vi];
	group = cs.vehicles;
	nw = 2 * (int)group.size();
	wx.resize(nw);
	wy.resize(nw);
	wvx.resize(nw);
	wvy.resize(nw);
	wm.resize(nw);
	wfx.resize(nw);
	wfy.resize(nw);
	wr.resize(nw);
	wlane.resize(nw);
	const size_t nl = cs.ends.size();
	lane_y.resize(nl);
	lane_to.resize(nl);
	lane_speed.resize(nl);
	lane_extra.resize(nl);
	lane_travel.resize(nl);
	lane_stop.resize(nl);
	lane_stuck.resize(nl);
	lane_res.resize(nl);
	drive.resize(nl);
	stops = cs.stops;
	v_start = t;
	result = 0;
	waiting = false;
	int first = 0;
	for (size_t l = 0; l < nl; l++) {
		int end = cs.ends[l];
		lane_y[l] = cs.low[l] ? deck2_y : 0.0;
		lane_stop[l] = -1.0;
		lane_stuck[l] = 0.0;
		lane_res[l] = 0;
		double speed = group[first].speed;
		for (int j = first + 1; j < end; j++) {
			if (group[j].speed < speed) {
				speed = group[j].speed;
			}
		}
		lane_speed[l] = speed;
		drive[l] = speed;
		double rear = gap_left - spawn_back;
		if (spawn_front > 0.0 && vi > 0) {
			rear = gap_left - spawn_front - group[first].wb;
		}
		double set_off = spawn_front > 0.0 && vi == 0 ? 0.0 : speed;
		lane_extra[l] = 0.0;
		for (int j = first; j < end; j++) {
			const Vehicle &v = group[j];
			if (j > first) {
				double gap = group[j - 1].r + v.follow + v.r + v.wb;
				rear -= gap;
				lane_extra[l] += gap;
			}
			lane_travel[l] = gap_right + 14.0 - rear;
			double half = v.mass * mass_scale / 2.0;
			for (int k = 2 * j; k <= 2 * j + 1; k++) {
				wx[k] = rear + (k == 2 * j + 1 ? v.wb : 0.0);
				wy[k] = gap_ly + lane_y[l] - v.r;
				wvx[k] = set_off;
				wvy[k] = 0.0;
				wm[k] = half;
				wfx[k] = 0.0;
				wfy[k] = 0.0;
				wr[k] = v.r;
				wlane[k] = (int)l;
			}
		}
		first = end;
		lane_to[l] = 2 * first;
	}
	end_timer = 0.0;
}

void BridgeCore::step_n(int n) {
	for (int i = 0; i < n; i++) {
		step();
	}
}

void BridgeCore::frame() {
	for (int i = 0; i < SUB; i++) {
		if (done) {
			break;
		}
		step();
	}
}

void BridgeCore::run(int max_steps) {
	int guard = 0;
	while (!done && guard < max_steps) {
		step();
		guard += 1;
	}
}

void BridgeCore::step() {
	bool driving = !settling && vi >= 0;
	const double air = settling ? 4.0 : damp;
	double g = G;
	if (gravity_ramp > 0.0 && !settling && t < gravity_ramp) {
		g = G * (t / gravity_ramp);
	}
	const size_t nn = nx.size();
	for (size_t i = 0; i < nn; i++) {
		nfx[i] = -air * nvx[i] * nm[i];
		nfy[i] = nm[i] * g - air * nvy[i] * nm[i];
	}
	// A snap adds two stubs, processed in this same pass.
	size_t i = 0;
	while (i < ba.size()) {
		if (bbroken[i]) {
			i += 1;
			continue;
		}
		int a = ba[i];
		int b = bb[i];
		double dx = nx[b] - nx[a];
		double dy = ny[b] - ny[a];
		double length = std::sqrt(dx * dx + dy * dy);
		if (length < 1e-6) {
			i += 1;
			continue;
		}
		double ux = dx / length;
		double uy = dy / length;
		int type = btype[i];
		double strain = (length - bl[i]) / bl[i];
		if (SLACK_PUSHED[type] && strain < 0.0) {
			bstress[i] = 0.0;
			i += 1;
			continue;
		}
		// A snapped piece's halves are solid: they hold their length both ways.
		if (SLACK_PULLED[type] && strain > 0.0 && !bstub[i]) {
			bstress[i] = 0.0;
			if (strain > PART && !settling && !bstub[i]) {
				_snap((int)i);
			}
			i += 1;
			continue;
		}
		double relv = (nvx[b] - nvx[a]) * ux + (nvy[b] - nvy[a]) * uy;
		double f = bk[i] * strain + 26.0 * relv;
		nfx[a] += f * ux;
		nfy[a] += f * uy;
		nfx[b] -= f * ux;
		nfy[b] -= f * uy;
		double s = (strain < 0.0 ? -strain : strain) / LIMIT[type];
		bstress[i] = s;
		if (!settling && !bstub[i]) {
			if (s > peak) {
				peak = s;
			}
			if (s > 1.0) {
				_snap((int)i);
			}
		}
		i += 1;
	}
	if (stiff && !settling) {
		_bend_forces();
		_road_hits();
	}
	if (driving) {
		_vehicle_forces();
	}
	if (!corners.empty()) {
		_corner_forces();
	}
	const size_t ns = gwheel_y.size();
	for (size_t n = 0; n < nx.size(); n++) {
		if (nfixed[n]) {
			continue;
		}
		nvx[n] += nfx[n] / nm[n] * DT;
		nvy[n] += nfy[n] / nm[n] * DT;
		if (max_speed > 0.0) {
			nvx[n] = clamp_d(nvx[n], -max_speed, max_speed);
			nvy[n] = clamp_d(nvy[n], -max_speed, max_speed);
		}
		nx[n] += nvx[n] * DT;
		ny[n] += nvy[n] * DT;
		if (ny[n] > node_floor) {
			ny[n] = node_floor;
			nvy[n] = 0.0;
			nvx[n] *= 0.9;
		}
		for (size_t s = 0; s < ns; s++) {
			double depth = _contact((int)s, nx[n], ny[n], 0.0);
			if (depth > 0.0) {
				nx[n] += _cnx * depth;
				ny[n] += _cny * depth;
				double vn = nvx[n] * _cnx + nvy[n] * _cny;
				if (vn < 0.0) {
					nvx[n] -= vn * _cnx;
					nvy[n] -= vn * _cny;
				}
				nvx[n] *= 0.9;
				nvy[n] *= 0.9;
			}
		}
	}
	if (driving) {
		_vehicle_move();
	} else if (!settling && t + DT >= start_delay && !convoy.empty()) {
		_next_vehicle();
	}
	t += DT;
}

double BridgeCore::_over_road(int n) const {
	for (int k = 0; k < bays; k++) {
		if (nx[n] >= nx[k] && nx[n] <= nx[k + 1]) {
			if (bbroken[k]) {
				return 1e9;
			}
			return ny[n] - (ny[k] + (ny[k + 1] - ny[k]) * ((nx[n] - nx[k]) / (nx[k + 1] - nx[k])));
		}
	}
	return 1e9;
}

void BridgeCore::_bend_forces() {
	for (size_t q = 0; q < jn.size(); q++) {
		int i = jp[q];
		int j = jq[q];
		if (bbroken[i] || bbroken[j]) {
			continue;
		}
		int n = jn[q];
		int a = ja[q];
		int b = jb[q];
		double x1 = nx[n] - nx[a];
		double y1 = ny[n] - ny[a];
		double x2 = nx[b] - nx[n];
		double y2 = ny[b] - ny[n];
		double l1 = std::sqrt(x1 * x1 + y1 * y1);
		double l2 = std::sqrt(x2 * x2 + y2 * y2);
		if (l1 < 1e-6 || l2 < 1e-6) {
			continue;
		}
		int type = btype[i];
		double bend = (x1 * y2 - y1 * x2) / (l1 * l2) - jrest[q];
		double m = 0.0;
		if (SLACK_PULLED[type]) {
			double s1 = (bl[i] - l1) / bl[i];
			double s2 = (bl[j] - l2) / bl[j];
			double sq = s1 < s2 ? s1 : s2;
			if (sq <= 0.0 || sq >= LIMIT[type]) {
				continue;
			}
			double top = EA[type] * sq * BEND_HALF[type] * (1.0 - sq / LIMIT[type]);
			m = clamp_d(jk[q] * bend, -top, top);
		} else {
			double used = bstress[i] > bstress[j] ? bstress[i] : bstress[j];
			double left = 0.0;
			if (used < 1.0) {
				left = (1.0 - used) * LIMIT[type] * ((bl[i] + bl[j]) / 2.0) / BEND_HALF[type];
			}
			if (bend > left) {
				jrest[q] += bend - left;
				bend = left;
			} else if (bend < -left) {
				jrest[q] += bend + left;
				bend = -left;
			}
			m = jk[q] * bend;
		}
		double f1 = m / l1;
		double f2 = m / l2;
		double px = -y1 / l1 * f1;
		double py = x1 / l1 * f1;
		double qx = -y2 / l2 * f2;
		double qy = x2 / l2 * f2;
		nfx[a] -= px;
		nfy[a] -= py;
		nfx[n] += px + qx;
		nfy[n] += py + qy;
		nfx[b] -= qx;
		nfy[b] -= qy;
	}
}

void BridgeCore::_road_hits() {
	for (size_t q = 0; q < above.size(); q++) {
		int n = above[q];
		if (n < 0) {
			continue;
		}
		double d = _over_road(n);
		if (d <= -ROAD_TOP || d >= 1e8) {
			continue;
		}
		above[q] = -1;
		for (size_t i = 0; i < ba.size(); i++) {
			if (!bbroken[i] && !bstub[i] && btype[i] != DECK && (ba[i] == n || bb[i] == n)) {
				_snap((int)i);
			}
		}
	}
}

void BridgeCore::_corner_forces() {
	for (size_t c = 0; c + 1 < corners.size(); c += 2) {
		double cx = corners[c];
		double cy = corners[c + 1];
		for (size_t i = 0; i < ba.size(); i++) {
			if (bbroken[i]) {
				continue;
			}
			int a = ba[i];
			int b = bb[i];
			if ((nx[a] < cx - CORNER_R && nx[b] < cx - CORNER_R) || (nx[a] > cx + CORNER_R && nx[b] > cx + CORNER_R)) {
				continue;
			}
			if ((ny[a] < cy - CORNER_R && ny[b] < cy - CORNER_R) || (ny[a] > cy + CORNER_R && ny[b] > cy + CORNER_R)) {
				continue;
			}
			double ex = nx[b] - nx[a];
			double ey = ny[b] - ny[a];
			double el2 = ex * ex + ey * ey;
			if (el2 < 1e-6) {
				continue;
			}
			double tt = ((cx - nx[a]) * ex + (cy - ny[a]) * ey) / el2;
			if (tt <= 0.0 || tt >= 1.0) {
				continue;
			}
			double px = nx[a] + ex * tt;
			double py = ny[a] + ey * tt;
			double rx = px - cx;
			double ry = py - cy;
			double d = std::sqrt(rx * rx + ry * ry);
			if (d >= CORNER_R || d < 1e-6) {
				continue;
			}
			double ux = rx / d;
			double uy = ry / d;
			double vn = (nvx[a] + (nvx[b] - nvx[a]) * tt) * ux + (nvy[a] + (nvy[b] - nvy[a]) * tt) * uy;
			double f = KG * (CORNER_R - d) - CG * vn;
			if (f <= 0.0) {
				continue;
			}
			nfx[a] += f * ux * (1.0 - tt);
			nfy[a] += f * uy * (1.0 - tt);
			nfx[b] += f * ux * tt;
			nfy[b] += f * uy * tt;
		}
	}
}

void BridgeCore::_snap(int i) {
	int a = ba[i];
	int b = bb[i];
	bbroken[i] = 1;
	breaks += 1;
	if (first_break_t < 0.0) {
		first_break_t = t;
		first_break_piece = i;
	}
	double mx = (nx[a] + nx[b]) / 2.0;
	double my = (ny[a] + ny[b]) / 2.0;
	double mvx = (nvx[a] + nvx[b]) / 2.0;
	double mvy = (nvy[a] + nvy[b]) / 2.0;
	double hm = DENS[btype[i]] * bl[i] / 4.0 + 0.2;
	for (int k = 0; k < 2; k++) {
		nx.push_back(mx);
		ny.push_back(my);
		nvx.push_back(mvx);
		nvy.push_back(mvy);
		nm.push_back(hm);
		nfx.push_back(0.0);
		nfy.push_back(0.0);
		nfixed.push_back(0);
	}
	int last = (int)nx.size() - 1;
	double half = bl[i] / 2.0;
	int type = btype[i];
	_push_beam(a, last - 1, half, type, true);
	_push_beam(last, b, half, type, true);
	if (max_speed > 0.0) {
		double k_max = 0.8 * hm * (bl[i] / 2.0) / (DT * DT);
		size_t n = bk.size();
		bk[n - 1] = min_d(bk[n - 1], k_max);
		bk[n - 2] = min_d(bk[n - 2], k_max);
	}
}

void BridgeCore::release() {
	if (waiting) {
		_next_vehicle();
	}
}

// 13 s (plus the pair's extra length) was set on the Brook; a slow vehicle on a
// longer approach and span ran out of time on a bridge that held (a van and
// tractor pair on the Mill river: 592 to drive at 40). So also: the distance its
// last wheel has to drive at its speed, plus TIME_SLACK.
double BridgeCore::_time_limit() const {
	double stop = stops ? STOP_TIME : 0.0;
	double limit = 0.0;
	for (size_t l = 0; l < lane_to.size(); l++) {
		double old = 13.0 + stop + lane_extra[l] / lane_speed[l];
		double by_distance = lane_travel[l] / lane_speed[l] + TIME_SLACK + stop;
		double own = by_distance > old ? by_distance : old;
		limit = own > limit ? own : limit;
	}
	return limit;
}

bool BridgeCore::_stuck(size_t l, int from) {
	bool low = true;
	double moving = 0.0;
	for (int k = from; k < lane_to[l]; k++) {
		low = low && wy[k] > road_y(wx[k]) + lane_y[l] + 20.0;
		moving += std::fabs(wvx[k]);
		moving += std::fabs(wvy[k]);
	}
	bool slow = moving < 12.0 * (lane_to[l] - from) / 2;
	bool parked = stops && lane_stop[l] >= 0.0;
	if (low && slow && !parked) {
		lane_stuck[l] += DT;
	} else {
		lane_stuck[l] = 0.0;
	}
	return lane_stuck[l] > 1.0;
}

double BridgeCore::road_y(double x) const {
	if (x <= gap_left) {
		return gap_ly;
	}
	if (x >= gap_right) {
		return gap_ry;
	}
	return gap_ly + (gap_ry - gap_ly) * ((x - gap_left) / (gap_right - gap_left));
}

void BridgeCore::_vehicle_forces() {
	int from = 0;
	for (size_t l = 0; l < lane_to.size(); l++) {
		drive[l] = lane_speed[l];
		if (stops && lane_stop[l] > -2.0) {
			double mid = 0.0;
			for (int k = from; k < lane_to[l]; k++) {
				mid += wx[k];
			}
			if (lane_stop[l] < 0.0 && mid / (lane_to[l] - from) >= (gap_left + gap_right) / 2.0) {
				lane_stop[l] = t;
			}
			if (lane_stop[l] >= 0.0) {
				drive[l] = 0.0;
				if (t - lane_stop[l] > STOP_TIME) {
					lane_stop[l] = -2.0;
				}
			}
		}
		if (deck2_y > 0.0 && lane_res[l] == 2) {
			drive[l] = 0.0;
		}
		from = lane_to[l];
	}
	for (int k = 0; k < nw; k++) {
		wfx[k] = 0.0;
		wfy[k] = wm[k] * G;
	}
	for (size_t j = 0; j < group.size(); j++) {
		double wb = group[j].wb;
		int k0 = 2 * (int)j;
		bool dead = !prototype && lane_res[wlane[k0]] == 2;
		double axle_d = 40.0;
		if (dead) {
			axle_d = 400.0;
		} else if (!prototype) {
			axle_d = TYRE_ZETA * 2.0 * std::sqrt(90000.0 / wb * wm[k0] / 2.0);
		}
		int k1 = 2 * (int)j + 1;
		double dx = wx[k1] - wx[k0];
		double dy = wy[k1] - wy[k0];
		double length = std::sqrt(dx * dx + dy * dy);
		double ux = dx / length;
		double uy = dy / length;
		double f = 90000.0 * (length - wb) / wb * 10.0 / 10.0 + axle_d * ((wvx[k1] - wvx[k0]) * ux + (wvy[k1] - wvy[k0]) * uy);
		wfx[k0] += f * ux;
		wfy[k0] += f * uy;
		wfx[k1] -= f * ux;
		wfy[k1] -= f * uy;
	}
	for (int k = 0; k < nw; k++) {
		double r = wr[k];
		double speed = drive[wlane[k]];
		double low = lane_y[wlane[k]];
		bool dead = !prototype && lane_res[wlane[k]] == 2;
		double cd = CD;
		if (dead) {
			cd = 1.8 * std::sqrt(KC * wm[k]);
		} else if (!prototype) {
			cd = TYRE_ZETA * 2.0 * std::sqrt(KC * wm[k]);
		}
		bool on_bank = wx[k] < gap_left || wx[k] > gap_right;
		double ground = (wx[k] < gap_left ? gap_ly : gap_ry) + low;
		if (on_bank && wy[k] + r > ground && wy[k] < ground + r) {
			double pen = wy[k] + r - ground;
			double nf = prototype ? KC * pen - cd * wvy[k] : KC * pen + cd * wvy[k];
			if (nf < 0.0) {
				nf = 0.0;
			}
			wfy[k] -= nf;
			double df = 40.0 * wm[k] * (speed - wvx[k]);
			double cap = 0.9 * nf;
			if (df > cap) {
				df = cap;
			}
			if (df < -cap) {
				df = -cap;
			}
			wfx[k] += df;
		}
		for (size_t i = 0; i < ba.size(); i++) {
			if (bbroken[i] || btype[i] != DECK) {
				continue;
			}
			int a = ba[i];
			int b = bb[i];
			double ex = nx[b] - nx[a];
			double ey = ny[b] - ny[a];
			double el2 = ex * ex + ey * ey;
			if (el2 < 1e-6) {
				continue;
			}
			double tt = ((wx[k] - nx[a]) * ex + (wy[k] - ny[a]) * ey) / el2;
			if (tt < 0.0) {
				tt = 0.0;
			}
			if (tt > 1.0) {
				tt = 1.0;
			}
			double px = nx[a] + ex * tt;
			double py = ny[a] + ey * tt;
			double rx = wx[k] - px;
			double ry = wy[k] - py;
			double d = std::sqrt(rx * rx + ry * ry);
			if (d >= r || d < 1e-6) {
				continue;
			}
			double nnx = rx / d;
			double nny = ry / d;
			double svx = nvx[a] + (nvx[b] - nvx[a]) * tt;
			double svy = nvy[a] + (nvy[b] - nvy[a]) * tt;
			double vn = (wvx[k] - svx) * nnx + (wvy[k] - svy) * nny;
			double cdd = cd;
			if (!prototype) {
				double jm = nm[a] * (1.0 - tt) + nm[b] * tt;
				double mu = wm[k] * jm / (wm[k] + jm);
				cdd = min_d(cd, TYRE_CAP * mu / DT);
			}
			double big_n = KC * (r - d) - cdd * vn;
			if (big_n < 0.0) {
				big_n = 0.0;
			}
			double el = std::sqrt(el2);
			double tx = ex / el;
			double ty = ey / el;
			if (tx < 0.0) {
				tx = -tx;
				ty = -ty;
			}
			double vt = (wvx[k] - svx) * tx + (wvy[k] - svy) * ty;
			double big_f = 40.0 * wm[k] * (speed - vt);
			double c2 = 0.9 * big_n;
			if (big_f > c2) {
				big_f = c2;
			}
			if (big_f < -c2) {
				big_f = -c2;
			}
			if (nny > 0.0) {
				big_f = 0.0;
			}
			double fx = big_n * nnx + big_f * tx;
			double fy = big_n * nny + big_f * ty;
			wfx[k] += fx;
			wfy[k] += fy;
			nfx[a] -= fx * (1.0 - tt);
			nfy[a] -= fy * (1.0 - tt);
			nfx[b] -= fx * tt;
			nfy[b] -= fy * tt;
		}
	}
}

void BridgeCore::_vehicle_move() {
	const size_t ns = gwheel_y.size();
	for (int k = 0; k < nw; k++) {
		double r = wr[k];
		double low = lane_y[wlane[k]];
		wvx[k] += wfx[k] / wm[k] * DT;
		wvy[k] += wfy[k] / wm[k] * DT;
		wx[k] += wvx[k] * DT;
		wy[k] += wvy[k] * DT;
		if (wy[k] > gap_ly + low + r && wx[k] < gap_left + r) {
			wx[k] = gap_left + r;
			if (wvx[k] < 0.0) {
				wvx[k] = 0.0;
			}
		}
		if (wy[k] > gap_ry + low + r && wx[k] > gap_right - r) {
			wx[k] = gap_right - r;
			if (wvx[k] > 0.0) {
				wvx[k] = 0.0;
			}
		}
		if (wy[k] > wheel_floor) {
			wy[k] = wheel_floor;
			wvy[k] = 0.0;
			wvx[k] *= 0.9;
		}
		for (size_t s = 0; s < ns; s++) {
			if (wy[k] <= gwheel_y[s]) {
				continue;
			}
			double depth = _contact((int)s, wx[k], wy[k], r);
			if (depth > 0.0) {
				wx[k] += _cnx * depth;
				wy[k] += _cny * depth;
				double vn = wvx[k] * _cnx + wvy[k] * _cny;
				if (vn < 0.0) {
					wvx[k] -= vn * _cnx;
					wvy[k] -= vn * _cny;
				}
				wvx[k] *= 0.9;
				wvy[k] *= 0.9;
			}
		}
	}
	if (on_span_t < 0.0 && wx[0] > gap_left) {
		on_span_t = t;
	}
	if (result == 0) {
		int from = 0;
		bool across = true;
		for (size_t l = 0; l < lane_to.size(); l++) {
			if (lane_res[l] == 0) {
				int last = lane_to[l] - 2;
				bool fallen = false;
				for (int k = from; k < lane_to[l]; k++) {
					fallen = fallen || wy[k] > road_y(wx[k]) + lane_y[l] + 45.0;
				}
				if (wx[last] > gap_right + 14.0 && wy[last] < gap_ry + lane_y[l]) {
					lane_res[l] = 1;
				} else if (fallen) {
					lane_res[l] = 2;
				} else if (t - v_start > _time_limit()) {
					lane_res[l] = 2;
				} else if (max_speed > 0.0 && _stuck(l, from)) {
					lane_res[l] = 2;
				}
			}
			if (lane_res[l] == 2) {
				result = 2;
			}
			across = across && lane_res[l] == 1;
			from = lane_to[l];
		}
		if (across) {
			result = 1;
		}
		if (result != 0) {
			results.push_back((uint8_t)result);
			if (result == 2 && fail_t < 0.0) {
				fail_t = t;
			}
		}
	} else {
		end_timer += DT;
		if (end_timer > (result == 1 ? 0.5 : FAIL_PAUSE)) {
			if (result == 1 && vi + 1 < (int)convoy.size()) {
				if (sync) {
					waiting = true;
				} else if (!wait_longest || t - v_start >= _time_limit() + FAIL_PAUSE) {
					_next_vehicle();
				}
			} else {
				done = true;
			}
		}
	}
}
