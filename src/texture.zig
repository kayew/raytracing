const std = @import("std");

const Color = @import("color.zig").Color;
const Image = @import("image.zig").Image;
const Perlin = @import("perlin.zig").Perlin;
const vec3 = @import("vec3.zig");

pub const Texture = union(enum) {
    solid_color: SolidColor,
    checker_texture: *const CheckerTexture,
    image_texture: *const ImageTexture,
    noise_texture: *const NoiseTexture,

    pub fn value(
        self: Texture,
        u: f64,
        v: f64,
        p: vec3.Point3,
    ) Color {
        return switch (self) {
            inline else => |tex| tex.value(u, v, p),
        };
    }
};

pub const SolidColor = struct {
    albedo: Color,

    pub fn init(albedo: Color) SolidColor {
        return .{ .albedo = albedo };
    }

    pub fn initColor(red: f64, green: f64, blue: f64) SolidColor {
        return init(.{ red, green, blue });
    }

    pub fn value(self: SolidColor, _: f64, _: f64, _: vec3.Point3) Color {
        return self.albedo;
    }
};

pub const CheckerTexture = struct {
    inv_scale: f64,
    even: Texture,
    odd: Texture,

    pub fn init(scale: f64, even: Texture, odd: Texture) CheckerTexture {
        return .{
            .inv_scale = 1.0 / scale,
            .even = even,
            .odd = odd,
        };
    }

    pub fn initColor(scale: f64, even: Color, odd: Color) CheckerTexture {
        return init(
            scale,
            .{ .solid_color = SolidColor.init(even) },
            .{ .solid_color = SolidColor.init(odd) },
        );
    }

    pub fn value(self: CheckerTexture, u: f64, v: f64, p: vec3.Point3) Color {
        const x: isize = @trunc(@floor(self.inv_scale * p[0]));
        const y: isize = @trunc(@floor(self.inv_scale * p[1]));
        const z: isize = @trunc(@floor(self.inv_scale * p[2]));

        const is_even = @mod(x + y + z, 2) == 0;

        return if (is_even) self.even.value(u, v, p) else self.odd.value(u, v, p);
    }
};

pub const ImageTexture = struct {
    image: Image,

    pub fn init(filename: [:0]const u8) !ImageTexture {
        return .{
            .image = try Image.load(filename),
        };
    }

    pub fn deinit(self: *ImageTexture) void {
        self.image.deinit();
    }

    pub fn value(
        self: *const ImageTexture,
        u: f64,
        v: f64,
        _: vec3.Point3,
    ) Color {
        if (self.image.height == 0)
            return .{ 0, 1, 1 };

        const clamped_u = std.math.clamp(u, 0.0, 1.0);
        const clamped_v = 1.0 - std.math.clamp(v, 0.0, 1.0);

        const width: f64 = @floatFromInt(self.image.width);
        const height: f64 = @floatFromInt(self.image.height);

        const i: usize = @trunc(clamped_u * width);
        const j: usize = @trunc(clamped_v * height);

        return self.image.pixelData(i, j);
    }
};

pub const NoiseTexture = struct {
    noise: Perlin,
    scale: f64,

    pub fn init(scale: f64) NoiseTexture {
        return .{
            .noise = .init(),
            .scale = scale,
        };
    }

    pub fn value(
        self: *const NoiseTexture,
        _: f64,
        _: f64,
        p: vec3.Point3,
    ) Color {
        return vec3.scaled(
            @splat(0.5),
            1.0 + @sin(self.scale * p[2] + 10.0 * self.noise.turb(p, 7)),
        );
    }
};
