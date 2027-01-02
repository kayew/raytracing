const std = @import("std");

const util = @import("util");

pub fn main(init: std.process.Init) void {
    var seed: u64 = undefined;
    init.io.random(std.mem.asBytes(&seed));
    util.seedRandom(seed);

    const a: comptime_int = 0;
    const b: comptime_int = 2;
    const N: comptime_int = 1_000_000;
    var sum: f64 = 0;

    for (0..N) |_| {
        const x = util.randomDoubleRange(a, b);
        sum += x * x;
    }

    std.debug.print("I = {d:.12}\n", .{(b - a) * (sum / N)});
}
