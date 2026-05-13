# Phase 3-5：综合 + 对比矩阵 + 报告 + Audio Overview

## Phase 3：结构化对比矩阵

基于 Phase 2 的发现，构建对比表格：

```markdown
| 方案 | 维度1 | 维度2 | 维度3 | 维度4 | 综合得分 |
|------|-------|-------|-------|-------|----------|
| A    | 4 ✓   | 3     | 5 ✓   | 2     | 3.5      |
| B    | 3     | 5 ✓   | 3     | 4 ✓   | 3.75     |
| C    | 2     | 4     | 4     | 5 ✓   | 3.75     |
```

规则：
- ✓ = 该维度最优（可并列）
- ? = 数据不足，不填空分
- 评分 1-5，说明打分依据（一句话）
- 每格标注关键来源

Phase 2 结束后启动综合 Agent，读取 A+B+X（默认）或 A+B+C（cursor-agent 不可用 fallback）的独立发现，构建合并矩阵，并标注三方分歧点。

---

## Phase 4：冲突分析（ACH-lite）

标出来源之间的重要分歧，逐一处理：

1. **找出分歧**：哪些结论在来源之间相互矛盾？
2. **寻找反证**：对当前看起来最优的方案，主动搜索 "X problems" / "X failed"
3. **置信度评级**：
   - **高**：≥3 个独立权威来源一致
   - **中**：2 个来源，或 1 个权威来源但有异议
   - **低**：单一来源，或存在明显反证

---

## Phase 5：建议输出

按以下模板输出最终结果：

```markdown
## 研究问题
[标准化的问题陈述]

## 评估维度
[列出 Phase 1 确定的维度及权重]

## 方案对比

| 方案 | 维度1 | 维度2 | 维度3 | 综合 |
|------|-------|-------|-------|------|
| ...  |       |       |       |      |

> ✓ 该维度最优　? 数据不足

## 主要来源
- [来源名称](url) — 置信度：高/中/低，支持方案X
- （每个关键结论至少 2 条来源）

## 推荐

**结论**：[一句话]

**理由**：[为什么这个方案赢了，接受了哪些权衡]

**适用条件**：[在什么场景下这个建议最有效；什么情况下需要重新评估]

**置信度**：[高/中高/中/低]（基于 N 个来源）

## 待验证风险
- [ ] [具体不确定点 + 如何验证]
- [ ] ...

## 调研 Metadata

- **Phase 6 异构终审 verdict**: <Concur / Refine / Dissent>
- **辩论收敛**: <Concur 直通 / 自动收敛 Round N / 人类裁决终止 Round 3+>
- **人类介入**: <无 / 用户裁决 K 条>
- **Audio**: <path 或 skipped 原因>

#### Phase 6 辩论历史（仅 Refine / Dissent 时；只放 metadata，不进正文推荐区）

##### Round 1：主 agent 判断矩阵
| 建议 | 立场 | 论据 / 证据 |
|---|---|---|
| <reviewer 建议简述> | accept \| partial \| defer \| refute（refute 必附 `reason: unsupported \| contradicted`） | 一句话；contradicted 必附 URL |

##### Round 2（如有未 accept 的建议）：cursor-agent rebuttal + 主 agent 二轮判断
| 建议 | cursor-agent 反驳要点 | 主 agent 立场（维持 / 让步） | 论据 |
|---|---|---|---|

##### Round 3（如 Round 2 后仍有分歧）：cursor-agent 二次 rebuttal + 主 agent 三轮判断
| 建议 | cursor-agent 二次反驳 | 主 agent 立场 | 论据 |
|---|---|---|---|

##### 人类裁决（仅 Round 3 后仍有分歧时）
| 建议 | 主 agent 最终立场 | cursor-agent 最终立场 | 用户裁决 | 用户备注 |
|---|---|---|---|---|
```

---

## Audio Overview（Phase 5 报告完成后自动跑）

> Gemini Deep Research Max 招牌 UX 启发。报告写完后自动生成 audio narration，方便通勤 / 跨设备消费。

**触发**：Phase 5 报告 markdown 写完，**Phase 6 终审之前** 不强制（终审可能改报告）。建议在 Phase 6 finalize 之后跑——也可以在 Phase 5 完成后先跑一版预览。

**执行**：

1. **主脚本**：`bash ${CLAUDE_CONFIG_DIR:-$HOME/.claude}/skills/survey/generate-audio.sh <report-path.md>`
   - 输出 `<report-path.md>.audio.aiff`
   - 跨平台检测（uname + command -v say）；非 macOS 直接 skipped
   - 默认不指定 voice（系统默认）+ rate 170 WPM；env var `SURVEY_AUDIO_VOICE` / `SURVEY_AUDIO_RATE` 可 override

2. **可选 fallback**：`bash ${CLAUDE_CONFIG_DIR:-$HOME/.claude}/skills/survey/generate-audio-openai.sh <report-path.md>`
   - 仅当 `OPENAI_API_KEY` 环境变量存在时启用
   - 主 agent 调度逻辑：先试 generate-audio.sh；非 macOS 且 `$OPENAI_API_KEY` 存在 → 试 generate-audio-openai.sh；都不成 → metadata 标 skipped

3. **降级矩阵**：

   | 平台 / 状态 | 行为 | metadata 标注 |
   |---|---|---|
   | macOS + `say` 可用 | generate-audio.sh 跑通 | `Audio: <path>` |
   | macOS + `say` 不可用（极少） | 试 OpenAI TTS（如 key 存在）；否则 skipped | `Audio generation: skipped (say unavailable)` |
   | Linux/Windows + `OPENAI_API_KEY` 存在 | generate-audio-openai.sh 跑通 | `Audio: <path>` |
   | Linux/Windows + 无 key | skipped | `Audio generation: skipped (no TTS backend on <platform>)` |
   | say / OpenAI 报错 | skipped + log reason | `Audio generation: failed (<reason>)` |

4. **narration 内容**：从报告抽 §一执行摘要 + §推荐相关段 + §结论段（不全文朗读，避免 30+ 分钟超长音频）；strip markdown 格式后 TTS

**绝不**因 Audio 生成失败让主流程失败——只记 metadata 跳过。
