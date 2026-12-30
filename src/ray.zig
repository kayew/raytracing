const std = @import("std");

const vec3 = @import("vec3.zig");

pub const Ray = struct {
    origin: vec3.Point3 = @splat(0),
    direction: vec3.Vec3 = @splat(0),
    time: f64,

    direction_lensq: f64,

    pub fn init(origin: vec3.Point3, direction: vec3.Vec3) Ray {
        return .{
            .origin = origin,
            .direction = direction,
            .direction_lensq = vec3.lengthSquared(direction),
            .time = 0,
        };
    }

    pub fn initTime(origin: vec3.Point3, direction: vec3.Vec3, ray_time: f64) Ray {
        return .{
            .origin = origin,
            .direction = direction,
            .direction_lensq = vec3.lengthSquared(direction),
            .time = ray_time,
        };
    }

    pub fn at(self: Ray, t: f64) vec3.Point3 {
        return self.origin + vec3.scaled(self.direction, t);
    }
};
