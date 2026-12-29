const std = @import("std");
const vec3 = @import("vec3");
const color = @import("color");
const util = @import("util");

const Color = @import("color").color;
const Ray = @import("ray").Ray;
const Hittable = @import("hittable").Hittable;
const Interval = @import("interval").Interval;

pub const Camera = struct {
    // Camera configuration
    aspect_ratio: f64 = 1.0,
    image_width: usize = 100,
    samples_per_pixel: usize = 10,
    max_depth: usize = 10,

    // Internal rendering state
    const RenderState = struct {
        image_height: usize,
        pixel_samples_scale: f64,
        center: vec3.Point3,
        pixel00_loc: vec3.Point3,
        pixel_delta_u: vec3.Vec3,
        pixel_delta_v: vec3.Vec3,
    };

    pub fn render(self: *const Camera, world: *const Hittable, out: *std.Io.Writer) !void {
        const state = self.initialize();

        try out.print("P3\n{d} {d}\n255\n", .{
            self.image_width,
            state.image_height,
        });

        for (0..state.image_height) |j| {
            std.debug.print("\rScanlines remaining: {d}   ", .{
                state.image_height - j,
            });

            for (0..self.image_width) |i| {
                var pixel_color: color.Color = @splat(0);

                for (0..self.samples_per_pixel) |_| {
                    const r = getRay(&state, i, j);
                    pixel_color += rayColor(&r, self.max_depth, world);
                }

                try color.writeColor(
                    out,
                    vec3.scaled(pixel_color, state.pixel_samples_scale),
                );
            }
        }

        try out.flush();
        std.debug.print("\rDone.                     \n", .{});
    }

    fn initialize(self: *const Camera) RenderState {
        const width: f64 = @floatFromInt(self.image_width);
        const samples: f64 = @floatFromInt(self.samples_per_pixel);

        const image_height = @max(1, @as(usize, @trunc(
            width / self.aspect_ratio,
        )));

        const height: f64 = @floatFromInt(image_height);
        const center: vec3.Point3 = @splat(0);

        // Viewport dimensions
        const focal_length: f64 = 1.0;
        const viewport_height: f64 = 2.0;
        const viewport_width = viewport_height * (width / height);

        // Viewport edge vectors
        const viewport_u: vec3.Vec3 = .{ viewport_width, 0, 0 };
        const viewport_v: vec3.Vec3 = .{ 0, -viewport_height, 0 };

        // Pixel delta vectors
        const pixel_delta_u = vec3.div(viewport_u, width);
        const pixel_delta_v = vec3.div(viewport_v, height);

        // Upper-left viewport location
        const viewport_upper_left = center -
            @as(vec3.Vec3, .{ 0, 0, focal_length }) -
            vec3.div(viewport_u, 2) -
            vec3.div(viewport_v, 2);

        const pixel00_loc = viewport_upper_left +
            vec3.scaled(pixel_delta_u + pixel_delta_v, 0.5);

        return .{
            .image_height = image_height,
            .pixel_samples_scale = 1.0 / samples,
            .center = center,
            .pixel00_loc = pixel00_loc,
            .pixel_delta_u = pixel_delta_u,
            .pixel_delta_v = pixel_delta_v,
        };
    }

    fn getRay(state: *const RenderState, i: usize, j: usize) Ray {
        const off_x, const off_y, _ = sampleSquare();

        const x: f64 = @floatFromInt(i);
        const y: f64 = @floatFromInt(j);

        const pixel_sample = state.pixel00_loc +
            vec3.scaled(state.pixel_delta_u, x + off_x) +
            vec3.scaled(state.pixel_delta_v, y + off_y);

        const ray_origin = state.center;
        const ray_dir = pixel_sample - ray_origin;

        return Ray.init(ray_origin, ray_dir);
    }

    fn sampleSquare() vec3.Vec3 {
        return .{ util.randomDouble() - 0.5, util.randomDouble() - 0.5, 0 };
    }

    fn rayColor(r: *const Ray, depth: usize, world: *const Hittable) color.Color {
        if (depth <= 0)
            return .{ 0, 0, 0 };

        if (world.hit(r, Interval.init(0.001, util.inf))) |rec| {
            const direction = rec.normal + vec3.randomUnitVector();
            return vec3.scaled(
                rayColor(&Ray.init(rec.p, direction), depth - 1, world),
                0.5,
            );
        }

        const unit_direction = vec3.unitVector(r.direction);
        const a = 0.5 * (unit_direction[1] + 1.0);

        return vec3.scaled(.{ 1.0, 1.0, 1.0 }, 1.0 - a) +
            vec3.scaled(.{ 0.5, 0.7, 1.0 }, a);
    }
};
