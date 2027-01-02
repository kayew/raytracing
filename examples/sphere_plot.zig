const std = @import("std");
const m = std.math;

const rt = @import("raytracing");
const util = rt.util;

pub fn main(init: std.process.Init) void {
    var seed: u64 = undefined;
    init.io.random(std.mem.asBytes(&seed));
    util.seedRandom(seed);

    for (0..200) |_| {
        const r1 = util.randomDouble();
        const r2 = util.randomDouble();

        const x = @cos(m.tau * r1) * 2 * @sqrt(r2 * (1.0 - r2));
        const y = @sin(m.tau * r1) * 2 * @sqrt(r2 * (1.0 - r2));
        const z = 1.0 - 2.0 * r2;
        std.debug.print("{d},{d},{d}\n", .{ x, y, z });
    }
}
