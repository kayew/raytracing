const std = @import("std");

const rt = @import("raytracing");
const util = rt.util;

pub fn main(init: std.process.Init) void {
    var inside_circle: usize = 0;
    var inside_circle_stratified: usize = 0;
    const sqrt_N: comptime_int = 1_000;

    var seed: u64 = undefined;
    init.io.random(std.mem.asBytes(&seed));
    util.seedRandom(seed);

    for (0..sqrt_N) |i| {
        for (0..sqrt_N) |j| {
            var x: f64 = util.randomDoubleRange(-1, 1);
            var y: f64 = util.randomDoubleRange(-1, 1);
            if (x * x + y * y < 1) inside_circle += 1;

            x = 2 * ((util.toFloat(i) + util.randomDouble()) / sqrt_N) - 1;
            y = 2 * ((util.toFloat(j) + util.randomDouble()) / sqrt_N) - 1;
            if (x * x + y * y < 1) inside_circle_stratified += 1;
        }
    }

    const estimate: f64 = (4.0 * util.toFloat(inside_circle)) / util.toFloat(sqrt_N * sqrt_N);
    const stratified_estimate = (4.0 * util.toFloat(inside_circle_stratified)) / util.toFloat(sqrt_N * sqrt_N);
    std.debug.print("Regular:\t{d:.12}\nStratified:\t{d:.12}\n", .{ estimate, stratified_estimate });
}
