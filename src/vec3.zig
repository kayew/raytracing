const std = @import("std");

pub const Vec3 = @Vector(3, f64);
pub const Point3 = Vec3;

pub const zero: Vec3 = @splat(0);

pub fn div(v: Vec3, divisor: f64) Vec3 {
    return v / @as(Vec3, @splat(divisor));
}

pub fn dot(a: Vec3, b: Vec3) f64 {
    return @reduce(.Add, a * b);
}

pub fn cross(a: Vec3, b: Vec3) Vec3 {
    return .{
        a[1] * b[2] - a[2] * b[1],
        a[2] * b[0] - a[0] * b[2],
        a[0] * b[1] - a[1] * b[0],
    };
}

pub fn lengthSquared(v: Vec3) f64 {
    return dot(v, v);
}

pub fn length(v: Vec3) f64 {
    return @sqrt(lengthSquared(v));
}

pub fn scaled(v: Vec3, factor: f64) Vec3 {
    return v * @as(Vec3, @splat(factor));
}

pub fn unitVector(v: Vec3) Vec3 {
    return v / @as(Vec3, @splat(length(v)));
}

pub fn write(out: *std.Io.Writer, v: Vec3) !void {
    try out.print("{d} {d} {d}", .{ v[0], v[1], v[2] });
}
