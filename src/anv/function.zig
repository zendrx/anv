const std = @import("std");
const crypto = std.crypto.aead;
const AesGcm = crypto.aes_gcm.Aes256Gcm;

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

pub fn decrypt(io: std.Io, allocator: std.mem.Allocator, key: [32]u8) ![]u8 {
    const dir = std.Io.Dir.cwd;
    const encrypted_bytes = try std.Io.Dir.readFileAlloc(dir, io, allocator, ".anv", 1024 * 1024);
    defer allocator.free(encrypted_bytes);
    if (encrypted_bytes.len < 12 + 16) {
        return error.InvalidStorefile;
    }
    var nonce: [12]u8 = undefined;
    var tag: [16]u8 = undefined;
    @memcpy(&nonce, encrypted_bytes[0..12]);
    @memcpy(&tag, encrypted_bytes[12..28]);
    const ciphertext = encrypted_bytes[28..];
    const decrypted = try allocator.alloc(u8, ciphertext.len);
    try AesGcm.decrypt(
        decrypted,
        ciphertext,
        &tag,
        "",
        nonce,
        key,
    );
    return decrypted;
}
