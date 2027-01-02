const std = @import("std");

const rt = @import("raytracing");
const util = rt.util;
const vec3 = rt.vec3;

fn f(d: vec3.Vec3) f64 {
    const cos_sq = d[2] * d[2];
    return cos_sq;
}

fn pdf(_: vec3.Vec3) f64 {
    return 1.0 / (4 * std.math.pi);
}

pub fn main(init: std.process.Init) void {
    var seed: u64 = undefined;
    init.io.random(std.mem.asBytes(&seed));
    util.seedRandom(seed);

    const n = 1_000_000;
    var sum: f64 = 0;

    for (0..n) |_| {
        const d = vec3.randomUnitVector();
        const fd = f(d);
        sum += fd / pdf(d);
    }

    std.debug.print("I = {d:.12}\n", .{sum / n});
}
