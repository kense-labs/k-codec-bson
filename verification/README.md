# 有限域契约验证

- 实现提交 `00b5725e73be6e289f64d245aad2953db92e9428`，工具 `k v0.4.1-65-gaa152f5 (runtime ad0b647c1a57)`
- [端到端程序](../tests/e2e.k) 通过。验证范围为依 https://bsonspec.org/spec.html 读取单条 BSON 文档，按先序返回键、父索引、类型、深度及值范围。支持数组、嵌套文档、代码作用域等类型的边界检查，检查数组键、文本编码和布尔值。最大深度 128，未执行代码、正则语义或 Decimal128 转换，保留重复键。
- [独立判据及枚举](model.k) 生成 192 个观察值，期望为真的有 2 个，为假的有 190 个。
- 输入边界为六种声明长度、四种类型、四种候选值和两种终止字节。另用 PyMongo 4.18.3 的整数、Unicode 和嵌套数组向量核对父节点、整数位值、逐前缀短读、空文档、错误数组键、深度与重放。
- 契约文件 SHA-256 为 `467b101168f755123062c5ea4206773ed48a5d27010b54a455c2d21fde9cb673`。

## 结果

```text
states: 383 generated, 192 distinct, 0 left on queue, depth 2
actions (times enabled): Done=191 Evaluate=191
VERDICT: PASS
states: 385 generated, 193 distinct, 0 left on queue, depth 2
actions (times enabled): Done=192 Evaluate=192
VERDICT: PASS
```

TLC 穷举前 N−1 和全部 N 个观察值。每个编号由 K 测试程序的循环确定。每行包含编号、独立预期、实际判定与后置条件。模型校验判定相符且后置条件成立。检查对象是实际 K 代码在有限域内的结果表，不覆盖未枚举输入、真实并发交错、编译器正确性或外部服务行为。

## 反例

在临时副本把 `t == 8 && s[p] > 1` 改为 `t == 8 && s[p] > 2` 后，第 100 号观察值出现反例。预期 0，实际 1，后置条件 0。模型中反转 Observed 判断也触发 ContractHolds 违规。原始源码未被更改。

## 复核

运行 `k run tests/e2e.k` 和 `k run verification/model.k`。正式复核使用 kense 主仓库的 [验证脚本](https://github.com/kense-labs/kense/blob/main/ecosystem/verify.py) 和 dmoka/skills 的 model-check-design 工具。
