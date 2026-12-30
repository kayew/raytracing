const std = @import("std");

const util = @import("util");

pub const Interval = struct {
    min: f64 = util.inf,
    max: f64 = -util.inf,

    pub fn init(min: f64, max: f64) Interval {
        return .{ .min = min, .max = max };
    }

    pub fn size(self: Interval) f64 {
        return self.max - self.min;
    }

    pub fn clamp(self: Interval, x: f64) f64 {
        if (x < self.min) return self.min;
        if (x > self.max) return self.max;
        return x;
    }

    pub fn contains(self: Interval, x: f64) bool {
        return self.min <= x and x <= self.max;
    }

    pub fn surrounds(self: Interval, x: f64) bool {
        return self.min < x and x < self.max;
    }

    pub const empty: Interval = .{};

    pub const universe: Interval = .{
        .min = -util.inf,
        .max = util.inf,
    };

    pub const positive: Interval = .{
        .min = 0,
        .max = util.inf,
    };
};
