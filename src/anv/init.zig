const std = @import("std");
const print = std.debug.print;
const master_key = @import("master_key.zig");
const encrypt = @import("encrypt.zig");

pub fn init(io: std.Io, allocator: std.mem.Allocator) void {
    if (try fileExists(io)) {
        print(".anv store exists!\n", .{});
    } else {
        create_file(io, allocator);
    }
}

pub fn fileExists(io: std.Io) !bool {
    const path: []const u8 = ".anv";
    const file = std.Io.Dir.cwd().openFile(io, path, .{}) catch |err| {
        if (err == error.FileNotFound) {
            return false;
        }
        return err;
    };
    defer file.close(io);
    return true;
}

pub fn create_file(io: std.Io, allocator: std.mem.Allocator) void {
    const filename: []const u8 = ".anv";
    const dir = io.Dir.cwd;
    const file = try io.Dir.createFile(dir, io, filename, .{
        .write = true,
        .truncate = true,
        .lock = .exclusive,
    });
    defer file.close(io);
    const key = try master_key.create();
    const data: []const u8 = "";
    const crypt = try encrypt.encrypt(io, key, allocator, data);
    defer allocator.free(crypt);
    var buffer: [4096]u8 = undefined;
    var file_writer = Io.File.writer(file, io, buffer);
    const writer = &file_writer.interface;

    try writer.writeAll(crypt);
    try file_writer.flush();

    print("anv initialized successfully!\n", .{});
}
