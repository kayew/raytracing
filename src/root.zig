// Mathematics
pub const util = @import("util.zig");
pub const vec3 = @import("vec3.zig");

pub const Vec3 = vec3.Vec3;
pub const Point3 = vec3.Point3;
pub const Interval = @import("interval.zig").Interval;

// Rendering
pub const Camera = @import("camera.zig").Camera;
pub const Ray = @import("ray.zig").Ray;

pub const color = @import("color.zig");
pub const Color = color.Color;

// Geometry
pub const hittable = @import("hittable.zig");

pub const Hittable = hittable.Hittable;
pub const HittableList = hittable.HittableList;
pub const HitRecord = hittable.HitRecord;
pub const Sphere = hittable.Sphere;
pub const Planar = hittable.Planar;
pub const Translate = hittable.Translate;
pub const RotateY = hittable.RotateY;
pub const ConstantMedium = hittable.ConstantMedium;

// Acceleration structures
pub const AABB = @import("aabb.zig").AABB;
pub const BVH_Node = @import("bvh.zig").BVH_Node;

// Materials
pub const material = @import("material.zig");

pub const Material = material.Material;
pub const Lambertian = material.Lambertian;
pub const Metal = material.Metal;
pub const Dielectric = material.Dielectric;
pub const DiffuseLight = material.DiffuseLight;
pub const Isotropic = material.Isotropic;

// Textures
pub const texture = @import("texture.zig");

pub const Texture = texture.Texture;
pub const SolidColor = texture.SolidColor;
pub const CheckerTexture = texture.CheckerTexture;
pub const ImageTexture = texture.ImageTexture;
pub const NoiseTexture = texture.NoiseTexture;
pub const Perlin = @import("perlin.zig").Perlin;
