namespace codec_bson;

import std;
import .internal.text_utf8;

struct Element { kind: i64, key: i64, end_key: i64, start: i64, stop: i64, bits: u64 = 0, depth: i64, parent: i64 }

inline fn bson_diagnostic(rc: i64) -> const u8[:] {
    if rc == 0 { return "ok"; }
    if rc == 1 { return "short read"; }
    if rc == 2 { return "invalid length or terminator"; }
    if rc == 3 { return "unknown element type"; }
    if rc == 4 { return "invalid UTF-8"; }
    if rc == 5 { return "depth exceeded"; }
    if rc == 6 { return "invalid array key"; }
    return "invalid value";
}

inline fn little(s: const u8[:], p: i64, width: i64) -> u64 {
    if width == 0 { return 0; }
    if width == 1 { return s[p]; }
    if width == 4 {
        return s[p] | ((s[p + 1] as u64) << 8) | ((s[p + 2] as u64) << 16) | ((s[p + 3] as u64) << 24);
    }
    if width == 8 {
        return s[p]
            | ((s[p + 1] as u64) << 8)
            | ((s[p + 2] as u64) << 16)
            | ((s[p + 3] as u64) << 24)
            | ((s[p + 4] as u64) << 32)
            | ((s[p + 5] as u64) << 40)
            | ((s[p + 6] as u64) << 48)
            | ((s[p + 7] as u64) << 56);
    }
    var v: u64 = 0;
    for i in width { v |= (s[p + i] as u64) << (8 * i); }
    return v;
}

inline fn length(s: const u8[:], p: i64, end: i64) -> i64 {
    if end - p < 4 { return -1; }
    let n = little(s, p, 4);
    if n > 2147483647 { return -2; }
    return n as i64;
}

inline fn cstring(s: const u8[:], p: i64&, end: i64) -> i64 {
    let first = p;
    var non_ascii = false;
    while p >= 0 && p < end && p < s.len {
        let c = s[p];
        if c == 0 { break; }
        if c >= 128 { non_ascii = true; }
        p += 1;
    }
    if p == end { return 2; }
    if non_ascii && !text_utf8::valid(s[first..p]) { return 4; }
    p += 1;
    return 0;
}

inline fn string_value(s: const u8[:], p: i64&, end: i64) -> i64 {
    let n = length(s, p, end);
    if n < 1 || n > end - p - 4 { return 2; }
    p += 4;
    if s[p + n - 1] != 0 { return 2; }
    if !text_utf8::valid(s[p..p + n - 1]) { return 4; }
    p += n;
    return 0;
}

inline fn index_key(s: const u8[:], index: i64) -> bool {
    let n = s.len;
    if n == 0 || (n > 1 && s[0] == 48) { return false; }
    var v = 0;
    for i in n {
        let c = s[i];
        if c < 48 || c > 57 { return false; }
        v = v * 10 + (c - 48);
        if v > index { return false; }
    }
    return v == index;
}

inline fn valid_cstring_key(key: const u8[:]) -> bool {
    var non_ascii = false;
    for i in key.len {
        let c = key[i];
        if c == 0 { return false; }
        if c >= 128 { non_ascii = true; }
    }
    return !non_ascii || text_utf8::valid(key);
}

inline fn push_u32_le(v: u64, out: u8[>..]&) {
    out.push(v as! u8);
    out.push((v >> 8) as! u8);
    out.push((v >> 16) as! u8);
    out.push((v >> 24) as! u8);
}

inline fn write_doc_start(out: u8[>..]&) -> i64 {
    let start = out.len;
    out.push(0); out.push(0); out.push(0); out.push(0);
    return start;
}

inline fn write_doc_end(start: i64, out: u8[>..]&) -> bool {
    if start < 0 || start + 4 > out.len { return false; }
    out.push(0);
    let total = out.len - start;
    if total > 2147483647 { return false; }
    out[start] = total as! u8;
    out[start + 1] = (total >> 8) as! u8;
    out[start + 2] = (total >> 16) as! u8;
    out[start + 3] = (total >> 24) as! u8;
    return true;
}

inline fn write_bool(key: const u8[:], value: bool, out: u8[>..]&) -> bool {
    if !valid_cstring_key(key) { return false; }
    out.push(8);
    out.append(key);
    out.push(0);
    out.push((if value { 1 } else { 0 }) as! u8);
    return true;
}

inline fn write_null(key: const u8[:], out: u8[>..]&) -> bool {
    if !valid_cstring_key(key) { return false; }
    out.push(10);
    out.append(key);
    out.push(0);
    return true;
}

inline fn write_int32(key: const u8[:], value: i64, out: u8[>..]&) -> bool {
    if !valid_cstring_key(key) || value < -2147483648 || value > 2147483647 { return false; }
    out.push(16);
    out.append(key);
    out.push(0);
    push_u32_le(value as u64, out);
    return true;
}

inline fn write_int64(key: const u8[:], value: i64, out: u8[>..]&) -> bool {
    if !valid_cstring_key(key) { return false; }
    out.push(18);
    out.append(key);
    out.push(0);
    let u = value as u64;
    push_u32_le(u, out);
    push_u32_le(u >> 32, out);
    return true;
}

inline fn write_string(key: const u8[:], value: const u8[:], out: u8[>..]&) -> bool {
    if !valid_cstring_key(key) || !text_utf8::valid(value) { return false; }
    out.push(2);
    out.append(key);
    out.push(0);
    push_u32_le((value.len + 1) as u64, out);
    out.append(value);
    out.push(0);
    return true;
}

recursive fn document(s: const u8[:], p: i64&, end: i64, depth: i64, limit: i64, parent: i64, array: bool, fields: Element[>..]&) -> i64 {
    if depth >= limit { return 5; }
    let n = length(s, p, end);
    if n == -1 || n > end - p { return 1; }
    if n < 5 { return 2; }
    let last = p + n - 1;
    p += 4;
    var index = 0;
    while p >= 0 && p < last && last < s.len {
        let t = s[p] as i64;
        p += 1;
        let key = p;
        let status = cstring(s, p, last);
        if status != 0 { return status; }
        if array && !index_key(s[key..p - 1], index) { p = key; return 6; }
        index += 1;
        let id = fields.len;
        fields.push(Element { kind: t, key: key, end_key: p - 1, start: p, stop: p, depth: depth, parent: parent, .. });
        if t == 3 || t == 4 {
            let rc = document(s, p, last, depth + 1, limit, id, t == 4, fields);
            if rc != 0 { return rc; }
        } else if t == 2 || t == 13 || t == 14 {
            let rc = string_value(s, p, last);
            if rc != 0 { return rc; }
            fields[id].start += 4;
        } else if t == 5 {
            let size = length(s, p, last);
            if size < 0 || size > last - p - 5 { return 2; }
            if s[p + 4] == 2 && (size < 4 || length(s, p + 5, last) != size - 4) { return 2; }
            fields[id].bits = s[p + 4];
            fields[id].start += 5;
            p += 5 + size;
        } else if t == 11 {
            for j in 2 {
                let rc = cstring(s, p, last);
                if rc != 0 { return rc; }
            }
        } else if t == 12 {
            let rc = string_value(s, p, last);
            if rc != 0 { return rc; }
            if last - p < 12 { return 1; }
            p += 12;
        } else if t == 15 {
            let size = length(s, p, last);
            if size < 14 || size > last - p { return 2; }
            let stop = p + size;
            p += 4;
            let rc = string_value(s, p, stop);
            if rc != 0 { return rc; }
            let err = document(s, p, stop, depth + 1, limit, id, false, fields);
            if err != 0 { return err; }
            if p != stop { return 2; }
        } else {
            var width = 0;
            if t == 1 || t == 9 || t == 17 || t == 18 { width = 8; }
            else if t == 16 { width = 4; }
            else if t == 19 { width = 16; }
            else if t == 7 { width = 12; }
            else if t == 8 { width = 1; }
            else if t != 6 && t != 10 && t != 127 && t != 255 { return 3; }
            if width > last - p { return 1; }
            if t == 8 && s[p] > 1 { return 7; }
            if width <= 8 { fields[id].bits = little(s, p, width); }
            p += width;
        }
        fields[id].stop = if t == 2 || t == 13 || t == 14 { p - 1 } else { p };
    }
    if s[last] != 0 { return 2; }
    p += 1;
    return 0;
}

fn read_document(s: const u8[:], limit: i64, out: Element[>..]&, offset: i64&) -> i64 {
    offset = 0;
    if limit > 128 { return 5; }
    let base = out.len;
    let rc = document(s, offset, s.len, 0, limit, -1, false, out);
    if rc != 0 {
        while out.len > base { out.pop(); }
        return rc;
    }
    if offset != s.len {
        while out.len > base { out.pop(); }
        return 2;
    }
    return 0;
}
