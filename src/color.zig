const std = @import("std");

const Interval = @import("interval.zig").Interval;
const Vec3 = @import("vec3.zig").Vec3;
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

    try stdout.writeAll(&.{ rbyte, gbyte, bbyte });
}
