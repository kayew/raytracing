const std = @import("std");
const vec3 = @import("vec3");

pub const Ray = struct {
    origin: vec3.Point3 = @splat(0),
    direction: vec3.Vec3 = @splat(0),

    pub fn init(origin: vec3.Point3, direction: vec3.Vec3) Ray {
        return .{
            .origin = origin,
            .direction = direction,
        };
    }

    pub fn at(self: Ray, t: f64) vec3.Point3 {
        return self.origin + vec3.scaled(self.direction, t);
    }
};
