const std = @import("std");

const rt = @import("raytracing");
const util = rt.util;

fn icd(d: f64) f64 {
    return 8.0 * std.math.pow(f64, d, 1.0 / 3.0);
}

fn pdf(x: f64) f64 {
    return (3.0 / 8.0) * x * x;
}

pub fn main(init: std.process.Init) void {
    var seed: u64 = undefined;
    init.io.random(std.mem.asBytes(&seed));
    util.seedRandom(seed);

    // const n = 1_000_000;
    const n = 1;
    var sum: f64 = 0;

    for (0..n) |_| {
        const z = util.randomDouble();
        if (z == 0.0) continue;

        const x = icd(z);
        sum += (x * x) / pdf(x);
    }

    std.debug.print("I = {d:.12}\n", .{sum / n});
}
