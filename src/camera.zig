const std = @import("std");

const color = @import("color.zig");
const Color = color.Color;
const Hittable = @import("hittable.zig").Hittable;
const Interval = @import("interval.zig").Interval;
const Ray = @import("ray.zig").Ray;
const util = @import("util.zig");
const vec3 = @import("vec3.zig");

pub const Camera = struct {
    // Camera configuration
    aspect_ratio: f64 = 1.0,
    image_width: usize = 100,
    samples_per_pixel: usize = 10,
    max_depth: usize = 10,
    background: Color,

    vfov: f64 = 90,
    lookfrom: vec3.Point3 = .{ 0, 0, 0 },
    lookat: vec3.Point3 = .{ 0, 0, -1 },
    vup: vec3.Vec3 = .{ 0, 1, 0 },

    defocus_angle: f64 = 0,
    focus_dist: f64 = 10,

    // Internal rendering state
    const RenderState = struct {
        image_height: usize,
        pixel_samples_scale: f64,
        center: vec3.Point3,
        sqrt_spp: usize,
        recip_sqrt_spp: f64,
        pixel00_loc: vec3.Point3,
        pixel_delta_u: vec3.Vec3,
        pixel_delta_v: vec3.Vec3,
        u: vec3.Vec3,
        v: vec3.Vec3,
        w: vec3.Vec3,
        defocus_disk_u: vec3.Vec3,
        defocus_disk_v: vec3.Vec3,
    };

    pub fn render(self: *const Camera, world: *const Hittable, out: *std.Io.Writer) !void {
        const state = self.initialize();

        try out.print("P6\n{d} {d}\n255\n", .{
            self.image_width,
            state.image_height,
        });

        for (0..state.image_height) |j| {
            std.debug.print("\rScanlines remaining: {d}   ", .{
                state.image_height - j,
            });

            for (0..self.image_width) |i| {
                var pixel_color: color.Color = @splat(0);

                for (0..state.sqrt_spp) |s_j| {
                    for (0..state.sqrt_spp) |s_i| {
                        const r = getRay(self, &state, i, j, s_i, s_j);
                        pixel_color += self.rayColor(&r, self.max_depth, world);
                    }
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
        const center: vec3.Point3 = self.lookfrom;

        const sqrt_spp: usize = @trunc(@sqrt(samples));
        const pixel_samples_scale = 1.0 / util.toFloat(sqrt_spp * sqrt_spp);
        const recip_sqrt_spp = 1.0 / util.toFloat(sqrt_spp);

        // Viewport dimensions
        const look_delta = self.lookfrom - self.lookat;
        const theta = util.degreeToRad(self.vfov);
        const h = @tan(theta / 2);
        const viewport_height = 2 * h * self.focus_dist;
        const viewport_width = viewport_height * (width / height);

        const w = vec3.unitVector(look_delta);
        const u = vec3.unitVector(vec3.cross(self.vup, w));
        const v = vec3.cross(w, u);

        // Viewport edge vectors
        const viewport_u = vec3.scaled(u, viewport_width);
        const viewport_v = vec3.scaled(-v, viewport_height);

        // Pixel delta vectors
        const pixel_delta_u = vec3.div(viewport_u, width);
        const pixel_delta_v = vec3.div(viewport_v, height);

        // Upper-left viewport location
        const viewport_upper_left = center -
            vec3.scaled(w, self.focus_dist) -
            vec3.div(viewport_u, 2) -
            vec3.div(viewport_v, 2);

        const defocus_radius = self.focus_dist * @tan(util.degreeToRad(self.defocus_angle / 2));
        const defocus_disk_u = vec3.scaled(u, defocus_radius);
        const defocus_disk_v = vec3.scaled(v, defocus_radius);

        const pixel00_loc = viewport_upper_left +
            vec3.scaled(pixel_delta_u + pixel_delta_v, 0.5);

        return .{
            .image_height = image_height,
            .pixel_samples_scale = pixel_samples_scale,
            .center = center,
            .sqrt_spp = sqrt_spp,
            .recip_sqrt_spp = recip_sqrt_spp,
            .pixel00_loc = pixel00_loc,
            .pixel_delta_u = pixel_delta_u,
            .pixel_delta_v = pixel_delta_v,
            .u = u,
            .v = v,
            .w = w,
            .defocus_disk_u = defocus_disk_u,
            .defocus_disk_v = defocus_disk_v,
        };
    }

    fn getRay(
        self: *const Camera,
        state: *const RenderState,
        i: usize,
        j: usize,
        s_i: usize,
        s_j: usize,
    ) Ray {
        const off_x, const off_y, _ = sampleSquareStratified(state, s_i, s_j);

        const x: f64 = @floatFromInt(i);
        const y: f64 = @floatFromInt(j);

        const pixel_sample = state.pixel00_loc +
            vec3.scaled(state.pixel_delta_u, x + off_x) +
            vec3.scaled(state.pixel_delta_v, y + off_y);

        const ray_origin = if (self.defocus_angle <= 0) state.center else defocusDiskSample(state);
        const ray_dir = pixel_sample - ray_origin;
        const ray_time = util.randomDouble();

        return Ray.initTime(ray_origin, ray_dir, ray_time);
    }

    fn sampleSquareStratified(state: *const RenderState, s_i: usize, s_j: usize) vec3.Vec3 {
        const px = ((util.toFloat(s_i) + util.randomDouble()) * state.recip_sqrt_spp) - 0.5;
        const py = ((util.toFloat(s_j) + util.randomDouble()) * state.recip_sqrt_spp) - 0.5;
        return .{ px, py, 0 };
    }

    fn sampleSquare() vec3.Vec3 {
        return .{ util.randomDouble() - 0.5, util.randomDouble() - 0.5, 0 };
    }

    fn defocusDiskSample(state: *const RenderState) vec3.Point3 {
        const p = vec3.randomInUnitDisk();
        return state.center +
            vec3.scaled(state.defocus_disk_u, p[0]) +
            vec3.scaled(state.defocus_disk_v, p[1]);
    }

    fn rayColor(self: *const Camera, r: *const Ray, depth: usize, world: *const Hittable) Color {
        // If we've exceeded the ray bounce limit, no more light is gathered.
        if (depth == 0) return @splat(0);

        // If the ray hits nothing, return the background color.
        const rec = world.hit(r, Interval.init(0.001, util.inf)) orelse return self.background;

        const color_from_emission = rec.mat.emitted(rec.u, rec.v, rec.p);

        const surface = rec.mat.scatter(r, &rec) orelse return color_from_emission;

        const scattering_pdf = rec.mat.scatteringPDF(r, &rec, &surface.scattered);
        const pdf_value = scattering_pdf;

        const color_from_scatter: Color = vec3.div((vec3.scaled(surface.attenuation, scattering_pdf) * self.rayColor(&surface.scattered, depth - 1, world)), pdf_value);

        return color_from_emission + color_from_scatter;
    }
};
