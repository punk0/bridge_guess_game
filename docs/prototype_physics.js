// ---- Bridge physics core (no DOM). Deterministic: fixed timestep, only + - * / sqrt. ----
var W = { width: 420, left: 60, right: 360, deckY: 100, anchorY: 158, waterY: 205, seg: 50 };
var DT = 1 / 600, SUB = 10, G = 300;
var MAT = {
  deck:  { ea: 900000, dens: 0.012, limit: 0.020 },
  beam:  { ea: 900000, dens: 0.007, limit: 0.020 },
  cable: { ea: 600000, dens: 0.002, limit: 0.022 }
};
var VEHICLES = {
  car:   { name: 'Car',   mass: 13, wb: 24, r: 6.5, speed: 78 },
  van:   { name: 'Van',   mass: 19, wb: 30, r: 7,   speed: 72 },
  truck: { name: 'Truck', mass: 28, wb: 40, r: 7.5, speed: 64 }
};

function Builder() {
  this.nodes = []; this.beams = [];
  this.deck = [];
  for (var i = 0; i <= 6; i++) this.deck.push(this.node(W.left + i * W.seg, W.deckY, i === 0 || i === 6));
  for (i = 0; i < 6; i++) this.beam(this.deck[i], this.deck[i + 1], 'deck');
}
Builder.prototype.node = function (x, y, fixed) {
  this.nodes.push({ x: x, y: y, vx: 0, vy: 0, m: 0.15, fixed: !!fixed, fx: 0, fy: 0 });
  return this.nodes.length - 1;
};
Builder.prototype.beam = function (a, b, type) {
  var A = this.nodes[a], B = this.nodes[b];
  var dx = B.x - A.x, dy = B.y - A.y, L = Math.sqrt(dx * dx + dy * dy);
  var m = MAT[type || 'beam'].dens * L;
  A.m += m / 2; B.m += m / 2;
  this.beams.push({ a: a, b: b, L: L, type: type || 'beam', broken: false, stub: false, stress: 0 });
};
Builder.prototype.chain = function (ids, type) { for (var i = 0; i < ids.length - 1; i++) this.beam(ids[i], ids[i + 1], type); };

// ---- Designs. Each returns a Builder. d = deck node ids 0..6 (0 and 6 are fixed on the banks). ----
var DESIGNS = {
  // Full triangulated truss above the deck.
  warren: function () {
    var b = new Builder(), d = b.deck, t = [];
    for (var i = 0; i < 6; i++) t.push(b.node(W.left + 25 + i * 50, W.deckY - 44));
    b.chain(t);
    for (i = 0; i < 6; i++) { b.beam(d[i], t[i]); b.beam(t[i], d[i + 1]); }
    return b;
  },
  // Same truss with the top chord left open in the middle.
  warrenGap: function () {
    var b = new Builder(), d = b.deck, t = [];
    for (var i = 0; i < 6; i++) t.push(b.node(W.left + 25 + i * 50, W.deckY - 44));
    b.chain([t[0], t[1], t[2]]); b.chain([t[3], t[4], t[5]]);
    for (i = 0; i < 6; i++) { b.beam(d[i], t[i]); b.beam(t[i], d[i + 1]); }
    return b;
  },
  // Triangulated arch under the deck, springing from the cliff faces.
  archBraced: function () {
    var b = new Builder(), d = b.deck;
    var aL = b.node(W.left, W.anchorY, true), aR = b.node(W.right, W.anchorY, true);
    var ys = [0, 128, 112, 107, 112, 128, 0], a = [aL];
    for (var i = 1; i <= 5; i++) a.push(b.node(W.left + i * 50, ys[i]));
    a.push(aR);
    b.chain(a);
    for (i = 1; i <= 5; i++) b.beam(d[i], a[i]);
    b.beam(d[0], a[1]); b.beam(d[1], a[2]); b.beam(d[2], a[3]);
    b.beam(d[6], a[5]); b.beam(d[5], a[4]); b.beam(d[4], a[3]);
    return b;
  },
  // Same arch with posts only, no diagonals.
  archPosts: function () {
    var b = new Builder(), d = b.deck;
    var aL = b.node(W.left, W.anchorY, true), aR = b.node(W.right, W.anchorY, true);
    var ys = [0, 128, 112, 107, 112, 128, 0], a = [aL];
    for (var i = 1; i <= 5; i++) a.push(b.node(W.left + i * 50, ys[i]));
    a.push(aR);
    b.chain(a);
    for (i = 1; i <= 5; i++) b.beam(d[i], a[i]);
    return b;
  },
  // Two towers on the banks, cables fanning to every deck joint.
  cableStay: function () {
    var b = new Builder(), d = b.deck;
    var tL = b.node(W.left, W.deckY - 70, true), tR = b.node(W.right, W.deckY - 70, true);
    b.beam(d[0], tL); b.beam(d[6], tR);
    b.beam(tL, d[1], 'cable'); b.beam(tL, d[2], 'cable'); b.beam(tL, d[3], 'cable');
    b.beam(tR, d[5], 'cable'); b.beam(tR, d[4], 'cable'); b.beam(tR, d[3], 'cable');
    return b;
  },
  // One tower only: the far half hangs from nothing.
  cableHalf: function () {
    var b = new Builder(), d = b.deck;
    var tL = b.node(W.left, W.deckY - 70, true);
    b.beam(d[0], tL);
    b.beam(tL, d[1], 'cable'); b.beam(tL, d[2], 'cable'); b.beam(tL, d[3], 'cable');
    return b;
  },
  // Angled struts from the cliff faces to the third points, plus a braced centre.
  strutBraced: function () {
    var b = new Builder(), d = b.deck;
    var aL = b.node(W.left, W.anchorY, true), aR = b.node(W.right, W.anchorY, true);
    var m = b.node(W.left + 150, W.deckY + 34);
    b.beam(aL, d[1]); b.beam(aL, d[2]); b.beam(aR, d[5]); b.beam(aR, d[4]);
    b.beam(d[2], m); b.beam(d[4], m); b.beam(d[3], m);
    return b;
  },
  // Struts only near the banks; the centre is a bare plank run.
  strutShort: function () {
    var b = new Builder(), d = b.deck;
    var aL = b.node(W.left, W.anchorY, true), aR = b.node(W.right, W.anchorY, true);
    b.beam(aL, d[1]); b.beam(aL, d[2]); b.beam(aR, d[5]); b.beam(aR, d[4]);
    return b;
  },
  // Truss above, but only over the middle four bays.
  trussShort: function () {
    var b = new Builder(), d = b.deck, t = [];
    for (var i = 1; i < 5; i++) t.push(b.node(W.left + 25 + i * 50, W.deckY - 44));
    b.chain(t);
    for (i = 0; i < 4; i++) { b.beam(d[i + 1], t[i]); b.beam(t[i], d[i + 2]); }
    return b;
  },
  // A single king post triangle over the middle bays only.
  kingPost: function () {
    var b = new Builder(), d = b.deck;
    var t = b.node(W.left + 150, W.deckY - 48);
    b.beam(t, d[2]); b.beam(t, d[3]); b.beam(t, d[4]);
    return b;
  },
  // Struts on the left bank only.
  strutOne: function () {
    var b = new Builder(), d = b.deck;
    var aL = b.node(W.left, W.anchorY, true);
    b.beam(aL, d[1]); b.beam(aL, d[2]); b.beam(aL, d[3]);
    return b;
  },
  // One tower, one cable to the middle.
  cableOne: function () {
    var b = new Builder(), d = b.deck;
    var tL = b.node(W.left, W.deckY - 70, true);
    b.beam(d[0], tL); b.beam(tL, d[3], 'cable');
    return b;
  },
  // Truss above with every other diagonal left out.
  trussSparse: function () {
    var b = new Builder(), d = b.deck, t = [];
    for (var i = 0; i < 6; i++) t.push(b.node(W.left + 25 + i * 50, W.deckY - 44));
    b.chain(t);
    for (i = 0; i < 6; i++) { b.beam(d[i], t[i]); }
    b.beam(t[5], d[6]);
    return b;
  },
  // Deep truss under the deck.
  underTruss: function () {
    var b = new Builder(), d = b.deck, u = [];
    for (var i = 0; i < 6; i++) u.push(b.node(W.left + 25 + i * 50, W.deckY + 40));
    b.chain(u);
    for (i = 0; i < 6; i++) { b.beam(d[i], u[i]); b.beam(u[i], d[i + 1]); }
    return b;
  }
};

function Sim(designKey, vehicleKey) {
  var b = DESIGNS[designKey]();
  this.nodes = b.nodes; this.beams = b.beams;
  this.veh = VEHICLES[vehicleKey]; this.vehicleKey = vehicleKey;
  this.t = 0; this.done = false; this.result = null; this.breaks = 0; this.peak = 0; this.firstBreakT = -1;
  this.settling = true;
  for (var i = 0; i < 2400; i++) this.step();   // settle under self-weight, no breaking
  for (i = 0; i < this.nodes.length; i++) { this.nodes[i].vx = 0; this.nodes[i].vy = 0; }
  this.settling = false; this.t = 0; this.peak = 0;
  var v = this.veh, y = W.deckY - v.r;
  this.wheels = [
    { x: 8, y: y, vx: v.speed, vy: 0, m: v.mass / 2, fx: 0, fy: 0 },
    { x: 8 + v.wb, y: y, vx: v.speed, vy: 0, m: v.mass / 2, fx: 0, fy: 0 }
  ];
  this.endTimer = 0;
}

Sim.prototype.step = function () {
  var nodes = this.nodes, beams = this.beams, i, n, bm;
  var damp = this.settling ? 4.0 : 0.25;
  for (i = 0; i < nodes.length; i++) { n = nodes[i]; n.fx = -damp * n.vx * n.m; n.fy = n.m * G - damp * n.vy * n.m; }
  for (i = 0; i < beams.length; i++) {
    bm = beams[i]; if (bm.broken) continue;
    var A = nodes[bm.a], B = nodes[bm.b];
    var dx = B.x - A.x, dy = B.y - A.y, len = Math.sqrt(dx * dx + dy * dy);
    if (len < 1e-6) continue;
    var ux = dx / len, uy = dy / len, mat = MAT[bm.type];
    var strain = (len - bm.L) / bm.L;
    if (bm.type === 'cable' && strain < 0) { bm.stress = 0; continue; }
    var relv = (B.vx - A.vx) * ux + (B.vy - A.vy) * uy;
    var f = mat.ea * strain + 26 * relv;
    A.fx += f * ux; A.fy += f * uy; B.fx -= f * ux; B.fy -= f * uy;
    var s = (strain < 0 ? -strain : strain) / mat.limit;
    bm.stress = s;
    if (!this.settling && !bm.stub) {
      if (s > this.peak) this.peak = s;
      if (s > 1) this.snap(bm);
    }
  }
  if (!this.settling) this.vehicleForces();
  for (i = 0; i < nodes.length; i++) {
    n = nodes[i]; if (n.fixed) continue;
    n.vx += n.fx / n.m * DT; n.vy += n.fy / n.m * DT;
    n.x += n.vx * DT; n.y += n.vy * DT;
    if (n.y > W.waterY + 60) { n.y = W.waterY + 60; n.vy = 0; n.vx *= 0.9; }
  }
  if (!this.settling) this.vehicleMove();
  this.t += DT;
};

// A snapped beam becomes two dangling halves.
Sim.prototype.snap = function (bm) {
  var nodes = this.nodes, A = nodes[bm.a], B = nodes[bm.b];
  bm.broken = true; this.breaks++;
  if (this.firstBreakT < 0) this.firstBreakT = this.t;
  var mx = (A.x + B.x) / 2, my = (A.y + B.y) / 2, mvx = (A.vx + B.vx) / 2, mvy = (A.vy + B.vy) / 2;
  var hm = MAT[bm.type].dens * bm.L / 4 + 0.2;
  nodes.push({ x: mx, y: my, vx: mvx, vy: mvy, m: hm, fixed: false, fx: 0, fy: 0 });
  nodes.push({ x: mx, y: my, vx: mvx, vy: mvy, m: hm, fixed: false, fx: 0, fy: 0 });
  var type = bm.type === 'cable' ? 'cable' : bm.type;
  this.beams.push({ a: bm.a, b: nodes.length - 2, L: bm.L / 2, type: type, broken: false, stub: true, stress: 0 });
  this.beams.push({ a: nodes.length - 1, b: bm.b, L: bm.L / 2, type: type, broken: false, stub: true, stress: 0 });
};

Sim.prototype.vehicleForces = function () {
  var ws = this.wheels, v = this.veh, nodes = this.nodes, beams = this.beams, k, i;
  var KC = 26000, CD = 60;
  for (k = 0; k < 2; k++) { ws[k].fx = 0; ws[k].fy = ws[k].m * G; }
  // axle link
  var dx = ws[1].x - ws[0].x, dy = ws[1].y - ws[0].y, len = Math.sqrt(dx * dx + dy * dy);
  var ux = dx / len, uy = dy / len;
  var f = 90000 * (len - v.wb) / v.wb * 10 / 10 + 40 * ((ws[1].vx - ws[0].vx) * ux + (ws[1].vy - ws[0].vy) * uy);
  ws[0].fx += f * ux; ws[0].fy += f * uy; ws[1].fx -= f * ux; ws[1].fy -= f * uy;
  for (k = 0; k < 2; k++) {
    var w = ws[k];
    // banks
    if ((w.x < W.left || w.x > W.right) && w.y + v.r > W.deckY && w.y < W.deckY + v.r) {
      var pen = w.y + v.r - W.deckY;
      var nf = KC * pen - CD * w.vy; if (nf < 0) nf = 0;
      w.fy -= nf;
      var df = 40 * w.m * (v.speed - w.vx), cap = 0.9 * nf;
      if (df > cap) df = cap; if (df < -cap) df = -cap;
      w.fx += df;
    }
    for (i = 0; i < beams.length; i++) {
      var bm = beams[i]; if (bm.broken || bm.type !== 'deck') continue;
      var A = nodes[bm.a], B = nodes[bm.b];
      var ex = B.x - A.x, ey = B.y - A.y, el2 = ex * ex + ey * ey;
      if (el2 < 1e-6) continue;
      var t = ((w.x - A.x) * ex + (w.y - A.y) * ey) / el2;
      if (t < 0) t = 0; if (t > 1) t = 1;
      var px = A.x + ex * t, py = A.y + ey * t;
      var rx = w.x - px, ry = w.y - py, d = Math.sqrt(rx * rx + ry * ry);
      if (d >= v.r || d < 1e-6) continue;
      var nx = rx / d, ny = ry / d;
      var svx = A.vx + (B.vx - A.vx) * t, svy = A.vy + (B.vy - A.vy) * t;
      var vn = (w.vx - svx) * nx + (w.vy - svy) * ny;
      var N = KC * (v.r - d) - CD * vn; if (N < 0) N = 0;
      var el = Math.sqrt(el2), tx = ex / el, ty = ey / el;
      if (tx < 0) { tx = -tx; ty = -ty; }
      var vt = (w.vx - svx) * tx + (w.vy - svy) * ty;
      var F = 40 * w.m * (v.speed - vt), c2 = 0.9 * N;
      if (F > c2) F = c2; if (F < -c2) F = -c2;
      if (ny > 0) F = 0;                       // no traction from underneath
      var Fx = N * nx + F * tx, Fy = N * ny + F * ty;
      w.fx += Fx; w.fy += Fy;
      A.fx -= Fx * (1 - t); A.fy -= Fy * (1 - t);
      B.fx -= Fx * t; B.fy -= Fy * t;
    }
  }
};

Sim.prototype.vehicleMove = function () {
  var ws = this.wheels, v = this.veh, k;
  for (k = 0; k < 2; k++) {
    var w = ws[k];
    w.vx += w.fx / w.m * DT; w.vy += w.fy / w.m * DT;
    w.x += w.vx * DT; w.y += w.vy * DT;
    if (w.y > W.deckY + v.r) {                 // inside the gorge: cliff walls
      if (w.x < W.left + v.r) { w.x = W.left + v.r; if (w.vx < 0) w.vx = 0; }
      if (w.x > W.right - v.r) { w.x = W.right - v.r; if (w.vx > 0) w.vx = 0; }
    }
    if (w.y > W.waterY + 30) { w.y = W.waterY + 30; w.vy = 0; w.vx *= 0.9; }
  }
  if (this.result === null) {
    if (ws[0].x > W.right + 14 && ws[0].y < W.deckY) this.result = 'held';
    else if (ws[0].y > W.deckY + 45 || ws[1].y > W.deckY + 45) this.result = 'failed';
    else if (this.t > 13) this.result = 'failed';
  } else {
    this.endTimer += DT;
    if (this.endTimer > (this.result === 'held' ? 0.5 : 1.6)) this.done = true;
  }
};

Sim.prototype.frame = function () { for (var i = 0; i < SUB && !this.done; i++) this.step(); };

var LEVELS = [
  { vehicle: 'car',   designs: ['warren', 'strutOne', 'cableStay', 'underTruss'] },
  { vehicle: 'van',   designs: ['strutBraced', 'archPosts', 'trussSparse', 'warren'] },
  { vehicle: 'truck', designs: ['underTruss', 'cableStay', 'cableHalf', 'warren'] }
];

if (typeof module !== 'undefined') module.exports = { Sim: Sim, DESIGNS: DESIGNS, VEHICLES: VEHICLES, LEVELS: LEVELS, W: W };
