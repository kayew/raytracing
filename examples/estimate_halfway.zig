const std = @import("std");
const m = std.math;

const rt = @import("raytracing");
const util = rt.util;

const Sample = struct {
    x: f64,
    p_x: f64,

    fn compare_by_x(_: void, a: Sample, b: Sample) bool {
        return a.x < b.x;
    }
};

pub fn main(init: std.process.Init) void {
    const n: comptime_int = 10_000;
    var samples: [n]Sample = undefined;
    var sum: f64 = 0;

    var seed: u64 = undefined;
    init.io.random(std.mem.asBytes(&seed));
    util.seedRandom(seed);

    for (&samples) |*sample| {
        const x: f64 = util.randomDoubleRange(0, m.tau);
        const sin_x: f64 = @sin(x);
        const p_x: f64 = @exp(-x / m.tau) * (sin_x * sin_x);
        sum += p_x;

        sample.* = .{ .x = x, .p_x = p_x };
    }

    std.sort.pdq(Sample, &samples, {}, Sample.compare_by_x);

    const half_sum: f64 = sum / 2.0;
    var accum: f64 = 0.0;

    const halfway_point: f64 = for (samples) |sample| {
        accum += sample.p_x;
        if (accum >= half_sum) break sample.x;
    } else 0.0;

    std.debug.print(
        "Average:\t  {d:.12}\nArea under curve: {d:.12}\nHalfway:\t  {d:.12}\n",
        .{ sum / n, m.tau * (sum / n), halfway_point },
    );

    // std.debug.print("samples: {any}\n", .{&samples});
}
