const std = @import("std");
const vec3 = @import("vec3");
const color = @import("color");

const Ray = @import("ray").Ray;

const hittable = @import("hittable");
const Hittable = hittable.Hittable;
const HittableList = hittable.HittableList;

const Interval = @import("interval").Interval;

const Camera = @import("camera").Camera;

pub fn main(init: std.process.Init) !void {
    // World
    var world = HittableList.init(init.gpa);
    defer world.deinit();

    try world.add(.{
        .sphere = .{
            .center = .{ 0, 0, -1 },
            .radius = 0.5,
        },
    });

    try world.add(.{
        .sphere = .{
            .center = .{ 0, -100.5, -1 },
            .radius = 100,
        },
    });

    const scene: Hittable = .{ .list = &world };

    // Camera
    var cam: Camera = .{
        .aspect_ratio = 16.0 / 9.0,
        .image_width = 400,
        .samples_per_pixel = 100,
        .max_depth = 50,
    };

    // Output
    var buffer: [4096]u8 = undefined;
    var writer = std.Io.File.stdout().writer(init.io, &buffer);

    try cam.render(&scene, &writer.interface);
}
