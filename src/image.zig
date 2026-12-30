const std = @import("std");

const Color = @import("color.zig").Color;

extern fn stbi_loadf(
    filename: [*:0]const u8,
    x: *c_int,
    y: *c_int,
    channels_in_file: *c_int,
    desired_channels: c_int,
) ?[*]f32;

extern fn stbi_image_free(data: *anyopaque) void;

pub const Image = struct {
    width: usize = 0,
    height: usize = 0,
    data: ?[]f32 = null,

    const channels = 3;

    pub fn load(filename: [:0]const u8) !Image {
        var width: c_int = 0;
        var height: c_int = 0;
        var original_channels: c_int = 0;

        const pixels = stbi_loadf(
            filename.ptr,
            &width,
            &height,
            &original_channels,
            channels,
        ) orelse return error.ImageLoadFailed;

        errdefer stbi_image_free(@ptrCast(pixels));

        if (width <= 0 or height <= 0)
            return error.InvalidImageDimensions;

        const w: usize = @intCast(width);
        const h: usize = @intCast(height);

        const count = try std.math.mul(
            usize,
            try std.math.mul(usize, w, h),
            channels,
        );

        return .{
            .width = w,
            .height = h,
            .data = pixels[0..count],
        };
    }

    pub fn deinit(self: *Image) void {
        if (self.data) |pixels| {
            stbi_image_free(@ptrCast(pixels.ptr));
        }

        self.* = .{};
    }

    pub fn pixelData(self: *const Image, x: usize, y: usize) Color {
        const pixels = self.data orelse return .{ 1, 0, 1 };

        const i = @min(x, self.width - 1);
        const j = @min(y, self.height - 1);

        const offset = (j * self.width + i) * channels;

        return .{
            pixels[offset],
            pixels[offset + 1],
            pixels[offset + 2],
        };
    }
};
