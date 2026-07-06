const std = @import("std");
const print = std.debug.print;
const crypto = std.crypto.aead;
const AesGcm = crytpo.aes_gcm.Aes256Gcm;

pub fn encrypt(io: std.Io, key: [32]u8, allocator: std.mem.Allocator, data: []const u8) !void {
    if (key.len != AesGcm.key_length) {
        return error.InvalidKeyLength;
    }
    var nonce: [12]u8 = undefined;
    std.crypto.random.bytes(&nonce);
    var tag: [16]u8 = undefined;
    const ciphertext = try allocator.alloc(u8, data.len);
    defer allocator.free(ciphertext);
    AesGcm.encrypt(ciphertext, &tag, data, "", nonce, key);
    const total_len = nonce.len + tag.len + ciphertext.len;
    const store_data = try allocator.alloc(u8, total_len);
    defer allocator.free(store_data);
    var pos: usize = 0;
    @memcpy(store_data[pos..][0..nonce.len], &nonce);
    pos += nonce.len;
    @memcpy(store_data[pos..][0..tag.len], &tag);
    pos += tag.len;
    @memcpy(store_data[pos..][0..ciphertext.len], ciphertext);
    const dir = std.Io.Dir.cwd;
    try std.Io.Dir.writeFile(dir, io, .{
        .sub_path = ".anv",
        .data = store_data,
        .flags = .{
            .write = true,
            .truncate = true,
            .lock = .exclusive,
        },
    });
}
