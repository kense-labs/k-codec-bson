# 二进制文档接口草案

建议导入名为 `codec_bson`。以下为讨论用伪签名，未承诺 K ABI。

```text
read_document(s: const u8[:], limit: i64, out: Element[>..]&, offset: i64&) -> i64
write_doc_start(out: u8[>..]&) -> i64
write_doc_end(start: i64, out: u8[>..]&) -> bool
write_bool(key: const u8[:], value: bool, out: u8[>..]&) -> bool
write_null(key: const u8[:], out: u8[>..]&) -> bool
write_int32(key: const u8[:], value: i64, out: u8[>..]&) -> bool
write_int64(key: const u8[:], value: i64, out: u8[>..]&) -> bool
write_string(key: const u8[:], value: const u8[:], out: u8[>..]&) -> bool
bson_diagnostic(rc: i64) -> const u8[:]
```

| 契约 | 含义 |
| --- | --- |
| 输入 | 模式与二进制片段，首个夹具使用「为二进制文档构造最小有效模式与二进制片段，调用 read_document。对照组覆盖空记录、未知字段和多字节整数」 |
| 成功 | 返回类型值与偏移，可按[验收用例](ACCEPTANCE.md)复核 |
| 失败 | 保留错误分类和出错上下文。截断输入不得越界读取 |
| 生命周期 | 调用方持有输入。跨调用保存的数据须显式复制或转移所有权 |
