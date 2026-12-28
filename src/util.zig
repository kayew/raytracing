const std = @import("std");

pub const pi: comptime_float = std.math.pi;
pub const inf: f64 = std.math.inf(f64);

var prng = std.Random.DefaultPrng.init(42);

pub fn degreeToRad(degrees: f64) f64 {
    return degrees * pi / 180.0;
}

pub fn seedRandom(seed: u64) void {
    prng = std.Random.DefaultPrng.init(seed);
}

/// Returns a random real number in [0, 1).
pub fn randomDouble() f64 {
    return prng.random().float(f64);
}

/// Returns a random real number scaled to the requested range.
pub fn randomDoubleRange(min: f64, max: f64) f64 {
    return min + (max - min) * randomDouble();
}
