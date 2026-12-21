import std;
import codec_bson from "..";
fn main() {
    // PyMongo 4.18.3 BSON.encode(dict(id=-300,title='茶',extra=[True,None,2**40]))
    let s = "\x3a\x00\x00\x00\x10\x69\x64\x00\xd4\xfe\xff\xff\x02\x74\x69\x74\x6c\x65\x00\x04\x00\x00\x00\xe8\x8c\xb6\x00\x04\x65\x78\x74\x72\x61\x00\x17\x00\x00\x00\x08\x30\x00\x01\x0a\x31\x00\x12\x32\x00\x00\x00\x00\x00\x00\x01\x00\x00\x00\x00"; var out: codec_bson::Element[>..] = []; var p = 0;
    assert(codec_bson::read_document("\x05\x00\x00\x00\x00", 1, out, p) == 0 && out.len == 0);
    assert(codec_bson::read_document(s, 2, out, p) == 0 && out.len == 6 && out[0].bits == 4294966996 && s[out[1].start..out[1].stop] == "茶" && out[3].parent == 2 && out[4].kind == 10 && out[5].bits == 1099511627776);
    for i in s.len { assert(codec_bson::read_document(s[0..i], 2, out, p) == 1 && p <= i && out.len == 6); }
    var bad = str(s); bad[39] = 49; assert(codec_bson::bson_diagnostic(codec_bson::read_document(bad, 2, out, p)) == "invalid array key" && p == 39);
    assert(codec_bson::read_document(s, 1, out, p) == 5 && out.len == 6);
    // Binary (type 5), code-with-scope (type 15), and 4-byte UTF-8 string (type 2)
    let ext = "\x2d\x00\x00\x00\x05a\x00\x02\x00\x00\x00\x00hi\x0fb\x00\x0f\x00\x00\x00\x02\x00\x00\x00x\x00\x05\x00\x00\x00\x00\x02c\x00\x05\x00\x00\x00\xf0\x9f\x98\x80\x00\x00";
    var eout:  codec_bson::Element[>..] = []; assert(codec_bson::read_document(ext, 3, eout, p) == 0 && eout.len == 3);
    var other: codec_bson::Element[>..] = []; assert(codec_bson::read_document(s, 2, other, p) == 0 && other[5].bits == out[5].bits);
    var doc: u8[>..] = [];
    let st = codec_bson::write_doc_start(doc);
    assert(codec_bson::write_int32("id", -300, doc));
    assert(codec_bson::write_string("title", "茶", doc));
    assert(codec_bson::write_bool("ok", true, doc));
    assert(codec_bson::write_null("nil", doc));
    assert(codec_bson::write_int64("big", 1099511627776, doc));
    assert(codec_bson::write_doc_end(st, doc));
    var dec: codec_bson::Element[>..] = [];
    assert(codec_bson::read_document(doc, 2, dec, p) == 0 && dec.len == 5);
    assert(dec[0].bits == 4294966996 && doc[dec[1].start..dec[1].stop] == "茶" && dec[2].bits == 1 && dec[3].kind == 10 && dec[4].bits == 1099511627776);
    print("E2E OK");
}
