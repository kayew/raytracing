const std = @import("std");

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
            const r = @as(f64, @floatFromInt(i)) / (image_width - 1);
            const g = @as(f64, @floatFromInt(j)) / (image_height - 1);
            const b: f64 = 0.0;

            const ir: u8 = @intFromFloat(255.999 * r);
            const ig: u8 = @intFromFloat(255.999 * g);
            const ib: u8 = @intFromFloat(255.999 * b);

            try stdout.print("{d} {d} {d}\n", .{ ir, ig, ib });
        }
    }

    std.debug.print("Done.                 \n", .{});
    try stdout.flush();
}
