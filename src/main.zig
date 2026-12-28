const std = @import("std");
const vec3 = @import("vec3");
const color = @import("color");
const Ray = @import("ray").Ray;

fn hitSphere(center: *const vec3.Point3, radius: f64, r: *const Ray) f64 {
    const oc: vec3.Vec3 = center.* - r.origin;
    const a = vec3.dot(r.direction, r.direction);
    const b = -2.0 * vec3.dot(r.direction, oc);
    const c = vec3.dot(oc, oc) - (radius * radius);
    const discrim = b * b - 4 * a * c;

    if (discrim < 0) {
        return -1.0;
    } else {
        return (-b - @sqrt(discrim)) / (2.0 * a);
    }
}

fn rayColor(r: *const Ray) color.Color {
    const t = hitSphere(&.{ 0, 0, -1 }, 0.5, r);
    if (t > 0.0) {
        const n: vec3.Vec3 = vec3.unitVector(r.at(t) - @as(vec3.Vec3, .{ 0, 0, -1 }));
        const x, const y, const z = n;
        return vec3.scaled(.{ x + 1, y + 1, z + 1 }, 0.5);
    }

    const unit_direction = vec3.unitVector(r.direction);
    const a = 0.5 * (unit_direction[1] + 1.0);

    return vec3.scaled(.{ 1.0, 1.0, 1.0 }, 1.0 - a) +
        vec3.scaled(.{ 0.5, 0.7, 1.0 }, a);
}

pub fn main(init: std.process.Init) !void {
    // Image
    const aspect_ratio: f64 = 16.0 / 9.0;

    const image_width: usize = 400;
    const width: f64 = @floatFromInt(image_width);

    const calculated_height: usize = @trunc(width / aspect_ratio);
    const image_height = @max(1, calculated_height);
    const height: f64 = @floatFromInt(image_height);

    // Camera
    const focal_length: f64 = 1.0;
    const viewport_height: f64 = 2.0;
    const viewport_width: f64 = viewport_height * (width / height);
    const camera_center: vec3.Point3 = .{ 0, 0, 0 };

    const viewport_u: vec3.Vec3 = .{ viewport_width, 0, 0 };
    const viewport_v: vec3.Vec3 = .{ 0, -viewport_height, 0 };

    // Pixel delta vectors
    const pixel_delta_u = vec3.div(viewport_u, width);
    const pixel_delta_v = vec3.div(viewport_v, height);

    // Upper-left viewport and first pixel locations
    const viewport_upper_left = camera_center -
        @as(vec3.Vec3, .{ 0, 0, focal_length }) -
        vec3.div(viewport_u, 2) -
        vec3.div(viewport_v, 2);

    const pixel00_loc = viewport_upper_left +
        vec3.scaled(pixel_delta_u + pixel_delta_v, 0.5);

    // Output
    var buffer: [1024]u8 = undefined;
    var writer = std.Io.File.stdout().writer(init.io, &buffer);
    const stdout = &writer.interface;

    try stdout.print("P3\n{d} {d}\n255\n", .{ image_width, image_height });

    // Render
    for (0..image_height) |j| {
        std.debug.print("Scanlines remaining: {d}\n", .{image_height - j});

        const y: f64 = @floatFromInt(j);

        for (0..image_width) |i| {
            const x: f64 = @floatFromInt(i);

            const pixel_center = pixel00_loc +
                vec3.scaled(pixel_delta_u, x) +
                vec3.scaled(pixel_delta_v, y);

            const ray_direction = pixel_center - camera_center;
            const r = Ray.init(camera_center, ray_direction);

            try color.writeColor(stdout, rayColor(&r));
        }
    }

    try stdout.flush();
    std.debug.print("\rDone.                     \n", .{});
}
