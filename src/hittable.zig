const std = @import("std");

const AABB = @import("aabb.zig").AABB;
const BVH_Node = @import("bvh.zig").BVH_Node;
const Color = @import("color.zig").Color;
const Interval = @import("interval.zig").Interval;
const Material = @import("material.zig").Material;
const Ray = @import("ray.zig").Ray;
const Texture = @import("texture.zig").Texture;
const util = @import("util.zig");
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
    planar: Planar,
    translate: Translate,
    rotate_y: RotateY,
    constant_medium: *const ConstantMedium,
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

    pub fn box(
        allocator: std.mem.Allocator,
        a: vec3.Point3,
        b: vec3.Point3,
        mat: *const Material,
    ) !HittableList {
        var sides = HittableList.init(allocator);
        errdefer sides.deinit();

        try sides.objects.ensureTotalCapacity(allocator, 6);

        const min = @min(a, b);
        const max = @max(a, b);

        const size = max - min;

        const dx: vec3.Vec3 = .{ size[0], 0, 0 };
        const dy: vec3.Vec3 = .{ 0, size[1], 0 };
        const dz: vec3.Vec3 = .{ 0, 0, size[2] };

        // Front
        try sides.add(.{
            .planar = .init(.quad, .{ min[0], min[1], max[2] }, dx, dy, mat),
        });

        // Right
        try sides.add(.{
            .planar = .init(.quad, .{ max[0], min[1], max[2] }, -dz, dy, mat),
        });

        // Back
        try sides.add(.{
            .planar = .init(.quad, .{ max[0], min[1], min[2] }, -dx, dy, mat),
        });

        // Left
        try sides.add(.{
            .planar = .init(.quad, min, dz, dy, mat),
        });

        // Top
        try sides.add(.{
            .planar = .init(.quad, .{ min[0], max[1], max[2] }, dx, -dz, mat),
        });

        // Bottom
        try sides.add(.{
            .planar = .init(.quad, min, dx, dz, mat),
        });

        return sides;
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

pub const Translate = struct {
    object: *const Hittable,
    offset: vec3.Vec3,
    bbox: AABB,

    pub fn init(object: *const Hittable, offset: vec3.Vec3) Translate {
        return .{
            .object = object,
            .offset = offset,
            .bbox = object.boundingBox().translated(offset),
        };
    }

    pub fn hit(self: *const Translate, r: *const Ray, ray_t: Interval) ?HitRecord {
        // Move the ray backwards by the offset.
        const offset_ray = Ray.initTime(
            r.origin - self.offset,
            r.direction,
            r.time,
        );

        // Determine whether an intersection exists.
        var rec = self.object.hit(&offset_ray, ray_t) orelse return null;

        // Move the intersection point forwards by the offset.
        rec.p += self.offset;

        return rec;
    }

    pub fn boundingBox(self: *const Translate) AABB {
        return self.bbox;
    }
};

pub const RotateY = struct {
    object: *const Hittable,
    sin_theta: f64,
    cos_theta: f64,
    bbox: AABB,

    pub fn init(object: *const Hittable, angle: f64) RotateY {
        const radians = util.degreeToRad(angle);

        var rotation: RotateY = .{
            .object = object,
            .sin_theta = @sin(radians),
            .cos_theta = @cos(radians),
            .bbox = object.boundingBox(),
        };

        rotation.bbox = rotation.computeBoundingBox();

        return rotation;
    }

    fn computeBoundingBox(self: *const RotateY) AABB {
        const bbox = self.object.boundingBox();

        var min: vec3.Point3 = @splat(util.inf);
        var max: vec3.Point3 = @splat(-util.inf);

        // Rotate all eight corners of the original bounding box.
        inline for (0..2) |i| {
            inline for (0..2) |j| {
                inline for (0..2) |k| {
                    const corner: vec3.Point3 = .{
                        if (i == 0) bbox.x.min else bbox.x.max,
                        if (j == 0) bbox.y.min else bbox.y.max,
                        if (k == 0) bbox.z.min else bbox.z.max,
                    };

                    const rotated = self.toWorldSpace(corner);

                    min = @min(min, rotated);
                    max = @max(max, rotated);
                }
            }
        }

        return AABB.initPoints(min, max);
    }

    pub fn boundingBox(self: *const RotateY) AABB {
        return self.bbox;
    }

    pub fn hit(self: *const RotateY, r: *const Ray, ray_t: Interval) ?HitRecord {
        const rotated_ray = Ray.initTime(
            self.toObjectSpace(r.origin),
            self.toObjectSpace(r.direction),
            r.time,
        );

        var rec = self.object.hit(&rotated_ray, ray_t) orelse return null;

        rec.p = self.toWorldSpace(rec.p);
        rec.normal = self.toWorldSpace(rec.normal);

        return rec;
    }

    fn toObjectSpace(self: *const RotateY, v: vec3.Vec3) vec3.Vec3 {
        return .{
            self.cos_theta * v[0] - self.sin_theta * v[2],
            v[1],
            self.sin_theta * v[0] + self.cos_theta * v[2],
        };
    }

    fn toWorldSpace(self: *const RotateY, v: vec3.Vec3) vec3.Vec3 {
        return .{
            self.cos_theta * v[0] + self.sin_theta * v[2],
            v[1],
            -self.sin_theta * v[0] + self.cos_theta * v[2],
        };
    }
};

pub const ConstantMedium = struct {
    boundary: *const Hittable,
    neg_inv_density: f64,
    phase_funct: Material,

    pub fn init(boundary: *const Hittable, density: f64, tex: Texture) ConstantMedium {
        return .{
            .boundary = boundary,
            .neg_inv_density = -1.0 / density,
            .phase_funct = .{ .isotropic = .init(tex) },
        };
    }

    pub fn initColor(boundary: *const Hittable, density: f64, albedo: Color) ConstantMedium {
        return init(boundary, density, .{
            .solid_color = .init(albedo),
        });
    }

    pub fn hit(self: *const ConstantMedium, r: *const Ray, ray_t: Interval) ?HitRecord {
        const rec1 = self.boundary.hit(r, Interval.universe) orelse return null;

        const rec2 = self.boundary.hit(r, Interval.init(rec1.t + 0.0001, util.inf)) orelse return null;

        const t_enter: f64 = @max(rec1.t, ray_t.min, 0.0);
        const t_exit: f64 = @min(rec2.t, ray_t.max);

        if (t_enter >= t_exit) return null;

        const ray_length = @sqrt(r.direction_lensq);
        const dir_inside_boundary = (t_exit - t_enter) * ray_length;
        const hit_dist = self.neg_inv_density * @log(util.randomDouble());

        if (hit_dist > dir_inside_boundary) return null;

        const t = t_enter + hit_dist / ray_length;

        return .{
            .t = t,
            .p = r.at(t),
            .normal = .{ 1, 0, 0 },
            .front_face = true,
            .mat = &self.phase_funct,
        };
    }

    pub fn boundingBox(self: *const ConstantMedium) AABB {
        return self.boundary.boundingBox();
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

pub const Planar = struct {
    pub const Shape = enum {
        quad,
        triangle,
    };

    shape: Shape,
    q: vec3.Point3,
    u: vec3.Vec3,
    v: vec3.Vec3,
    w: vec3.Vec3,
    normal: vec3.Vec3,
    d: f64,
    mat: *const Material,
    bbox: AABB,

    pub fn init(
        shape: Shape,
        q: vec3.Point3,
        u: vec3.Vec3,
        v: vec3.Vec3,
        mat: *const Material,
    ) Planar {
        const n = vec3.cross(u, v);
        const normal = vec3.unitVector(n);

        return .{
            .shape = shape,
            .q = q,
            .u = u,
            .v = v,
            .w = vec3.div(n, vec3.lengthSquared(n)),
            .normal = normal,
            .d = vec3.dot(normal, q),
            .mat = mat,
            .bbox = computeBoundingBox(shape, q, u, v),
        };
    }

    pub fn initPoints(
        shape: Shape,
        a: vec3.Point3,
        b: vec3.Point3,
        c: vec3.Point3,
        mat: *const Material,
    ) Planar {
        return init(shape, a, b - a, c - a, mat);
    }

    fn computeBoundingBox(
        shape: Shape,
        q: vec3.Point3,
        u: vec3.Vec3,
        v: vec3.Vec3,
    ) AABB {
        return switch (shape) {
            .quad => AABB.merge(
                AABB.initPoints(q, q + u + v),
                AABB.initPoints(q + u, q + v),
            ),

            .triangle => AABB.initPoints(
                @min(q, q + u, q + v),
                @max(q, q + u, q + v),
            ),
        };
    }

    pub fn boundingBox(self: *const Planar) AABB {
        return self.bbox;
    }

    pub fn hit(
        self: *const Planar,
        r: *const Ray,
        ray_t: Interval,
    ) ?HitRecord {
        const denom = vec3.dot(self.normal, r.direction);

        if (@abs(denom) < 1e-8) return null;

        const t = (self.d - vec3.dot(self.normal, r.origin)) / denom;

        if (!ray_t.contains(t)) return null;

        const intersection = r.at(t);
        const planar_hitpt_vector = intersection - self.q;

        const alpha = vec3.dot(self.w, vec3.cross(planar_hitpt_vector, self.v));
        const beta = vec3.dot(self.w, vec3.cross(self.u, planar_hitpt_vector));

        if (!self.isInterior(alpha, beta)) return null;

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

    fn isInterior(self: *const Planar, a: f64, b: f64) bool {
        const unit: Interval = .init(0, 1);

        return switch (self.shape) {
            .quad => unit.contains(a) and unit.contains(b),
            .triangle => a >= 0 and b >= 0 and a + b <= 1,
        };
    }
};
