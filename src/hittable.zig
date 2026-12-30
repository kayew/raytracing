const std = @import("std");

const Interval = @import("interval").Interval;
const Material = @import("material").Material;
const Ray = @import("ray").Ray;
const vec3 = @import("vec3");

pub const HitRecord = struct {
    p: vec3.Point3,
    normal: vec3.Vec3,
    mat: *const Material,
    t: f64,
    front_face: bool,

    pub fn setFaceNormal(self: *HitRecord, r: *const Ray, outward_norm: vec3.Vec3) void {
        self.front_face = vec3.dot(r.direction, outward_norm) < 0;
        self.normal = if (self.front_face) outward_norm else -outward_norm;
    }
};

pub const Hittable = union(enum) {
    sphere: Sphere,
    list: *const HittableList,

    pub fn hit(self: Hittable, r: *const Ray, ray_t: Interval) ?HitRecord {
        return switch (self) {
            inline else => |obj| obj.hit(r, ray_t),
        };
    }
};

pub const HittableList = struct {
    allocator: std.mem.Allocator,
    objects: std.ArrayList(Hittable) = .empty,

    pub fn init(allocator: std.mem.Allocator) HittableList {
        return .{ .allocator = allocator };
    }

    pub fn deinit(self: *HittableList) void {
        self.objects.deinit(self.allocator);
    }

    pub fn add(self: *HittableList, object: Hittable) !void {
        try self.objects.append(self.allocator, object);
    }

    pub fn clear(self: *HittableList) void {
        self.objects.clearRetainingCapacity();
    }

    pub fn hit(self: *const HittableList, r: *const Ray, ray_t: Interval) ?HitRecord {
        var closest = ray_t;
        var result: ?HitRecord = null;

        for (self.objects.items) |object| {
            if (object.hit(r, closest)) |record| {
                closest.max = record.t;
                result = record;
            }
        }

        return result;
    }
};

pub const Sphere = struct {
    center: Ray,
    radius: f64,
    mat: *const Material,

    pub fn init(
        static_center: vec3.Point3,
        radius: f64,
        mat: *const Material,
    ) Sphere {
        return initMoving(static_center, static_center, radius, mat);
    }

    pub fn initMoving(
        center1: vec3.Point3,
        center2: vec3.Point3,
        radius: f64,
        mat: *const Material,
    ) Sphere {
        return .{
            .center = Ray.init(center1, center2 - center1),
            .radius = @max(0.0, radius),
            .mat = mat,
        };
    }

    pub fn hit(
        self: Sphere,
        r: *const Ray,
        ray_t: Interval,
    ) ?HitRecord {
        const current_center = self.center.at(r.time);
        const oc = current_center - r.origin;
        const a = r.direction_lensq;
        const h = vec3.dot(r.direction, oc);
        const c = vec3.lengthSquared(oc) - self.radius * self.radius;

        const discriminant = h * h - a * c;

        if (discriminant < 0) return null;

        const sqrtd = @sqrt(discriminant);

        var root = (h - sqrtd) / a;

        if (!ray_t.surrounds(root)) {
            root = (h + sqrtd) / a;

            if (!ray_t.surrounds(root))
                return null;
        }

        var rec: HitRecord = .{
            .p = r.at(root),
            .t = root,
            .mat = self.mat,
            .normal = undefined,
            .front_face = undefined,
        };

        const outward_normal = vec3.div(rec.p - current_center, self.radius);
        rec.setFaceNormal(r, outward_normal);

        return rec;
    }
};
