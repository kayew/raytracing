const std = @import("std");

const AABB = @import("aabb.zig").AABB;
const hittable = @import("hittable.zig");
const Hittable = hittable.Hittable;
const HittableList = hittable.HittableList;
const HitRecord = hittable.HitRecord;
const Interval = @import("interval.zig").Interval;
const Ray = @import("ray.zig").Ray;
const util = @import("util.zig");

pub const BVH_Node = struct {
    left: Hittable,
    right: Hittable,
    bbox: AABB,

    const BuildError = std.mem.Allocator.Error || error{EmptyScene};

    pub fn init(allocator: std.mem.Allocator, list: *const HittableList) BuildError!*BVH_Node {
        const objs = try list.allocator.dupe(
            Hittable,
            list.objects.items,
        );
        defer list.allocator.free(objs);

        return initRange(allocator, objs);
    }

    fn boxCompare(axis: usize, a: Hittable, b: Hittable) bool {
        return a.boundingBox().axisInterval(axis).min <
            b.boundingBox().axisInterval(axis).min;
    }

    pub fn initRange(allocator: std.mem.Allocator, objects: []Hittable) BuildError!*BVH_Node {
        if (objects.len == 0) return error.EmptyScene;

        var bbox: AABB = .empty;

        for (objects) |obj| {
            bbox = AABB.merge(bbox, obj.boundingBox());
        }

        const axis = bbox.longestAxis();

        var left: Hittable = undefined;
        var right: Hittable = undefined;

        switch (objects.len) {
            0 => return error.EmptyScene,

            1 => {
                left = objects[0];
                right = objects[0];
            },

            2 => {
                left = objects[0];
                right = objects[1];
            },

            else => {
                std.sort.heap(Hittable, objects, axis, boxCompare);

                const mid = objects.len / 2;

                left = .{ .bvh = try initRange(allocator, objects[0..mid]) };
                right = .{ .bvh = try initRange(allocator, objects[mid..]) };
            },
        }

        const node = try allocator.create(BVH_Node);

        node.* = .{
            .left = left,
            .right = right,
            .bbox = bbox,
        };

        return node;
    }

    pub fn hit(self: *const BVH_Node, r: *const Ray, ray_t: Interval) ?HitRecord {
        if (!self.bbox.hit(r, ray_t))
            return null;

        const hit_left = self.left.hit(r, ray_t);

        const interval_right = Interval.init(
            ray_t.min,
            if (hit_left) |rec| rec.t else ray_t.max,
        );

        return self.right.hit(r, interval_right) orelse hit_left;
    }

    pub fn boundingBox(self: *const BVH_Node) AABB {
        return self.bbox;
    }
};
