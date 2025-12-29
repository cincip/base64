const std = @import("std");

pub const Base64 = struct {
    const table = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/".*;

    pub fn encode(allocator: std.mem.Allocator, input: []const u8) ![]u8 {
        if (input.len == 0) return try allocator.dupe(u8, "");

        const out_len = calcEncodeLength(input);
        var output = try allocator.alloc(u8, out_len);
        
        var i: usize = 0;
        var j: usize = 0;

        while (i + 3 <= input.len) : (i += 3) {
            output[j] = table[input[i] >> 2];
            output[j + 1] = table[((input[i] & 0x03) << 4) | (input[i + 1] >> 4)];
            output[j + 2] = table[((input[i + 1] & 0x0f) << 2) | (input[i + 2] >> 6)];
            output[j + 3] = table[input[i + 2] & 0x3f];
            j += 4;
        }

        const remaining = input.len - i;
        if (remaining == 1) {
            output[j] = table[input[i] >> 2];
            output[j + 1] = table[(input[i] & 0x03) << 4];
            output[j + 2] = '=';
            output[j + 3] = '=';
        } else if (remaining == 2) {
            output[j] = table[input[i] >> 2];
            output[j + 1] = table[((input[i] & 0x03) << 4) | (input[i + 1] >> 4)];
            output[j + 2] = table[(input[i + 1] & 0x0f) << 2];
            output[j + 3] = '=';
        }

        return output;
    }

    pub fn decode(allocator: std.mem.Allocator, input: []const u8) ![]u8 {
        if (input.len == 0) return try allocator.dupe(u8, "");
        if (input.len % 4 != 0) return error.InvalidPadding;

        const out_len = try calcDecodeLength(input);
        var output = try allocator.alloc(u8, out_len);

        var i: usize = 0;
        var j: usize = 0;

        while (i < input.len) : (i += 4) {
            const b0 = try charToIndex(input[i]);
            const b1 = try charToIndex(input[i + 1]);
            const b2 = try charToIndex(input[i + 2]);
            const b3 = try charToIndex(input[i + 3]);

            output[j] = (b0 << 2) | (b1 >> 4);
            if (j + 1 < out_len) output[j + 1] = ((b1 & 0x0f) << 4) | (b2 >> 2);
            if (j + 2 < out_len) output[j + 2] = ((b2 & 0x03) << 6) | b3;
            j += 3;
        }
        return output;
    }

    fn charToIndex(char: u8) !u8 {
        if (char == '=') return 0;
        for (table, 0..) |c, i| {
            if (c == char) return @intCast(i);
        }
        return error.InvalidCharacter;
    }
};

pub fn calcEncodeLength(input: []const u8) usize {
    return ((input.len + 2) / 3) * 4;
}

pub fn calcDecodeLength(input: []const u8) !usize {
    if (input.len == 0) return 0;
    var pad: usize = 0;
    if (input[input.len - 1] == '=') pad += 1;
    if (input[input.len - 2] == '=') pad += 1;
    return (input.len / 4) * 3 - pad;
}


pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const allocator = gpa.allocator();

    const original = "Dinğazı Qwat Jaïlawulı might have the divine intelligence";
    const encoded = try Base64.encode(allocator, original);
    defer allocator.free(encoded);

    const decoded = try Base64.decode(allocator, encoded);
    defer allocator.free(decoded);

    std.debug.print("Original: {s}\n", .{original});
    std.debug.print("Encoded:  {s}\n", .{encoded});
    std.debug.print("Decoded:  {s}\n", .{decoded});
}
