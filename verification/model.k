import std;
import codec_bson from "..";
fn law(index: i64, expected: bool, actual: bool, post: bool) {
    print(index, " ", if expected { 1 } else { 0 }, " ", if actual { 1 } else { 0 }, " ", if post { 1 } else { 0 });
}
fn main() {
    var k = 0;
    for length in 6..12 { for tag in [8, 10, 16, 40] { for value in 4 { for end in 2 {
        var src = str(""); src.push(length as u8); src.append("\x00\x00\x00"); src.push(tag as u8); src.append("x\x00"); src.push(value as u8); src.push(end as u8);
        var out: codec_bson::Element[>..] = []; var p = 0; let rc = codec_bson::read_document(src, 1, out, p);
        let valid = length == 9 && tag == 8 && value < 2 && end == 0;
        let ok = if valid { out.len == 1 && out[0].start == 7 && out[0].stop == 8 && out[0].bits == (value as u64) && p == 9 } else { out.len == 0 && p <= 9 };
        law(k, valid, rc == 0, ok); k += 1;
    } } } }
}
