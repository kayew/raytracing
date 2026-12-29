const std = @import("std");
const Vec3 = @import("vec3").Vec3;
const Interval = @import("interval").Interval;

pub const Color = Vec3;

fn linearToGamma(linear_component: f64) f64 {
    return if (linear_component > 0) @sqrt(linear_component) else 0;
}

pub fn writeColor(stdout: *std.Io.Writer, color: Color) !void {
    var r, var g, var b = color;

    r = linearToGamma(r);
    g = linearToGamma(g);
    b = linearToGamma(b);

    const intensity: Interval = Interval.init(0.0, 0.999);
    const rbyte: u8 = @trunc(256 * intensity.clamp(r));
    const gbyte: u8 = @trunc(256 * intensity.clamp(g));
    const bbyte: u8 = @trunc(256 * intensity.clamp(b));

    try stdout.print("{d} {d} {d}\n", .{ rbyte, gbyte, bbyte });
}
