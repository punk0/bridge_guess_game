// Runs the JS prototype on every design and vehicle and writes the results,
// so the GDScript port can be checked against it run for run.
// Usage: node tools/sim_reference.js > sim/reference.json
var P = require('../docs/prototype_physics.js');
var out = [];
Object.keys(P.DESIGNS).forEach(function (d) {
  Object.keys(P.VEHICLES).forEach(function (v) {
    var s = new P.Sim(d, v), steps = 0;
    while (!s.done) { s.step(); steps++; }
    var sx = 0, sy = 0;
    for (var i = 0; i < s.nodes.length; i++) { sx += s.nodes[i].x; sy += s.nodes[i].y; }
    out.push({ design: d, vehicle: v, result: s.result, peak: s.peak, breaks: s.breaks,
      first_break: s.firstBreakT, steps: steps, nodes: s.nodes.length, sum_x: sx, sum_y: sy,
      wheel_x: s.wheels[0].x });
  });
});
console.log(JSON.stringify(out, null, 1));
