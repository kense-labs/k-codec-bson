namespace codec_bson;
import std;
import .internal.text_utf8;
struct Element { kind: i64, key: i64, end_key: i64, start: i64, stop: i64, bits: u64 = 0, depth: i64, parent: i64 }
inline fn bson_diagnostic(rc: i64) -> const u8[:] { if rc == 0 { return "ok"; } if rc == 1 { return "short read"; } if rc == 2 { return "invalid length or terminator"; } if rc == 3 { return "unknown element type"; } if rc == 4 { return "invalid UTF-8"; } if rc == 5 { return "depth exceeded"; } if rc == 6 { return "invalid array key"; } return "invalid value"; }
inline fn little(s: const u8[:], p: i64, width: i64) -> u64 { var v: u64 = 0; for i in width { v |= (s[p + i] as u64) << (8 * i); } return v; }
inline fn length(s: const u8[:], p: i64, end: i64) -> i64 {
    if end - p < 4 { return -1; } let n = little(s, p, 4); if n > 2147483647 { return -2; } return n as i64;
}
inline fn cstring(s: const u8[:], p: i64&, end: i64) -> i64 {
    let first = p; while p >= 0 && p < end && p < s.len && s[p] != 0 { p += 1; } if p == end { return 2; }
    if !text_utf8::valid(s[first..p]) { return 4; } p += 1; return 0;
}
inline fn string_value(s: const u8[:], p: i64&, end: i64) -> i64 {
    let n = length(s, p, end); if n < 1 || n > end - p - 4 { return 2; } p += 4;
    if s[p + n - 1] != 0 { return 2; } if !text_utf8::valid(s[p..p + n - 1]) { return 4; } p += n; return 0;
}
fn index_key(s: const u8[:], index: i64) -> bool { let want = str(index); return s == want[..]; }
recursive fn document(s: const u8[:], p: i64&, end: i64, depth: i64, limit: i64, parent: i64, array: bool, fields: Element[>..]&) -> i64 {
    if depth >= limit { return 5; } let n = length(s, p, end); if n == -1 || n > end - p { return 1; } if n < 5 { return 2; }
    let last = p + n - 1; p += 4; var index = 0;
    while p >= 0 && p < last && last < s.len {
        let t = s[p] as i64; p += 1; let key = p; let status = cstring(s, p, last); if status != 0 { return status; }
        if array && !index_key(s[key..p - 1], index) { p = key; return 6; } index += 1;
        let id = fields.len; fields.push(Element { kind: t, key: key, end_key: p - 1, start: p, stop: p, depth: depth, parent: parent, .. });
        if t == 3 || t == 4 {
            let rc = document(s, p, last, depth + 1, limit, id, t == 4, fields); if rc != 0 { return rc; }
        } else if t == 2 || t == 13 || t == 14 {
            let rc = string_value(s, p, last); if rc != 0 { return rc; } fields[id].start += 4;
        } else if t == 5 {
            let size = length(s, p, last); if size < 0 || size > last - p - 5 { return 2; }
            if s[p + 4] == 2 && (size < 4 || length(s, p + 5, last) != size - 4) { return 2; }
            fields[id].bits = s[p + 4]; fields[id].start += 5; p += 5 + size;
        } else if t == 11 {
            for j in 2 { let rc = cstring(s, p, last); if rc != 0 { return rc; } }
        } else if t == 12 {
            let rc = string_value(s, p, last); if rc != 0 { return rc; } if last - p < 12 { return 1; } p += 12;
        } else if t == 15 {
            let size = length(s, p, last); if size < 14 || size > last - p { return 2; } let stop = p + size; p += 4;
            let rc = string_value(s, p, stop); if rc != 0 { return rc; }
            let err = document(s, p, stop, depth + 1, limit, id, false, fields); if err != 0 { return err; } if p != stop { return 2; }
        } else {
            var width = 0;
            if t == 1 || t == 9 || t == 17 || t == 18 { width = 8; } else if t == 16 { width = 4; } else if t == 19 { width = 16; } else if t == 7 { width = 12; }
            else if t == 8 { width = 1; } else if t != 6 && t != 10 && t != 127 && t != 255 { return 3; }
            if width > last - p { return 1; } if t == 8 && s[p] > 1 { return 7; } if width <= 8 { fields[id].bits = little(s, p, width); } p += width;
        }
        fields[id].stop = if t == 2 || t == 13 || t == 14 { p - 1 } else { p };
    }
    if s[last] != 0 { return 2; } p += 1; return 0;
}
fn read_document(s: const u8[:], limit: i64, out: Element[>..]&, offset: i64&) -> i64 {
    offset = 0; if limit > 128 { return 5; } var fields: Element[>..] = []; let rc = document(s, offset, s.len, 0, limit, -1, false, fields); if rc != 0 { return rc; }
    if offset != s.len { return 2; } out.append(fields); return 0;
}
