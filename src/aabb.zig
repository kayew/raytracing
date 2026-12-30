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
        return .{ .x = x, .y = y, .z = z };
    }

    pub fn merge(box0: AABB, box1: AABB) AABB {
        return init(
            Interval.enclose(box0.x, box1.x),
            Interval.enclose(box0.y, box1.y),
            Interval.enclose(box0.z, box1.z),
        );
    }

    pub fn initPoints(a: vec3.Point3, b: vec3.Point3) AABB {
        return .{
            .x = if (a[0] <= b[0]) Interval.init(a[0], b[0]) else Interval.init(b[0], a[0]),
            .y = if (a[1] <= b[1]) Interval.init(a[1], b[1]) else Interval.init(b[1], a[1]),
            .z = if (a[2] <= b[2]) Interval.init(a[2], b[2]) else Interval.init(b[2], a[2]),
        };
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
