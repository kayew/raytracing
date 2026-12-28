const std = @import("std");
const Vec3 = @import("vec3.zig");

pub const Color = Vec3.Vec3;

pub fn writeColor(stdout: *std.Io.Writer, color: Color) !void {
    const r, const g, const b = color;

    const ir: u8 = @intFromFloat(255.999 * r);
    const ig: u8 = @intFromFloat(255.999 * g);
    const ib: u8 = @intFromFloat(255.999 * b);

    try stdout.print("{d} {d} {d}\n", .{ ir, ig, ib });
}
