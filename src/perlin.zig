const std = @import("std");

const util = @import("util.zig");
const vec3 = @import("vec3.zig");

pub const Perlin = struct {
    const point_count = 256;

    randfloat: [point_count]f64,

    randvec: [point_count]vec3.Vec3,
    perm_x: [point_count]u8,
    perm_y: [point_count]u8,
    perm_z: [point_count]u8,

    pub fn init() Perlin {
        var randfloat: [point_count]f64 = undefined;
        var randvec: [point_count]vec3.Vec3 = undefined;

        for (&randvec) |*value| {
            value.* = vec3.unitVector(vec3.randomRange(-1, 1));
        }

        for (&randfloat) |*value| {
            value.* = util.randomDouble();
        }

        return .{
            .randfloat = randfloat,
            .randvec = randvec,
            .perm_x = generatePerm(),
            .perm_y = generatePerm(),
            .perm_z = generatePerm(),
        };
    }

    pub fn noise(self: *const Perlin, p: vec3.Point3) f64 {
        const floored = @floor(p);
        const frac = p - floored;

        const i: i64 = @trunc(floored[0]);
        const j: i64 = @trunc(floored[1]);
        const k: i64 = @trunc(floored[2]);

        var c: [2][2][2]vec3.Vec3 = undefined;

        inline for (0..2) |di| {
            inline for (0..2) |dj| {
                inline for (0..2) |dk| {
                    const x: usize = @intCast((i + @as(i64, di)) & 255);
                    const y: usize = @intCast((j + @as(i64, dj)) & 255);
                    const z: usize = @intCast((k + @as(i64, dk)) & 255);

                    c[di][dj][dk] = self.randvec[
                        self.perm_x[x] ^
                            self.perm_y[y] ^
                            self.perm_z[z]
                    ];
                }
            }
        }

        return perlinInterp(&c, frac);
    }

    pub fn turb(self: *const Perlin, p: vec3.Point3, depth: usize) f64 {
        var accum: f64 = 0.0;
        var temp_p = p;
        var weight: f64 = 1.0;

        for (0..depth) |_| {
            accum += weight * self.noise(temp_p);
            weight *= 0.5;
            temp_p = vec3.scaled(temp_p, 2.0);
        }

        return @abs(accum);
    }

    fn perlinInterp(
        c: *const [2][2][2]vec3.Vec3,
        frac: vec3.Vec3,
    ) f64 {
        const smoothed = frac * frac *
            (@as(vec3.Vec3, @splat(3.0)) - vec3.scaled(frac, 2.0));

        const uu, const vv, const ww = smoothed;

        var accum: f64 = 0.0;

        inline for (0..2) |i| {
            inline for (0..2) |j| {
                inline for (0..2) |k| {
                    const displacement = frac - @as(vec3.Vec3, .{
                        @floatFromInt(i),
                        @floatFromInt(j),
                        @floatFromInt(k),
                    });

                    const weight_u = if (i == 1) uu else 1.0 - uu;
                    const weight_v = if (j == 1) vv else 1.0 - vv;
                    const weight_w = if (k == 1) ww else 1.0 - ww;

                    accum += weight_u * weight_v * weight_w *
                        vec3.dot(c[i][j][k], displacement);
                }
            }
        }

        return accum;
    }

    fn index(component: f64) u8 {
        const n: i64 = @trunc(4.0 * component);
        return @intCast(n & 255);
    }

    fn generatePerm() [point_count]u8 {
        var p: [point_count]u8 = undefined;

        for (&p, 0..) |*value, i| {
            value.* = @intCast(i);
        }

        permute(&p);

        return p;
    }

    fn permute(p: *[point_count]u8) void {
        var i: usize = point_count - 1;

        while (i > 0) : (i -= 1) {
            const target = util.randomInt(0, i);
            std.mem.swap(u8, &p[i], &p[target]);
        }
    }
};
