const std = @import("std");
const Vec3 = @import("vec3.zig");
const Color = @import("color.zig");

pub fn main(init: std.process.Init) !void {
    const image_width: i32 = 256;
    const image_height: i32 = 256;

    var buffer: [256]u8 = undefined;
    var writer = std.Io.File.stdout().writer(init.io, &buffer);
    const stdout = &writer.interface;

    try stdout.print("P3\n{d} {d}\n255\n", .{ image_width, image_height });

    for (0..image_height) |j| {
        std.debug.print("Scanlines remaining: {d}\n", .{image_height - j});
        for (0..image_width) |i| {
            const pixelColor: Color.Color = .{
                @as(f64, @floatFromInt(i)) / (image_width - 1),
                @as(f64, @floatFromInt(j)) / (image_height - 1),
                0.0,
            };

            try Color.writeColor(stdout, pixelColor);
        }
    }

    std.debug.print("Done.\n", .{});
    try stdout.flush();
}
