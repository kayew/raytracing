const std = @import("std");

const Color = @import("color").Color;
const vec3 = @import("vec3");

pub const Texture = union(enum) {
    solid_color: SolidColor,
    checker_texture: *const CheckerTexture,

    pub fn value(self: Texture, u: f64, v: f64, p: vec3.Point3) Color {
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
