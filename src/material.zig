const std = @import("std");

const Color = @import("color.zig").Color;
const HitRecord = @import("hittable.zig").HitRecord;
const Ray = @import("ray.zig").Ray;
const texture = @import("texture.zig");
const Texture = texture.Texture;
const SolidColor = texture.SolidColor;
const util = @import("util.zig");
const vec3 = @import("vec3.zig");

pub const ScatterRecord = struct {
    attenuation: Color,
    scattered: Ray,
};

pub const Material = union(enum) {
    lambertian: Lambertian,
    metal: Metal,
    dielectric: Dielectric,
    diffuse_light: DiffuseLight,
    isotropic: Isotropic,

    pub fn scatter(
        self: Material,
        ray: *const Ray,
        rec: *const HitRecord,
    ) ?ScatterRecord {
        return switch (self) {
            .diffuse_light => null,
            inline else => |mat| mat.scatter(ray, rec),
        };
    }

    pub fn emitted(
        self: Material,
        u: f64,
        v: f64,
        p: vec3.Point3,
    ) Color {
        return switch (self) {
            .diffuse_light => |mat| mat.emitted(u, v, p),
            inline else => @as(Color, @splat(0)),
        };
    }

    pub fn scatteringPDF(
        self: Material,
        ray: *const Ray,
        rec: *const HitRecord,
        scattered: *const Ray,
    ) f64 {
        return switch (self) {
            .lambertian => |mat| mat.scatteringPDF(ray, rec, scattered),
            inline else => 0,
        };
    }
};

pub const Lambertian = struct {
    tex: Texture,

    pub fn init(tex: Texture) Lambertian {
        return .{ .tex = tex };
    }

    pub fn initColor(albedo: Color) Lambertian {
        return init(.{
            .solid_color = .init(albedo),
        });
    }

    pub fn scatter(
        self: Lambertian,
        r_in: *const Ray,
        rec: *const HitRecord,
    ) ?ScatterRecord {
        var scatter_direction = rec.normal + vec3.randomUnitVector();

        if (vec3.nearZero(scatter_direction))
            scatter_direction = rec.normal;

        return .{
            .attenuation = self.tex.value(rec.u, rec.v, rec.p),
            .scattered = .initTime(rec.p, scatter_direction, r_in.time),
        };
    }

    pub fn scatteringPDF(
        _: Lambertian,
        _: *const Ray,
        rec: *const HitRecord,
        scattered: *const Ray,
    ) f64 {
        const cos_theta = vec3.dot(rec.normal, vec3.unitVector(scattered.direction));
        return @max(0.0, cos_theta) / std.math.pi;
    }
};

pub const Metal = struct {
    albedo: Color,
    fuzz: f64,

    pub fn init(albedo: Color, fuzz: f64) Metal {
        return .{
            .albedo = albedo,
            .fuzz = @min(fuzz, 1.0),
        };
    }

    pub fn scatter(
        self: Metal,
        r_in: *const Ray,
        rec: *const HitRecord,
    ) ?ScatterRecord {
        var reflected = vec3.reflect(r_in.direction, rec.normal);

        reflected = vec3.unitVector(reflected) +
            vec3.scaled(vec3.randomUnitVector(), self.fuzz);

        if (vec3.dot(reflected, rec.normal) <= 0)
            return null;

        return .{
            .attenuation = self.albedo,
            .scattered = .initTime(rec.p, reflected, r_in.time),
        };
    }
};

pub const Dielectric = struct {
    refraction_index: f64,

    pub fn init(refraction_index: f64) Dielectric {
        return .{ .refraction_index = refraction_index };
    }

    pub fn scatter(
        self: Dielectric,
        r_in: *const Ray,
        rec: *const HitRecord,
    ) ?ScatterRecord {
        const ri = if (rec.front_face) 1.0 / self.refraction_index else self.refraction_index;
        const unit_direction = vec3.unitVector(r_in.direction);

        const cos_theta = @min(1.0, vec3.dot(-unit_direction, rec.normal));
        const sin_theta = @sqrt(1 - cos_theta * cos_theta);

        const cannot_refract = ri * sin_theta > 1.0;
        const direction = if (cannot_refract or reflectance(cos_theta, ri) > util.randomDouble())
            vec3.reflect(unit_direction, rec.normal)
        else
            vec3.refract(unit_direction, rec.normal, ri);

        return .{
            .attenuation = .{ 1.0, 1.0, 1.0 },
            .scattered = .initTime(rec.p, direction, r_in.time),
        };
    }

    fn reflectance(cosine: f64, ri: f64) f64 {
        var r0 = (1 - ri) / (1 + ri);
        r0 *= r0;
        return r0 + (1 - r0) * std.math.pow(f64, (1 - cosine), 5);
    }
};

pub const DiffuseLight = struct {
    tex: Texture,

    pub fn init(tex: Texture) DiffuseLight {
        return .{ .tex = tex };
    }

    pub fn initColor(albedo: Color) DiffuseLight {
        return init(.{
            .solid_color = .init(albedo),
        });
    }

    pub fn emitted(self: DiffuseLight, u: f64, v: f64, p: vec3.Point3) Color {
        return self.tex.value(u, v, p);
    }
};

pub const Isotropic = struct {
    tex: Texture,

    pub fn init(tex: Texture) Isotropic {
        return .{ .tex = tex };
    }

    pub fn initColor(albedo: Color) Isotropic {
        return init(.{
            .solid_color = .init(albedo),
        });
    }

    pub fn scatter(self: Isotropic, r_in: *const Ray, rec: *const HitRecord) ?ScatterRecord {
        return .{
            .attenuation = self.tex.value(rec.u, rec.v, rec.p),
            .scattered = Ray.initTime(
                rec.p,
                vec3.randomUnitVector(),
                r_in.time,
            ),
        };
    }
};
