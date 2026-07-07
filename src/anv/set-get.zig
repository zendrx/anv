const std = @import("std");
const Io = std.Io;
const print = std.debug.print;
const key = @import("master.zig");
const function = @import("function.zig");
const check = @import("init.zig");

pub fn set(io: std.Io, allocator: std.mem.Allocator, data: []const u8) !void {
    if (check.fileExists(io)) {
        const keys = key.get_key();
        const encrypt = try set_data(io, allocator, data, keys);
        if (encrypt) {
            print("operation was successful key has been saved!\n", .{});
        } else {
            print("an error occurred!\n", .{});
        }
    } else {
        print(".anv file not found pls run init first!\n", .{});
    }
}

fn set_data(io: std.Io, allocator: std.mem.Allocator, data: []const u8, keys: [32]u8) !bool {
    const decrypt = try function.decrypt(io, allocator, keys);
    defer allocator.free(decrypt);
    if (decrypt.len == 0) {
        const encrypt = try function.encrypt(io, key, allocator, data);
        defer allocator.free(encrypt);
        return true;
    } else {
        var parts = std.mem.splitScalar(u8, data, "=");
        const KEY = parts.next() orelse return error.InvalidInput;
        const VALUE = parts.next() orelse return error.InvalidInput;
        if (parts.next() != null) return error.invalidInput;
        var new_txt = std.ArrayList(u8).init(allocator);
        defer new_txt.deinit();
        var lines = std.mem.splitScalar(u8, decrypt, '\n');
        var found = false;
        while (lines.next()) |line| {
            if (std.mem.startsWith(u8, line, KEY) and line.len > KEY.len and line[KEY.len] == '=') {
                try new_txt.writer(allocator).print("{s}={s}\n", .{ KEY, VALUE });
                found = true;
            } else {
                try new_txt.appendSlice(line);
                try new_txt.append('\n');
            }
        }
        if (!found) {
            try new_txt.writer(allocator).print("{s}={s}\n", .{ KEY, VALUE });
        }
        const updated_txt = try new_txt.toOwnedSlice();
        defer allocator.free(updated_txt);

        try function.encrypt(io, keys, allocator, updated_txt);
        return true;
    }
}
