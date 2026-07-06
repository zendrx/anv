const std = @import("std");
const print = std.debug.print;
const crypto = std.crypto.aead;
const AesGcm = crytpo.aes_gcm.Aes256Gcm;

pub fn encrypt(io: std.Io, key: []const u8, allocator: std.mem.Allocator, data: []const u8) !void {}
