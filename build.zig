const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const util = b.createModule(.{
        .root_source_file = b.path("src/util.zig"),
        .target = target,
        .optimize = optimize,
    });

    const vec3 = b.createModule(.{
        .root_source_file = b.path("src/vec3.zig"),
        .target = target,
        .optimize = optimize,
        .imports = &.{
            .{ .name = "util", .module = util },
        },
    });

    const ray = b.createModule(.{
        .root_source_file = b.path("src/ray.zig"),
        .target = target,
        .optimize = optimize,
        .imports = &.{
            .{ .name = "vec3", .module = vec3 },
        },
    });

    const interval = b.createModule(.{
        .root_source_file = b.path("src/interval.zig"),
        .target = target,
        .optimize = optimize,
        .imports = &.{
            .{ .name = "util", .module = util },
        },
    });

    const aabb = b.createModule(.{
        .root_source_file = b.path("src/aabb.zig"),
        .target = target,
        .optimize = optimize,
        .imports = &.{
            .{ .name = "vec3", .module = vec3 },
            .{ .name = "ray", .module = ray },
            .{ .name = "interval", .module = interval },
        },
    });

    const color = b.createModule(.{
        .root_source_file = b.path("src/color.zig"),
        .target = target,
        .optimize = optimize,
        .imports = &.{
            .{ .name = "vec3", .module = vec3 },
            .{ .name = "interval", .module = interval },
        },
    });

    const hittable = b.createModule(.{
        .root_source_file = b.path("src/hittable.zig"),
        .target = target,
        .optimize = optimize,
        .imports = &.{
            .{ .name = "vec3", .module = vec3 },
            .{ .name = "ray", .module = ray },
            .{ .name = "aabb", .module = aabb },
            .{ .name = "interval", .module = interval },
        },
    });

    const bvh = b.createModule(.{
        .root_source_file = b.path("src/bvh.zig"),
        .target = target,
        .optimize = optimize,
        .imports = &.{
            .{ .name = "aabb", .module = aabb },
            .{ .name = "ray", .module = ray },
            .{ .name = "util", .module = util },
            .{ .name = "interval", .module = interval },
            .{ .name = "hittable", .module = hittable },
        },
    });

    hittable.addImport("bvh", bvh);

    const material = b.createModule(.{
        .root_source_file = b.path("src/material.zig"),
        .target = target,
        .optimize = optimize,
        .imports = &.{
            .{ .name = "vec3", .module = vec3 },
            .{ .name = "hittable", .module = hittable },
            .{ .name = "aabb", .module = aabb },
            .{ .name = "ray", .module = ray },
            .{ .name = "color", .module = color },
            .{ .name = "util", .module = util },
        },
    });

    hittable.addImport("material", material);

    const camera = b.createModule(.{
        .root_source_file = b.path("src/camera.zig"),
        .target = target,
        .optimize = optimize,
        .imports = &.{
            .{ .name = "vec3", .module = vec3 },
            .{ .name = "color", .module = color },
            .{ .name = "ray", .module = ray },
            .{ .name = "interval", .module = interval },
            .{ .name = "hittable", .module = hittable },
            .{ .name = "util", .module = util },
        },
    });

    const texture = b.createModule(.{
        .root_source_file = b.path("src/texture.zig"),
        .target = target,
        .optimize = optimize,
        .imports = &.{
            .{ .name = "color", .module = color },
            .{ .name = "vec3", .module = vec3 },
        },
    });

    material.addImport("texture", texture);

    const image = b.createModule(.{
        .root_source_file = b.path("src/image.zig"),
        .target = target,
        .optimize = optimize,
        .link_libc = true,
        .imports = &.{
            .{ .name = "color", .module = color },
        },
    });

    image.addCSourceFile(.{
        .file = b.path("external/stb_image.c"),
        .flags = &.{},
    });

    image.addIncludePath(b.path("external"));
    texture.addImport("image", image);

    const exe = b.addExecutable(.{
        .name = "raytracing",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/main.zig"),
            .target = target,
            .optimize = optimize,
            .imports = &.{
                .{ .name = "vec3", .module = vec3 },
                .{ .name = "color", .module = color },
                .{ .name = "ray", .module = ray },
                .{ .name = "util", .module = util },
                .{ .name = "hittable", .module = hittable },
                .{ .name = "interval", .module = interval },
                .{ .name = "texture", .module = texture },
                .{ .name = "camera", .module = camera },
                .{ .name = "material", .module = material },
                .{ .name = "bvh", .module = bvh },
            },
        }),
    });

    b.installArtifact(exe);

    // Run
    const run_cmd = b.addRunArtifact(exe);
    run_cmd.setCwd(b.path("."));
    run_cmd.addPassthruArgs();

    const run_step = b.step("run", "Run the application");
    run_step.dependOn(&run_cmd.step);

    // Test
    const tests = b.addTest(.{
        .root_module = exe.root_module,
    });

    const run_tests = b.addRunArtifact(tests);
    const test_step = b.step("test", "Run unit tests");
    test_step.dependOn(&run_tests.step);
}
