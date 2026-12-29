const std = @import("std");
const util = @import("util");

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

pub fn nearZero(e: Vec3) bool {
    const s = 1e-8;
    return @abs(e[0]) < s and @abs(e[1]) < s and @abs(e[2]) < s;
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

pub fn randomInUnitDisk() Vec3 {
    while (true) {
        const p = .{ util.randomDoubleRange(-1, 1), util.randomDoubleRange(-1, 1), 0 };
        if (lengthSquared(p) < 1)
            return p;
    }
}

pub fn random() Vec3 {
    return .{ util.randomDouble(), util.randomDouble(), util.randomDouble() };
}

pub fn randomRange(min: f64, max: f64) Vec3 {
    return .{
        util.randomDoubleRange(min, max),
        util.randomDoubleRange(min, max),
        util.randomDoubleRange(min, max),
    };
}

pub fn randomUnitVector() Vec3 {
    while (true) {
        const p = randomRange(-1, 1);
        const lensq = lengthSquared(p);
        if (1e-160 < lensq and lensq <= 1) {
            return div(p, lensq);
        }
    }
}

pub fn randomOnHemisphere(normal: Vec3) Vec3 {
    const on_unit_sphere = randomUnitVector();
    if (dot(on_unit_sphere, normal) > 0.0) {
        return on_unit_sphere;
    } else {
        return -on_unit_sphere;
    }
}

pub fn reflect(v: Vec3, n: Vec3) Vec3 {
    return v - scaled(n, 2 * dot(v, n));
}

pub fn refract(uv: Vec3, n: Vec3, etai_over_etat: f64) Vec3 {
    const cos_theta = @min(dot(-uv, n), 1.0);

    const r_out_perp = scaled(
        uv + scaled(n, cos_theta),
        etai_over_etat,
    );

    const r_out_parallel = scaled(
        n,
        -@sqrt(@abs(1.0 - lengthSquared(r_out_perp))),
    );

    return r_out_perp + r_out_parallel;
}

pub fn write(out: *std.Io.Writer, v: Vec3) !void {
    try out.print("{d} {d} {d}", .{ v[0], v[1], v[2] });
}
