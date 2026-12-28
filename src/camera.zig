const std = @import("std");
const vec3 = @import("vec3");
const color = @import("color");

const Ray = @import("ray").Ray;

const Hittable = @import("hittable").Hittable;

const Interval = @import("interval").Interval;

pub const Camera = struct {
    // Camera configuration
    aspect_ratio: f64 = 1.0,
    image_width: usize = 100,

    // Calculated camera properties
    image_height: usize = undefined,
    center: vec3.Point3 = undefined,
    pixel00_loc: vec3.Point3 = undefined,
    pixel_delta_u: vec3.Vec3 = undefined,
    pixel_delta_v: vec3.Vec3 = undefined,

    pub fn render(self: *Camera, world: *const Hittable, out: *std.Io.Writer) !void {
        self.initialize();

        try out.print("P3\n{d} {d}\n255\n", .{ self.image_width, self.image_height });

        for (0..self.image_height) |j| {
            std.debug.print("\rScanlines remaining: {d}   ", .{self.image_height - j});

            const y: f64 = @floatFromInt(j);

            for (0..self.image_width) |i| {
                const x: f64 = @floatFromInt(i);

                const pixel_center = self.pixel00_loc +
                    vec3.scaled(self.pixel_delta_u, x) +
                    vec3.scaled(self.pixel_delta_v, y);

                const ray_direction = pixel_center - self.center;
                const r = Ray.init(self.center, ray_direction);

                try color.writeColor(out, rayColor(&r, world));
            }
        }

        try out.flush();
        std.debug.print("\rDone.                     \n", .{});
    }

    fn initialize(self: *Camera) void {
        const width: f64 = @floatFromInt(self.image_width);

        self.image_height = @max(1, @as(usize, @trunc(width / self.aspect_ratio)));

        const height: f64 = @floatFromInt(self.image_height);

        self.center = .{ 0, 0, 0 };

        // Viewport dimensions
        const focal_length: f64 = 1.0;
        const viewport_height: f64 = 2.0;
        const viewport_width = viewport_height * (width / height);

        // Viewport edge vectors
        const viewport_u: vec3.Vec3 = .{ viewport_width, 0, 0 };
        const viewport_v: vec3.Vec3 = .{ 0, -viewport_height, 0 };

        // Pixel delta vectors
        self.pixel_delta_u = vec3.div(viewport_u, width);
        self.pixel_delta_v = vec3.div(viewport_v, height);

        // Upper-left viewport location
        const viewport_upper_left = self.center -
            @as(vec3.Vec3, .{ 0, 0, focal_length }) -
            vec3.div(viewport_u, 2) -
            vec3.div(viewport_v, 2);

        self.pixel00_loc = viewport_upper_left + vec3.scaled(self.pixel_delta_u + self.pixel_delta_v, 0.5);
    }

    fn rayColor(r: *const Ray, world: *const Hittable) color.Color {
        if (world.hit(r, Interval.positive)) |rec| {
            return vec3.scaled(rec.normal + @as(vec3.Vec3, @splat(1.0)), 0.5);
        }

        const unit_direction = vec3.unitVector(r.direction);
        const a = 0.5 * (unit_direction[1] + 1.0);

        return vec3.scaled(.{ 1.0, 1.0, 1.0 }, 1.0 - a) + vec3.scaled(.{ 0.5, 0.7, 1.0 }, a);
    }
};
