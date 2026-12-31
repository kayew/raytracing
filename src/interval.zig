const std = @import("std");

const util = @import("util.zig");

pub const Interval = struct {
    min: f64 = util.inf,
    max: f64 = -util.inf,

    pub const empty: Interval = .{};

    pub const universe: Interval = .{
        .min = -util.inf,
        .max = util.inf,
    };

    pub const positive: Interval = .{
        .min = 0,
        .max = util.inf,
    };

    pub fn init(min: f64, max: f64) Interval {
        return .{ .min = min, .max = max };
    }

    pub fn enclose(a: Interval, b: Interval) Interval {
        return init(
            @min(a.min, b.min),
            @max(a.max, b.max),
        );
    }

    pub fn translated(self: Interval, displacement: f64) Interval {
        return .{
            .min = self.min + displacement,
            .max = self.max + displacement,
        };
    }

    pub fn size(self: Interval) f64 {
        return self.max - self.min;
    }

    pub fn clamp(self: Interval, x: f64) f64 {
        if (x < self.min) return self.min;
        if (x > self.max) return self.max;
        return x;
    }

    pub fn expand(self: Interval, delta: f64) Interval {
        const padding = 0.5 * delta;
        return init(self.min - padding, self.max + padding);
    }

    pub fn contains(self: Interval, x: f64) bool {
        return self.min <= x and x <= self.max;
    }

    pub fn surrounds(self: Interval, x: f64) bool {
        return self.min < x and x < self.max;
    }
};
