const std = @import("std");

const BVH_Node = @import("bvh.zig").BVH_Node;
const Camera = @import("camera.zig").Camera;
const color = @import("color.zig");
const hittable = @import("hittable.zig");
const Hittable = hittable.Hittable;
const HittableList = hittable.HittableList;
const ConstantMedium = hittable.ConstantMedium;
const Interval = @import("interval.zig").Interval;
const mats = @import("material.zig");
const Material = mats.Material;
const Ray = @import("ray.zig").Ray;
const texture = @import("texture.zig");
const Texture = texture.Texture;
const CheckerTexture = texture.CheckerTexture;
const ImageTexture = texture.ImageTexture;
const NoiseTexture = texture.NoiseTexture;
const util = @import("util.zig");
const vec3 = @import("vec3.zig");

fn bouncing_spheres(init: std.process.Init) !void {
    // World
    var world = HittableList.init(init.gpa);
    defer world.deinit();

    const checker = CheckerTexture.initColor(0.32, .{ 0.2, 0.3, 0.1 }, .{ 0.9, 0.9, 0.9 });

    const mat_ground: Material = .{
        .lambertian = .init(.{
            .checker_texture = &checker,
        }),
    };

    try world.add(.{
        .sphere = .init(.{ 0, -1000, 0 }, 1000, &mat_ground),
    });

    var material_arena = std.heap.ArenaAllocator.init(init.gpa);
    defer material_arena.deinit();

    const mat_allocator = material_arena.allocator();

    for (0..22) |i| {
        for (0..22) |j| {
            const a = @as(f64, @floatFromInt(i)) - 11.0;
            const b = @as(f64, @floatFromInt(j)) - 11.0;

            const choose_mat = util.randomDouble();

            const center: vec3.Point3 = .{
                a + 0.9 * util.randomDouble(),
                0.2,
                b + 0.9 * util.randomDouble(),
            };

            const exclusion_center: vec3.Point3 = .{ 4, 0.2, 0 };

            if (vec3.length(center - exclusion_center) > 0.9) {
                if (choose_mat < 0.8) {
                    // diffuse
                    const albedo = vec3.random() * vec3.random();
                    const center2 = center + @as(vec3.Vec3, .{ 0, util.randomDoubleRange(0, 0.5), 0 });

                    const mat_sphere = try mat_allocator.create(Material);

                    mat_sphere.* = .{ .lambertian = .initColor(albedo) };

                    try world.add(.{
                        .sphere = .initMoving(center, center2, 0.2, mat_sphere),
                    });
                } else if (choose_mat < 0.95) {
                    // metal
                    const albedo = vec3.randomRange(0.5, 1);
                    const fuzz = util.randomDoubleRange(0, 0.5);

                    const mat_sphere = try mat_allocator.create(Material);
                    mat_sphere.* = .{
                        .metal = .init(albedo, fuzz),
                    };

                    try world.add(.{
                        .sphere = .init(center, 0.2, mat_sphere),
                    });
                } else {
                    // glass
                    const mat_sphere = try mat_allocator.create(Material);
                    mat_sphere.* = .{ .dielectric = .init(1.5) };

                    try world.add(.{
                        .sphere = .init(center, 0.2, mat_sphere),
                    });
                }
            }
        }
    }

    const mat1: Material = .{ .dielectric = .init(1.5) };
    try world.add(.{ .sphere = .init(.{ 0, 1, 0 }, 1.0, &mat1) });

    const mat2: Material = .{ .lambertian = .initColor(.{ 0.4, 0.2, 0.1 }) };
    try world.add(.{ .sphere = .init(.{ -4, 1, 0 }, 1.0, &mat2) });

    const mat3: Material = .{ .metal = .init(.{ 0.7, 0.6, 0.5 }, 0.0) };
    try world.add(.{ .sphere = .init(.{ 4, 1, 0 }, 1.0, &mat3) });

    // const scene: Hittable = .{ .list = &world };
    var bvh_arena = std.heap.ArenaAllocator.init(init.gpa);
    defer bvh_arena.deinit();

    const root = try BVH_Node.init(bvh_arena.allocator(), &world);

    const scene: Hittable = .{ .bvh = root };

    // Camera
    var cam: Camera = .{
        .aspect_ratio = 16.0 / 9.0,
        .image_width = 400,
        .samples_per_pixel = 100,
        .max_depth = 50,
        .background = .{ 0.70, 0.80, 1.00 },

        .vfov = 20,
        .lookfrom = .{ 13, 2, 3 },
        .lookat = .{ 0, 0, 0 },
        .vup = .{ 0, 1, 0 },

        .defocus_angle = 0.6,
        .focus_dist = 10.0,
    };

    // Output
    var buffer: [4096]u8 = undefined;
    var writer = std.Io.File.stdout().writer(init.io, &buffer);

    try cam.render(&scene, &writer.interface);
}

fn checkered_spheres(init: std.process.Init) !void {
    var world = HittableList.init(init.gpa);
    defer world.deinit();

    const checker = CheckerTexture.initColor(0.32, .{ 0.2, 0.3, 0.1 }, .{ 0.9, 0.9, 0.9 });

    const mat_ground: Material = .{
        .lambertian = .init(.{
            .checker_texture = &checker,
        }),
    };

    try world.add(.{
        .sphere = .init(.{ 0, -10, 0 }, 10, &mat_ground),
    });
    try world.add(.{
        .sphere = .init(.{ 0, 10, 0 }, 10, &mat_ground),
    });

    const scene: Hittable = .{ .list = &world };

    var cam: Camera = .{
        .aspect_ratio = 16.0 / 9.0,
        .image_width = 400,
        .samples_per_pixel = 100,
        .max_depth = 50,
        .background = .{ 0.70, 0.80, 1.00 },

        .vfov = 20,
        .lookfrom = .{ 13, 2, 3 },
        .lookat = .{ 0, 0, 0 },
        .vup = .{ 0, 1, 0 },

        .defocus_angle = 0,
    };

    // Output
    var buffer: [4096]u8 = undefined;
    var writer = std.Io.File.stdout().writer(init.io, &buffer);

    try cam.render(&scene, &writer.interface);
}

fn earth(init: std.process.Init) !void {
    var world = HittableList.init(init.gpa);
    defer world.deinit();

    var earth_texture = try ImageTexture.init("images/earthmap.jpg");
    defer earth_texture.deinit();

    const mat_earth: Material = .{
        .lambertian = .init(.{
            .image_texture = &earth_texture,
        }),
    };

    try world.add(.{
        .sphere = .init(.{ 0, 0, 0 }, 2.0, &mat_earth),
    });

    const cam: Camera = .{
        .aspect_ratio = 16.0 / 9.0,
        .image_width = 400,
        .samples_per_pixel = 100,
        .max_depth = 50,
        .background = .{ 0.70, 0.80, 1.00 },

        .vfov = 20,
        .lookfrom = .{ 0, 0, 12 },
        .lookat = .{ 0, 0, 0 },
        .vup = .{ 0, 1, 0 },

        .defocus_angle = 0.0,
    };

    // Output
    var buffer: [4096]u8 = undefined;
    var writer = std.Io.File.stdout().writer(init.io, &buffer);

    const scene: Hittable = .{ .list = &world };

    try cam.render(&scene, &writer.interface);
}

fn perlin_spheres(init: std.process.Init) !void {
    var world = HittableList.init(init.gpa);
    defer world.deinit();

    const pertext = NoiseTexture.init(4);

    const mat_ground: Material = .{
        .lambertian = .init(.{
            .noise_texture = &pertext,
        }),
    };

    try world.add(.{
        .sphere = .init(.{ 0, -1000, 0 }, 1000, &mat_ground),
    });

    try world.add(.{
        .sphere = .init(.{ 0, 2, 0 }, 2, &mat_ground),
    });

    const cam: Camera = .{
        .aspect_ratio = 16.0 / 9.0,
        .image_width = 400,
        .samples_per_pixel = 100,
        .max_depth = 50,
        .background = .{ 0.70, 0.80, 1.00 },

        .vfov = 20,
        .lookfrom = .{ 13, 2, 3 },
        .lookat = .{ 0, 0, 0 },
        .vup = .{ 0, 1, 0 },

        .defocus_angle = 0.0,
    };

    // Output
    var buffer: [4096]u8 = undefined;
    var writer = std.Io.File.stdout().writer(init.io, &buffer);

    const scene: Hittable = .{ .list = &world };

    try cam.render(&scene, &writer.interface);
}

fn quads(init: std.process.Init) !void {
    var world = HittableList.init(init.gpa);
    defer world.deinit();

    const left_red: Material = .{ .lambertian = .initColor(.{ 1.0, 0.2, 0.2 }) };
    const back_green: Material = .{ .lambertian = .initColor(.{ 0.2, 1.0, 0.2 }) };
    const right_blue: Material = .{ .lambertian = .initColor(.{ 0.2, 0.2, 1.0 }) };
    const upper_orange: Material = .{ .lambertian = .initColor(.{ 1.0, 0.5, 0.0 }) };
    const lower_teal: Material = .{ .lambertian = .initColor(.{ 0.2, 0.8, 0.8 }) };

    try world.add(.{
        .planar = .init(.quad, .{ -3, -2, 5 }, .{ 0, 0, -4 }, .{ 0, 4, 0 }, &left_red),
    });

    try world.add(.{
        .planar = .init(.quad, .{ -2, -2, 0 }, .{ 4, 0, 0 }, .{ 0, 4, 0 }, &back_green),
    });

    try world.add(.{
        .planar = .init(.quad, .{ 3, -2, 1 }, .{ 0, 0, 4 }, .{ 0, 4, 0 }, &right_blue),
    });

    try world.add(.{
        .planar = .init(.quad, .{ -2, 3, 1 }, .{ 4, 0, 0 }, .{ 0, 0, 4 }, &upper_orange),
    });

    try world.add(.{
        .planar = .init(.quad, .{ -2, -3, 5 }, .{ 4, 0, 0 }, .{ 0, 0, -4 }, &lower_teal),
    });

    const cam: Camera = .{
        .aspect_ratio = 1.0,
        .image_width = 400,
        .samples_per_pixel = 100,
        .max_depth = 50,
        .background = .{ 0.70, 0.80, 1.00 },

        .vfov = 80,
        .lookfrom = .{ 0, 0, 9 },
        .lookat = .{ 0, 0, 0 },
        .vup = .{ 0, 1, 0 },

        .defocus_angle = 0.0,
    };

    // Output
    var buffer: [4096]u8 = undefined;
    var writer = std.Io.File.stdout().writer(init.io, &buffer);

    const scene: Hittable = .{ .list = &world };

    try cam.render(&scene, &writer.interface);
}

fn simple_light(init: std.process.Init) !void {
    var world = HittableList.init(init.gpa);
    defer world.deinit();

    const pertext = NoiseTexture.init(4);

    const mat_ground: Material = .{
        .lambertian = .init(.{
            .noise_texture = &pertext,
        }),
    };

    try world.add(.{
        .sphere = .init(.{ 0, -1000, 0 }, 1000, &mat_ground),
    });

    try world.add(.{
        .sphere = .init(.{ 0, 2, 0 }, 2, &mat_ground),
    });

    const difflight: Material = .{
        .diffuse_light = .initColor(@splat(4)),
    };

    try world.add(.{
        .sphere = .init(.{ 0, 7, 0 }, 2, &difflight),
    });

    try world.add(.{
        .planar = .init(.quad, .{ 3, 1, -2 }, .{ 2, 0, 0 }, .{ 0, 2, 0 }, &difflight),
    });

    const cam: Camera = .{
        .aspect_ratio = 16.0 / 9.0,
        .image_width = 400,
        .samples_per_pixel = 100,
        .max_depth = 50,
        .background = @splat(0),

        .vfov = 20,
        .lookfrom = .{ 26, 3, 6 },
        .lookat = .{ 0, 2, 0 },
        .vup = .{ 0, 1, 0 },

        .defocus_angle = 0.0,
    };

    // Output
    var buffer: [4096]u8 = undefined;
    var writer = std.Io.File.stdout().writer(init.io, &buffer);

    const scene: Hittable = .{ .list = &world };

    try cam.render(&scene, &writer.interface);
}

fn cornell_box(init: std.process.Init) !void {
    var world = HittableList.init(init.gpa);
    defer world.deinit();

    const red: Material = .{ .lambertian = .initColor(.{ 0.65, 0.05, 0.05 }) };
    const white: Material = .{ .lambertian = .initColor(@splat(0.73)) };
    const green: Material = .{ .lambertian = .initColor(.{ 0.12, 0.45, 0.15 }) };
    const light: Material = .{ .diffuse_light = .initColor(@splat(15)) };

    // Green wall
    try world.add(.{
        .planar = .init(.quad, .{ 555, 0, 0 }, .{ 0, 555, 0 }, .{ 0, 0, 555 }, &green),
    });

    // Red wall
    try world.add(.{
        .planar = .init(.quad, .{ 0, 0, 0 }, .{ 0, 555, 0 }, .{ 0, 0, 555 }, &red),
    });

    // Ceiling light
    try world.add(.{
        .planar = .init(.quad, .{ 343, 554, 332 }, .{ -130, 0, 0 }, .{ 0, 0, -105 }, &light),
    });

    // Floor
    try world.add(.{
        .planar = .init(.quad, .{ 0, 0, 0 }, .{ 555, 0, 0 }, .{ 0, 0, 555 }, &white),
    });

    // Ceiling
    try world.add(.{
        .planar = .init(.quad, .{ 555, 555, 555 }, .{ -555, 0, 0 }, .{ 0, 0, -555 }, &white),
    });

    // Back wall
    try world.add(.{
        .planar = .init(.quad, .{ 0, 0, 555 }, .{ 555, 0, 0 }, .{ 0, 555, 0 }, &white),
    });

    // Tall box
    var box1 = try HittableList.box(
        init.gpa,
        .{ 0, 0, 0 },
        .{ 165, 330, 165 },
        &white,
    );
    defer box1.deinit();

    const box1_obj: Hittable = .{ .list = &box1 };
    const box1_rot: Hittable = .{ .rotate_y = .init(&box1_obj, 15) };

    try world.add(.{
        .translate = .init(&box1_rot, .{ 265, 0, 295 }),
    });

    // Short box
    var box2 = try HittableList.box(
        init.gpa,
        .{ 0, 0, 0 },
        .{ 165, 165, 165 },
        &white,
    );
    defer box2.deinit();

    const box2_obj: Hittable = .{ .list = &box2 };
    const box2_rot: Hittable = .{ .rotate_y = .init(&box2_obj, -18) };

    try world.add(.{
        .translate = .init(&box2_rot, .{ 130, 0, 65 }),
    });

    const scene: Hittable = .{ .list = &world };

    const cam: Camera = .{
        .aspect_ratio = 1.0,
        .image_width = 600,
        .samples_per_pixel = 200,
        .max_depth = 50,
        .background = @splat(0),

        .vfov = 40,
        .lookfrom = .{ 278, 278, -800 },
        .lookat = .{ 278, 278, 0 },
        .vup = .{ 0, 1, 0 },

        .defocus_angle = 0.0,
    };

    // Output
    var buffer: [4096]u8 = undefined;
    var writer = std.Io.File.stdout().writer(init.io, &buffer);

    try cam.render(&scene, &writer.interface);
}

fn cornell_smoke(init: std.process.Init) !void {
    var world = HittableList.init(init.gpa);
    defer world.deinit();

    const red: Material = .{ .lambertian = .initColor(.{ 0.65, 0.05, 0.05 }) };
    const white: Material = .{ .lambertian = .initColor(@splat(0.73)) };
    const green: Material = .{ .lambertian = .initColor(.{ 0.12, 0.45, 0.15 }) };
    const light: Material = .{ .diffuse_light = .initColor(@splat(7)) };

    // Green wall
    try world.add(.{
        .planar = .init(.quad, .{ 555, 0, 0 }, .{ 0, 555, 0 }, .{ 0, 0, 555 }, &green),
    });

    // Red wall
    try world.add(.{
        .planar = .init(.quad, @splat(0), .{ 0, 555, 0 }, .{ 0, 0, 555 }, &red),
    });

    // Ceiling light
    try world.add(.{
        .planar = .init(.quad, .{ 113, 554, 127 }, .{ 330, 0, 0 }, .{ 0, 0, 305 }, &light),
    });

    // Floor
    try world.add(.{
        .planar = .init(.quad, .{ 0, 555, 0 }, .{ 555, 0, 0 }, .{ 0, 0, 555 }, &white),
    });

    // Ceiling
    try world.add(.{
        .planar = .init(.quad, @splat(0), .{ 555, 0, 0 }, .{ 0, 0, 555 }, &white),
    });

    // Back wall
    try world.add(.{
        .planar = .init(.quad, .{ 0, 0, 555 }, .{ 555, 0, 0 }, .{ 0, 555, 0 }, &white),
    });

    // Tall box
    var box1 = try HittableList.box(
        init.gpa,
        .{ 0, 0, 0 },
        .{ 165, 330, 165 },
        &white,
    );
    defer box1.deinit();

    const box1_obj: Hittable = .{ .list = &box1 };
    const box1_rot: Hittable = .{ .rotate_y = .init(&box1_obj, 15) };
    const box1_trans: Hittable = .{ .translate = .init(&box1_rot, .{ 265, 0, 295 }) };

    // Short box
    var box2 = try HittableList.box(
        init.gpa,
        .{ 0, 0, 0 },
        .{ 165, 165, 165 },
        &white,
    );
    defer box2.deinit();

    const box2_obj: Hittable = .{ .list = &box2 };
    const box2_rot: Hittable = .{ .rotate_y = .init(&box2_obj, -18) };
    const box2_trans: Hittable = .{ .translate = .init(&box2_rot, .{ 130, 0, 65 }) };

    const black_smoke = ConstantMedium.initColor(&box1_trans, 0.01, @splat(0));
    const white_smoke = ConstantMedium.initColor(&box2_trans, 0.01, @splat(1));

    try world.add(.{ .constant_medium = &black_smoke });
    try world.add(.{ .constant_medium = &white_smoke });

    const scene: Hittable = .{ .list = &world };

    const cam: Camera = .{
        .aspect_ratio = 1.0,
        .image_width = 600,
        .samples_per_pixel = 200,
        .max_depth = 50,
        .background = @splat(0),

        .vfov = 40,
        .lookfrom = .{ 278, 278, -800 },
        .lookat = .{ 278, 278, 0 },
        .vup = .{ 0, 1, 0 },

        .defocus_angle = 0.0,
    };

    // Output
    var buffer: [4096]u8 = undefined;
    var writer = std.Io.File.stdout().writer(init.io, &buffer);

    try cam.render(&scene, &writer.interface);
}

fn finalScene(
    init: std.process.Init,
    image_width: usize,
    samples_per_pixel: usize,
    max_depth: usize,
) !void {
    var arena = std.heap.ArenaAllocator.init(init.gpa);
    defer arena.deinit();

    const allocator = arena.allocator();

    var world = HittableList.init(allocator);

    // Ground
    var boxes1 = HittableList.init(allocator);

    const ground: Material = .{
        .lambertian = .initColor(.{ 0.48, 0.83, 0.53 }),
    };

    const boxes_per_side = 20;
    const w: f64 = 100.0;

    try boxes1.objects.ensureTotalCapacity(
        allocator,
        boxes_per_side * boxes_per_side,
    );

    for (0..boxes_per_side) |i| {
        for (0..boxes_per_side) |j| {
            const x0 = -1000.0 + @as(f64, @floatFromInt(i)) * w;
            const z0 = -1000.0 + @as(f64, @floatFromInt(j)) * w;
            const y0 = 0.0;

            const x1 = x0 + w;
            const y1 = util.randomDoubleRange(1, 101);
            const z1 = z0 + w;

            const box = try allocator.create(HittableList);

            box.* = try HittableList.box(
                allocator,
                .{ x0, y0, z0 },
                .{ x1, y1, z1 },
                &ground,
            );

            try boxes1.add(.{ .list = box });
        }
    }

    try world.add(.{
        .bvh = try BVH_Node.init(allocator, &boxes1),
    });

    // Light
    const light: Material = .{
        .diffuse_light = .initColor(@splat(7)),
    };

    try world.add(.{
        .planar = .init(
            .quad,
            .{ 123, 554, 147 },
            .{ 300, 0, 0 },
            .{ 0, 0, 265 },
            &light,
        ),
    });

    // Moving sphere
    const center1: vec3.Point3 = .{ 400, 400, 200 };
    const center2 = center1 + @as(vec3.Vec3, .{ 30, 0, 0 });

    const sphere_material: Material = .{
        .lambertian = .initColor(.{ 0.7, 0.3, 0.1 }),
    };

    try world.add(.{
        .sphere = .initMoving(center1, center2, 50, &sphere_material),
    });

    // Glass sphere
    const glass: Material = .{
        .dielectric = .init(1.5),
    };

    try world.add(.{
        .sphere = .init(.{ 260, 150, 45 }, 50, &glass),
    });

    // Metal sphere
    const metal: Material = .{
        .metal = .init(.{ 0.8, 0.8, 0.9 }, 1.0),
    };

    try world.add(.{
        .sphere = .init(.{ 0, 150, 145 }, 50, &metal),
    });

    // Blue fog inside a glass sphere
    const boundary1: Hittable = .{
        .sphere = .init(.{ 360, 150, 145 }, 70, &glass),
    };

    const blue_medium = ConstantMedium.initColor(
        &boundary1,
        0.2,
        .{ 0.2, 0.4, 0.9 },
    );

    try world.add(boundary1);
    try world.add(.{ .constant_medium = &blue_medium });

    // Atmospheric fog
    const boundary2: Hittable = .{
        .sphere = .init(.{ 0, 0, 0 }, 5000, &glass),
    };

    const atmosphere = ConstantMedium.initColor(
        &boundary2,
        0.0001,
        @splat(1),
    );

    try world.add(.{ .constant_medium = &atmosphere });

    // Earth
    var earth_texture = try ImageTexture.init("images/earthmap.jpg");
    defer earth_texture.deinit();

    const earth_material: Material = .{
        .lambertian = .init(.{
            .image_texture = &earth_texture,
        }),
    };

    try world.add(.{
        .sphere = .init(.{ 400, 200, 400 }, 100, &earth_material),
    });

    // Perlin noise sphere
    const pertext = NoiseTexture.init(0.2);

    const noise_material: Material = .{
        .lambertian = .init(.{
            .noise_texture = &pertext,
        }),
    };

    try world.add(.{
        .sphere = .init(.{ 220, 280, 300 }, 80, &noise_material),
    });

    // Cluster of white spheres
    var boxes2 = HittableList.init(allocator);

    const white: Material = .{
        .lambertian = .initColor(@splat(0.73)),
    };

    const ns = 1000;

    try boxes2.objects.ensureTotalCapacity(allocator, ns);

    for (0..ns) |_| {
        try boxes2.add(.{
            .sphere = .init(
                vec3.randomRange(0, 165),
                10,
                &white,
            ),
        });
    }

    const cluster: Hittable = .{
        .bvh = try BVH_Node.init(allocator, &boxes2),
    };

    const rotated_cluster: Hittable = .{
        .rotate_y = .init(&cluster, 15),
    };

    try world.add(.{
        .translate = .init(&rotated_cluster, .{ -100, 270, 395 }),
    });

    // Camera
    const cam: Camera = .{
        .aspect_ratio = 1.0,
        .image_width = image_width,
        .samples_per_pixel = samples_per_pixel,
        .max_depth = max_depth,
        .background = @splat(0),

        .vfov = 40,
        .lookfrom = .{ 478, 278, -600 },
        .lookat = .{ 278, 278, 0 },
        .vup = .{ 0, 1, 0 },

        .defocus_angle = 0,
    };

    // Output
    var buffer: [4096]u8 = undefined;
    var writer = std.Io.File.stdout().writer(init.io, &buffer);

    const scene: Hittable = .{ .list = &world };

    try cam.render(&scene, &writer.interface);
}

pub fn main(init: std.process.Init) !void {
    switch (10) {
        1 => try bouncing_spheres(init),
        2 => try checkered_spheres(init),
        3 => try earth(init),
        4 => try perlin_spheres(init),
        5 => try quads(init),
        6 => try simple_light(init),
        7 => try cornell_box(init),
        8 => try cornell_smoke(init),
        9 => try finalScene(init, 800, 10000, 40),
        else => try finalScene(init, 400, 200, 4),
    }
}
