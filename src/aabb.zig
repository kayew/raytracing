const std = @import("std");

const Interval = @import("interval.zig").Interval;
const Ray = @import("ray.zig").Ray;
const vec3 = @import("vec3.zig");

pub const AABB = struct {
    x: Interval = .empty,
    y: Interval = .empty,
    z: Interval = .empty,

    pub const empty: AABB = .{};
    pub const universe: AABB = .init(
        Interval.universe,
        Interval.universe,
        Interval.universe,
    );

    pub fn init(x: Interval, y: Interval, z: Interval) AABB {
        var bbox: AABB = .{
            .x = x,
            .y = y,
            .z = z,
        };

        bbox.padToMinimums();
        return bbox;
    }

    fn padToMinimums(self: *AABB) void {
        const delta = 0.0001;

        if (self.x.size() < delta) self.x = self.x.expand(delta);
        if (self.y.size() < delta) self.y = self.y.expand(delta);
        if (self.z.size() < delta) self.z = self.z.expand(delta);
    }

    pub fn initPoints(a: vec3.Point3, b: vec3.Point3) AABB {
        const min = @min(a, b);
        const max = @max(a, b);

        return init(
            .init(min[0], max[0]),
            .init(min[1], max[1]),
            .init(min[2], max[2]),
        );
    }

    pub fn translated(self: AABB, offset: vec3.Vec3) AABB {
        return .{
            .x = self.x.translated(offset[0]),
            .y = self.y.translated(offset[1]),
            .z = self.z.translated(offset[2]),
        };
    }

    pub fn merge(box0: AABB, box1: AABB) AABB {
        return init(
            Interval.enclose(box0.x, box1.x),
            Interval.enclose(box0.y, box1.y),
            Interval.enclose(box0.z, box1.z),
        );
    }

    pub fn axisInterval(self: *const AABB, n: usize) Interval {
        return switch (n) {
            0 => self.x,
            1 => self.y,
            2 => self.z,
            else => unreachable,
        };
    }

    pub fn longestAxis(self: AABB) usize {
        const x = self.x.size();
        const y = self.y.size();
        const z = self.z.size();

        if (x > y)
            return if (x > z) 0 else 2;

        return if (y > z) 1 else 2;
    }

    pub fn hit(self: *const AABB, r: *const Ray, ray_t: Interval) bool {
        var range = ray_t;

        const ray_orig = r.origin;
        const ray_dir = r.direction;

        inline for (0..3) |axis| {
            const ax = self.axisInterval(axis);
            const adinv = 1.0 / ray_dir[axis];

            const t0 = (ax.min - ray_orig[axis]) * adinv;
            const t1 = (ax.max - ray_orig[axis]) * adinv;

            range.min = @max(range.min, @min(t0, t1));
            range.max = @min(range.max, @max(t0, t1));

            if (range.max <= range.min)
                return false;
        }

        return true;
    }
};
