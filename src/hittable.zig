const std = @import("std");

const AABB = @import("aabb.zig").AABB;
const BVH_Node = @import("bvh.zig").BVH_Node;
const Interval = @import("interval.zig").Interval;
const Material = @import("material.zig").Material;
const Ray = @import("ray.zig").Ray;
const vec3 = @import("vec3.zig");

pub const HitRecord = struct {
    p: vec3.Point3,
    normal: vec3.Vec3,
    mat: *const Material,
    t: f64,
    u: f64 = 0.0,
    v: f64 = 0.0,
    front_face: bool,

    pub fn setFaceNormal(self: *HitRecord, r: *const Ray, outward_norm: vec3.Vec3) void {
        self.front_face = vec3.dot(r.direction, outward_norm) < 0;
        self.normal = if (self.front_face) outward_norm else -outward_norm;
    }
};

pub const Hittable = union(enum) {
    sphere: Sphere,
    quad: Quad,
    list: *const HittableList,
    bvh: *const BVH_Node,

    pub fn hit(self: Hittable, r: *const Ray, ray_t: Interval) ?HitRecord {
        return switch (self) {
            inline else => |obj| obj.hit(r, ray_t),
        };
    }

    pub fn boundingBox(self: Hittable) AABB {
        return switch (self) {
            inline else => |obj| obj.boundingBox(),
        };
    }
};

pub const HittableList = struct {
    allocator: std.mem.Allocator,
    objects: std.ArrayList(Hittable) = .empty,
    bbox: AABB = .empty,

    pub fn init(allocator: std.mem.Allocator) HittableList {
        return .{ .allocator = allocator };
    }

    pub fn deinit(self: *HittableList) void {
        self.objects.deinit(self.allocator);
    }

    pub fn add(self: *HittableList, object: Hittable) !void {
        try self.objects.append(self.allocator, object);
        self.bbox = AABB.merge(self.bbox, object.boundingBox());
    }

    pub fn clear(self: *HittableList) void {
        self.objects.clearRetainingCapacity();
        self.bbox = .empty;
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

    pub fn boundingBox(self: *const HittableList) AABB {
        return self.bbox;
    }
};

pub const Sphere = struct {
    center: Ray,
    radius: f64,
    mat: *const Material,
    bbox: AABB,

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
        const clamped_radius = @max(0.0, radius);
        const rvec: vec3.Vec3 = @splat(clamped_radius);

        const box1 = AABB.initPoints(center1 - rvec, center1 + rvec);
        const box2 = AABB.initPoints(center2 - rvec, center2 + rvec);

        return .{
            .center = Ray.init(center1, center2 - center1),
            .radius = clamped_radius,
            .mat = mat,
            .bbox = AABB.merge(box1, box2),
        };
    }

    fn getSphereUV(p: vec3.Point3) struct { u: f64, v: f64 } {
        const theta = std.math.acos(-p[1]);
        const phi = std.math.atan2(-p[2], p[0]) + std.math.pi;

        return .{
            .u = phi / (2.0 * std.math.pi),
            .v = theta / std.math.pi,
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

        const p = r.at(root);
        const outward_normal = vec3.div(p - current_center, self.radius);
        const uv = getSphereUV(outward_normal);

        var rec: HitRecord = .{
            .p = p,
            .t = root,
            .mat = self.mat,
            .u = uv.u,
            .v = uv.v,
            .normal = undefined,
            .front_face = undefined,
        };

        rec.setFaceNormal(r, outward_normal);

        return rec;
    }

    pub fn boundingBox(self: *const Sphere) AABB {
        return self.bbox;
    }
};

pub const Quad = struct {
    q: vec3.Point3,
    u: vec3.Vec3,
    v: vec3.Vec3,
    w: vec3.Vec3,
    normal: vec3.Vec3,
    d: f64,
    mat: *const Material,
    bbox: AABB,

    pub fn init(
        q: vec3.Point3,
        u: vec3.Vec3,
        v: vec3.Vec3,
        mat: *const Material,
    ) Quad {
        const bbox_diagonal1 = AABB.initPoints(q, q + u + v);
        const bbox_diagonal2 = AABB.initPoints(q + u, q + v);

        const n = vec3.cross(u, v);
        const normal = vec3.unitVector(n);

        return .{
            .q = q,
            .u = u,
            .v = v,
            .w = vec3.div(n, vec3.dot(n, n)),
            .normal = normal,
            .d = vec3.dot(normal, q),
            .mat = mat,
            .bbox = AABB.merge(bbox_diagonal1, bbox_diagonal2),
        };
    }

    pub fn boundingBox(self: *const Quad) AABB {
        return self.bbox;
    }

    fn isInterior(a: f64, b: f64) bool {
        const unit_interval: Interval = .init(0, 1);

        return unit_interval.contains(a) and unit_interval.contains(b);
    }

    pub fn hit(self: *const Quad, r: *const Ray, ray_t: Interval) ?HitRecord {
        const denom = vec3.dot(self.normal, r.direction);

        if (@abs(denom) < 1e-8) return null;

        const t = (self.d - vec3.dot(self.normal, r.origin)) / denom;

        if (!ray_t.contains(t)) return null;

        const intersection = r.at(t);
        const planar_hitpt_vector = intersection - self.q;

        const alpha = vec3.dot(self.w, vec3.cross(planar_hitpt_vector, self.v));
        const beta = vec3.dot(self.w, vec3.cross(self.u, planar_hitpt_vector));

        if (!isInterior(alpha, beta)) return null;

        var rec: HitRecord = .{
            .t = t,
            .p = intersection,
            .mat = self.mat,
            .u = alpha,
            .v = beta,
            .normal = undefined,
            .front_face = undefined,
        };
        rec.setFaceNormal(r, self.normal);

        return rec;
    }
};
