# k-codec-bson

K0268 · 二进制文档 · **v0.2.0** · K `>=0.8.5` · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

依 https://bsonspec.org/spec.html 读取单条 BSON 文档，按先序返回键、父索引、类型、深度及值范围。支持数组、嵌套文档、代码作用域等类型的边界检查，检查数组键、文本编码和布尔值。最大深度 128，未执行代码、正则语义或 Decimal128 转换，保留重复键。

## 架构与安装

根门面 [`codec_bson.k`](codec_bson.k) 暴露公开类型与 API，核心实现隔离在 [`internal/`](internal/) 目录。

在消费项目运行以下命令安装并锁定兼容版本，随后在源码中 `import codec_bson;`：

```sh
k add kense-labs/k-codec-bson --version "^0.2.0"
k lock
k audit
```

## 本地验证与版本演进

[实现](codec_bson.k) · [端到端测试](tests/e2e.k) · [形式化验证与反例](verification/README.md) · [变更日志](CHANGELOG.md)

```sh
k task ci
# 或分步执行：
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
k publish --dry-run
```

验证域：六种声明长度、四种类型、四种候选值和两种终止字节。另用 PyMongo 4.18.3 的整数、Unicode 和嵌套数组向量核对父节点、整数位值、逐前缀短读、空文档、错误数组键、深度与重放。

[设计](DESIGN.md)、[接口草案](API.md)与[验收规划](ACCEPTANCE.md)保留立项约定；版本演进遵循 [SemVer 2.0.0](https://github.com/kense-labs/kense/blob/main/ecosystem/VERSIONING.md)。
