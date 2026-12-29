const std = @import("std");
const vec3 = @import("vec3");
const color = @import("color");

const Ray = @import("ray").Ray;

const hittable = @import("hittable");
const Hittable = hittable.Hittable;
const HittableList = hittable.HittableList;

const mats = @import("material");
const Material = mats.Material;

const Interval = @import("interval").Interval;

const Camera = @import("camera").Camera;

pub fn main(init: std.process.Init) !void {
    // World
    var world = HittableList.init(init.gpa);
    defer world.deinit();

    const mat_ground: Material = .{
        .lambertian = .{ .albedo = .{ 0.8, 0.8, 0.0 } },
    };
    const mat_center: Material = .{
        .lambertian = .{ .albedo = .{ 0.1, 0.2, 0.5 } },
    };
    const mat_left: Material = .{
        .dielectric = .{ .refraction_index = 1.50 },
    };
    const mat_bubble: Material = .{
        .dielectric = .{ .refraction_index = 1.0 / 1.5 },
    };
    const mat_right: Material = .{
        .metal = mats.Metal.init(.{ 0.8, 0.6, 0.2 }, 0.3),
    };

    try world.add(.{
        .sphere = hittable.Sphere.init(
            .{ 0, -100.5, -1 },
            100,
            &mat_ground,
        ),
    });

    try world.add(.{
        .sphere = hittable.Sphere.init(
            .{ 0, 0, -1.2 },
            0.5,
            &mat_center,
        ),
    });

    try world.add(.{
        .sphere = hittable.Sphere.init(
            .{ -1.0, 0.0, -1.0 },
            0.5,
            &mat_left,
        ),
    });

    try world.add(.{
        .sphere = hittable.Sphere.init(
            .{ -1.0, 0.0, -1.0 },
            0.4,
            &mat_bubble,
        ),
    });

    try world.add(.{
        .sphere = hittable.Sphere.init(
            .{ 1.0, 0.0, -1.0 },
            0.5,
            &mat_right,
        ),
    });
    const scene: Hittable = .{ .list = &world };

    // Camera
    var cam: Camera = .{
        .aspect_ratio = 16.0 / 9.0,
        .image_width = 400,
        .samples_per_pixel = 100,
        .max_depth = 50,

        .vfov = 20,
        .lookfrom = .{ -2, 2, 1 },
        .lookat = .{ 0, 0, -1 },
        .vup = .{ 0, 1, 0 },

        .defocus_angle = 10.0,
        .focus_dist = 3.4,
    };

    // Output
    var buffer: [4096]u8 = undefined;
    var writer = std.Io.File.stdout().writer(init.io, &buffer);

    try cam.render(&scene, &writer.interface);
}
