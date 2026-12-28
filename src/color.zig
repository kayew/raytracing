const std = @import("std");
const Vec3 = @import("vec3").Vec3;
const Interval = @import("interval").Interval;

pub const Color = Vec3;

pub fn writeColor(stdout: *std.Io.Writer, color: Color) !void {
    const r, const g, const b = color;

    const intensity: Interval = Interval.init(0.0, 0.999);
    const rbyte: u8 = @trunc(256 * intensity.clamp(r));
    const gbyte: u8 = @trunc(256 * intensity.clamp(g));
    const bbyte: u8 = @trunc(256 * intensity.clamp(b));

    try stdout.print("{d} {d} {d}\n", .{ rbyte, gbyte, bbyte });
}
