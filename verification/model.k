import std;
import codec_bson from "..";
fn law(index: i64, expected: bool, actual: bool, post: bool) {
    print(index, " ", if expected { 1 } else { 0 }, " ", if actual { 1 } else { 0 }, " ", if post { 1 } else { 0 });
}
fn main() {
    var k = 0;
    var src: u8[9] = [0, 0, 0, 0, 0, 120, 0, 0, 0];
    var out: codec_bson::Element[>..] = [];
    for length in 6..12 { for tag in [8, 10, 16, 40] { for value in 4 { for end in 2 {
        src[0] = length as u8; src[4] = tag as u8; src[7] = value as u8; src[8] = end as u8;
        out.clear(); var p = 0; let rc = codec_bson::read_document(src, 1, out, p);
        let valid = length == 9 && tag == 8 && value < 2 && end == 0;
        let ok = if valid { out.len == 1 && out[0].start == 7 && out[0].stop == 8 && out[0].bits == (value as u64) && p == 9 } else { out.len == 0 && p <= 9 };
        law(k, valid, rc == 0, ok); k += 1;
    } } } }
    var doc: u8[>..] = [];
    let st = codec_bson::write_doc_start(doc);
    let okw = codec_bson::write_int32("a", 42, doc) && codec_bson::write_bool("b", true, doc) && codec_bson::write_doc_end(st, doc);
    out.clear(); var p = 0;
    let rc = codec_bson::read_document(doc, 1, out, p);
    law(k, true, okw && rc == 0, out.len == 2 && out[0].bits == 42 && out[1].bits == 1);
}
