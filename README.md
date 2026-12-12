# k-codec-bson

K0268 · 二进制文档 · **实验性实现** · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

依 https://bsonspec.org/spec.html 读取单条 BSON 文档，按先序返回键、父索引、类型、深度及值范围。支持数组、嵌套文档、代码作用域等类型的边界检查，检查数组键、文本编码和布尔值。最大深度 128，未执行代码、正则语义或 Decimal128 转换，保留重复键。

## 使用与验证

在消费项目运行 `k add kense-labs/k-codec-bson` 和 `k lock`，然后在源码中使用 `import codec_bson;`。

[实现](codec_bson.k) · [端到端示例](tests/e2e.k) · [验证记录与反例](verification/README.md)

~~~sh
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
~~~

六种声明长度、四种类型、四种候选值和两种终止字节。另用 PyMongo 4.18.3 的整数、Unicode 和嵌套数组向量核对父节点、整数位值、逐前缀短读、空文档、错误数组键、深度与重放。

[设计](DESIGN.md)、[接口草案](API.md)和[验收规划](ACCEPTANCE.md)保留立项时的约定。已验证边界以当前证据为准。
