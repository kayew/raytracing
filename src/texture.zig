const std = @import("std");

const color = @import("color");

pub const Texture = union(enum) {
    solid_color: SolidColor,
};

pub const SolidColor = struct {
    albedo: color.Color,

    pub fn init(albedo: color.Color) SolidColor {
        return .{ .albedo = albedo };
    }

    pub fn initColor(red: f64, green: f64, blue: f64) SolidColor {
        return init(.{ red, green, blue });
    }

    pub fn value(self: SolidColor) color.Color {
        return self.albedo;
    }
};
