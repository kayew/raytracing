const std = @import("std");

pub const inf: f64 = std.math.inf(f64);

var prng = std.Random.DefaultPrng.init(42);

pub fn toFloat(x: anytype) f64 {
    return @floatFromInt(x);
}

pub fn degreeToRad(degrees: f64) f64 {
    return std.math.degreesToRadians(degrees);
}

pub fn seedRandom(seed: u64) void {
    prng = std.Random.DefaultPrng.init(seed);
}

/// Returns a random real number in [0, 1).
pub fn randomDouble() f64 {
    return prng.random().float(f64);
}

pub fn randomInt(min: usize, max: usize) usize {
    return prng.random().intRangeAtMost(usize, min, max);
}

/// Returns a random real number scaled to the requested range.
pub fn randomDoubleRange(min: f64, max: f64) f64 {
    return min + (max - min) * randomDouble();
}
