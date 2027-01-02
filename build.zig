const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const root = b.createModule(.{
        .root_source_file = b.path("src/root.zig"),
        .target = target,
        .optimize = optimize,
    });

    const main = b.createModule(.{
        .root_source_file = b.path("src/main.zig"),
        .target = target,
        .optimize = optimize,
        .link_libc = true,
    });

    // External dependencies
    main.addIncludePath(b.path("external"));
    main.addCSourceFile(.{
        .file = b.path("external/stb_image.c"),
        .flags = &.{},
    });
    main.addImport("raytracing", root);

    // Executable
    const exe = b.addExecutable(.{
        .name = "raytracing",
        .root_module = main,
    });

    b.installArtifact(exe);

    // Run
    const run_cmd = b.addRunArtifact(exe);
    run_cmd.setCwd(b.path("."));
    run_cmd.addPassthruArgs();

    const run_step = b.step("run", "Run the application");
    run_step.dependOn(&run_cmd.step);

    const examples = [_][]const u8{
        "pi",
        "integrate_x_sq",
        "estimate_halfway",
        "sphere_importance",
        "sphere_plot",
        "cos_cubed",
    };

    for (examples) |name| {
        const example = b.addExecutable(.{
            .name = name,
            .root_module = b.createModule(.{
                .root_source_file = b.path(
                    b.fmt("examples/{s}.zig", .{name}),
                ),
                .target = target,
                .optimize = optimize,
            }),
        });

        example.root_module.addImport("raytracing", root);

        const run_example = b.addRunArtifact(example);
        run_example.addPassthruArgs();

        const step = b.step(name, b.fmt("Run {s} example", .{name}));
        step.dependOn(&run_example.step);
    }
}
