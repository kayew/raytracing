const std = @import("std");
const vec3 = @import("vec3");
const HitRecord = @import("hittable").HitRecord;
const Ray = @import("ray").Ray;
const Color = @import("color").Color;

pub const ScatterRecord = struct {
    attenuation: Color,
    scattered: Ray,
};

pub const Material = union(enum) {
    lambertian: Lambertian,
    metal: Metal,

    pub fn scatter(
        self: Material,
        ray: *const Ray,
        rec: *const HitRecord,
    ) ?ScatterRecord {
        return switch (self) {
            inline else => |mat| mat.scatter(ray, rec),
        };
    }
};

pub const Lambertian = struct {
    albedo: Color,

    pub fn scatter(
        self: Lambertian,
        _: *const Ray,
        rec: *const HitRecord,
    ) ?ScatterRecord {
        var scatter_direction = rec.normal + vec3.randomUnitVector();

        if (vec3.nearZero(scatter_direction))
            scatter_direction = rec.normal;

        return .{
            .attenuation = self.albedo,
            .scattered = Ray.init(rec.p, scatter_direction),
        };
    }
};

pub const Metal = struct {
    albedo: Color,

    pub fn scatter(
        self: Metal,
        r_in: *const Ray,
        rec: *const HitRecord,
    ) ?ScatterRecord {
        const reflected = vec3.reflect(r_in.direction, rec.normal);

        return .{
            .attenuation = self.albedo,
            .scattered = Ray.init(rec.p, reflected),
        };
    }
};
