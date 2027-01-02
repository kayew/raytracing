const std = @import("std");
const m = std.math;

const rt = @import("raytracing");
const util = rt.util;

fn f(r2: f64) f64 {
    const z = 1.0 - r2;
    const cos_theta = z;
    return cos_theta * cos_theta * cos_theta;
}

fn pdf() f64 {
    return 1.0 / m.tau;
}

pub fn main(init: std.process.Init) void {
    var seed: u64 = undefined;
    init.io.random(std.mem.asBytes(&seed));
    util.seedRandom(seed);

    const n = 1_000_000;
    var sum: f64 = 0.0;

    for (0..n) |_| {
        const r2 = util.randomDouble();
        sum += f(r2) / pdf();
    }

    std.debug.print("PI/2= \t  {d:.12}\nEstimate= {d:.12}\n", .{ m.pi / 2.0, sum / n });
}
