# role1-workflow 需求文档与任务计划

**版本**: v1.0  
**创建日期**: 2026-02-25  
**状态**: 进行中  
**作者**: OpenClaw User

---

## 一、需求背景

### 1.1 现状

本机已安装：
- **OpenClaw**: 支持 skill 扩展的 AI 代理框架
- **memU**: AI 记忆系统，提供 REST API 存储和检索记忆

### 1.2 痛点

1. **任务无追踪**: OpenClaw 执行的任务没有被系统化记录
2. **经验无沉淀**: 任务完成后，经验散落在会话中，无法复用
3. **技能触发不确定**: 现有 skill 依赖显式调用，无法保证关键能力始终生效

### 1.3 目标

构建一个**顶层工作流技能组**（role1-workflow），实现：
- 自动识别并记录任务
- 自动存储会话记忆
- 支持动态边界识别（从闲聊到任务的演化）
- 支持延迟触发（后知后觉补录任务）

---

## 二、核心需求

### 2.1 任务追踪（Task Tracker）

#### 2.1.1 任务记录

| 要求 | 说明 |
|------|------|
| 记录位置 | `/smpoo_code/aiUse/docs/task/list.md` |
| 记录格式 | Markdown 待办事项语法 `[ ]` / `[X]` |
| 任务描述 | 原文记录，不添加冗余描述 |
| 完成标记 | 任务完成后更新为 `[X]` |

#### 2.1.2 项目目录管理

| 要求 | 说明 |
|------|------|
| 触发条件 | 任务完成时 |
| 目录位置 | `/smpoo_code/aiUse/docs/task/<任务名称>/` |
| 目录内容 | 经验文档、说明文档、相关代码 |
| list.md 关联 | 在对应任务项末尾追加目录链接 |

#### 2.1.3 任务识别边界

**Layer 1: 快速排除（硬规则）**
- 纯问答："今天天气如何"、"Python 是什么"
- 闲聊："你好"、"谢谢"
- 元请求："你能做什么"
- 边界测试："测试"、"在吗"

**Layer 2: 评分分类（多维度）**
| 维度 | 高分特征 | 权重 |
|------|---------|------|
| 行动动词 | 创建、编写、部署、配置、分析、修复 | 30% |
| 交付物 | 文件、代码、报告、配置 | 30% |
| 时间跨度 | 需要多步骤/多轮对话 | 20% |
| 可追踪性 | 有明确的完成状态 | 10% |
| 委托性质 | "帮我做 X"、"去完成 Y" | 10% |

**阈值**:
- ≥ 70 分：自动触发
- 40-69 分：模糊地带（需确认）
- < 40 分：不触发

**Layer 3: 交互确认**
- 主动询问："这是一个需要追踪的任务吗？"（仅适用于用户交互会话的场合，若是 openclaw 独立完成，则自行识别）
- 模糊意图澄清

#### 2.1.4 动态边界支持

| 场景 | 行为 |
|------|------|
| 会话演化 | 从闲聊逐步进入任务 → 回顾前文补录 |
| 延迟触发 | 用户说"刚才那个任务记下来" → 检索 memU 补录 |
| 显式触发 | `/task` 命令 → 强制记录 |
| 回顾触发 | 会话结束 → 扫描未记录任务 |

---

### 2.2 记忆管理（Memory Keeper）

#### 2.2.1 自动存储

| 要求 | 说明 |
|------|------|
| 存储目标 | memU API (`http://127.0.0.1:8000`) |
| 存储内容 | 每轮对话摘要、任务意图分数 |
| 分类 | `conversations`, `tasks`, `context` |
| 标签 | 自动打标签（如 `question`, `task`, `code`） |

#### 2.2.2 记忆结构

```json
{
  "content": "用户询问如何部署 Python 应用",
  "category": "conversations",
  "tags": ["question", "deployment", "python"],
  "metadata": {
    "session_id": "xxx",
    "turn_number": 3,
    "task_intent_score": 0.2,
    "may_become_task": false
  }
}
```

#### 2.2.3 检索能力

- 按 session_id 检索完整会话
- 按 task_intent_score 筛选潜在任务
- 语义搜索关键词

---

### 2.3 元技能架构

#### 2.3.1 目录结构

```
/smpoo_code/aiUse/skills/role1-workflow/
├── index.ts                    # 元技能入口（路由分发）
├── config.json                 # 配置文件
├── README.md                   # 文档
└── sub-skills/
    ├── 01-task-tracker/
    │   ├── handler.ts          # 任务追踪逻辑
    │   ├── task-recognizer.ts  # 任务识别器（Layer 1/2/3）
    │   ├── list-manager.ts     # list.md 管理器
    │   └── config.json
    └── 02-memory-keeper/
        ├── handler.ts          # 记忆存储逻辑
        ├── memu-client.ts      # memU API 客户端
        └── config.json
```

#### 2.3.2 配置示例

```json
{
  "name": "role1-workflow",
  "version": "1.0.0",
  "subSkills": [
    {
      "id": "task-tracker",
      "path": "./sub-skills/01-task-tracker",
      "priority": 1,
      "alwaysRun": true
    },
    {
      "id": "memory-keeper",
      "path": "./sub-skills/02-memory-keeper",
      "priority": 2,
      "alwaysRun": true
    }
  ]
}
```

---

## 三、技术需求

### 3.1 开发环境

| 组件 | 版本 | 说明 |
|------|------|------|
| Node.js | 24.14.0 | 通过 mise 安装 |
| Python | 3.13.12 | memU 服务使用 |
| OpenClaw | 2026.2.23 | 主框架 |
| memU | v1.0 | 记忆系统 |

### 3.2 依赖

```json
{
  "dependencies": {
    "node-fetch": "^3.3.0"
  }
}
```

### 3.3 接口规范

#### memU API

| 端点 | 方法 | 说明 |
|------|------|------|
| `/api/health` | GET | 健康检查 |
| `/api/memories` | POST | 添加记忆 |
| `/api/memories/search?query=...` | GET | 搜索记忆 |
| `/api/memories/stats` | GET | 获取统计 |

---

## 四、任务计划

### 4.1 已完成任务

| ID | 任务 | 状态 | 完成日期 |
|----|------|------|----------|
| 1 | 创建目录结构和 list.md | ✅ | 2026-02-25 |
| 2 | 手动记录当前任务（不依赖 skill） | ✅ | 2026-02-25 |
| 3 | 创建 role1-workflow 元技能框架 | ✅ | 2026-02-25 |
| 4 | 实现 task-tracker 子技能框架 | ✅ | 2026-02-25 |
| 5 | 实现 memory-keeper 子技能框架 | ✅ | 2026-02-25 |
| 6 | 配置 memU 集成 | ✅ | 2026-02-25 |
| 7 | 编写需求文档和任务计划 | ✅ | 2026-02-25 |

### 4.2 待完成任务

| ID | 任务 | 优先级 | 预计工时 | 依赖 |
|----|------|--------|----------|------|
| 8 | 实现 task-tracker 完整逻辑（Layer 1/2/3） | P0 | 4h | - |
| 9 | 实现 list.md 读写管理器 | P0 | 2h | 8 |
| 10 | 实现项目目录自动创建 | P0 | 1h | 8 |
| 11 | 实现 memory-keeper 完整逻辑 | P0 | 3h | - |
| 12 | 实现 memU 客户端封装 | P0 | 1h | 11 |
| 13 | 实现延迟触发和会话回顾 | P1 | 3h | 8, 11 |
| 14 | 在 OpenClaw 中注册 skill | P0 | 0.5h | 8, 11 |
| 15 | 端到端测试 | P0 | 2h | 14 |
| 16 | 文档完善 | P2 | 1h | 15 |

### 4.3 里程碑

| 里程碑 | 包含任务 | 目标日期 |
|--------|----------|----------|
| M1: 核心功能 | 8, 9, 10, 11, 12 | 2026-02-25 |
| M2: 完整功能 | 13, 14, 15 | 2026-02-26 |
| M3: 文档发布 | 16 | 2026-02-26 |

---

## 五、验收标准

### 5.1 功能验收

- [ ] 用户说"帮我做 X"时，自动记录到 list.md
- [ ] 任务完成后，自动创建项目目录并更新状态
- [ ] 用户说"刚才那个任务记下来"时，能回顾补录
- [ ] 每轮对话自动存储到 memU
- [ ] 闲聊不触发任务记录

### 5.2 性能验收

- [ ] 任务识别延迟 < 500ms
- [ ] memU 存储延迟 < 200ms
- [ ] 不影响 OpenClaw 正常对话体验

### 5.3 质量验收

- [ ] 代码有完整注释
- [ ] 有 README 文档
- [ ] 有测试用例

---

## 六、风险与缓解

| 风险 | 影响 | 概率 | 缓解措施 |
|------|------|------|----------|
| OpenClaw skill API 变更 | 高 | 低 | 关注官方更新，保持兼容 |
| memU 服务不可用 | 中 | 低 | 本地降级存储 |
| 任务识别误判率高 | 中 | 中 | 初期宽松规则 + 人工调整 |
| 性能影响用户体验 | 低 | 低 | 异步处理，设置超时 |

---

## 七、未来扩展

### 7.1 可能的子技能

| 名称 | 功能 | 优先级 |
|------|------|--------|
| code-reviewer | 代码自动审查 | P2 |
| documentation-generator | 文档自动生成 | P2 |
| context-manager | 上下文管理 | P1 |
| log-analyzer | 日志分析 | P3 |

### 7.2 角色组扩展

| 角色组 | 用途 | 触发模式 |
|--------|------|----------|
| role1-workflow | 工作流管理 | always |
| role2-analysis | 分析工具 | on-demand |
| role3-creative | 创意辅助 | on-demand |

---

## 八、变更记录

| 版本 | 日期 | 变更内容 | 作者 |
|------|------|----------|------|
| v1.0 | 2026-02-25 | 初始版本 | OpenClaw User |

---

## 附录 A: 相关文件路径

```
/smpoo_code/
├── aiUse/
│   ├── docs/task/
│   │   ├── list.md                    # 任务列表
│   │   └── <任务名称>/                # 任务项目目录
│   ├── memery/
│   │   └── simple_memu_server.py      # memU 服务
│   └── skills/
│       └── role1-workflow/
│           ├── index.ts               # 元技能入口
│           ├── config.json            # 配置
│           └── sub-skills/
│               ├── 01-task-tracker/
│               └── 02-memory-keeper/
└── requestment/
    └── role_one.md                    # 本文档
```

---

## 附录 B: OpenClaw 配置示例

在 `~/.openclaw/openclaw.json` 中添加：

```json
{
  "skills": {
    "entries": {
      "role1-workflow": {
        "enabled": true,
        "path": "/smpoo_code/aiUse/skills/role1-workflow",
        "config": {
          "taskTracker": {
            "listPath": "/smpoo_code/aiUse/docs/task/list.md",
            "projectDir": "/smpoo_code/aiUse/docs/task/"
          },
          "memoryKeeper": {
            "memuEndpoint": "http://127.0.0.1:8000"
          }
        }
      }
    }
  }
}
```



## 附录 C: 以下是需求的原始讨论草稿

```plaintext
/smpoo_code/simple_memu_server.py

现在，系统有了 memU 作为 ai 的记忆框架，然后本机还安装了 openclaw，支持 skill，那么，我现在需要的一个效果是：
设定一个 openclaw 的工作规范：

它所接受的每个任务，都需要将任务原文，写入： /smpoo_code/aiUse/docs/task/list.md 文件中。任务项，采用 markdown 的待办事项的语法。写入时，用该语法的完成或未完成的格式来标记该任务。即 [ ] 或 [X], 任务描述为原文，如果任务已完成，那么，主动在 list.md 的同级路径，创建该任务的专项目录，存放经验或说明文档。但list.md 中的对应项结尾，就应该追加对应的专项目录名称。不要用冗余的描述污染 list.md 文档。
这个规范，是应该存入 memU，作为一项最高优先级的记忆，还是应该制作为一个 skill？
仅回复，暂时不要处理。

这是一个很好的架构设计问题。让我分析两种方案：

方案对比
存入 memU（作为记忆）
适合场景： 动态的、需要检索的经验性知识

此场景的问题：

记忆是被动检索的，OpenClaw 不一定每次任务都去查询记忆
无法保证强制执行该规范
记忆更适合存储"任务内容"本身，而非"如何处理任务的规则"
制作为 Skill
适合场景： 固定的、需要主动执行的能力

此场景的优势：

✅ 强制执行：每次任务都会经过 skill
✅ 结构化输出：可以精确控制 list.md 的格式
✅ 可组合：可以与其他 skill 协作
✅ 可测试：有明确的输入输出
建议：制作为 Skill
理由：

这是工作流规范，属于"能力"而非"经验"
需要主动写入文件，这是 skill 的典型职责
需要创建目录结构，属于文件系统操作能力
需要保证一致性，skill 可以封装逻辑确保格式统一
memU 的配合角色：

存储每个专项目录中的经验文档
存储任务执行过程中的上下文记忆
供未来类似任务检索参考
架构建议：

OpenClaw Agent
    │
    ├── TaskTracker Skill  ← 本规范（写入 list.md + 创建项目目录）
    │
    └── MemU Integration   ← 存储/检索任务经验
需要我开始实现这个 Skill 吗？

/smpoo_code/simple_memu_server.py

继续回复，暂时不要处理。
skill 是面向场景的，那么这个 skill 制作出来后，

适用哪些场景？
如何保证我的原始诉求中，涉及到的场景都能够触发这项 skill？
1. 适用场景分析
核心场景
场景	触发条件	Skill 行为
新任务到达	用户提出需要执行的任务	写入 list.md 为 [ ] 任务原文
任务进行中	任务有阶段性进展	可选：更新状态或创建子项
任务完成	任务明确完成	更新为 [X] + 创建项目目录 + 追加目录链接
任务取消	用户明确取消	更新为 [~] 或保持 [ ] 加删除线
边界场景
场景	问题	建议处理
闲聊/问答	“今天��气如何”	不触发 Skill
模糊请求	“帮我看看这个”	需要澄清后才触发
多任务混合	“做 A，然后 B，顺便查 C”	拆分为多个任务项
长对话中的任务	10 轮对话后提出的任务	需要识别任务边界
2. 如何保证触发
问题：OpenClaw 的 Skill 触发机制
OpenClaw 的 Skill 触发有两种方式：

显式调用：用户在消息中提及 skill 名称
隐式触发：基于消息内容自动匹配（需要配置）
保证触发的方案
方案 A：配置为前置 Hook（推荐）
在 agent 配置中，将此 skill 设为"always-run"前置处理器
优点： 100% 触发，不依赖内容识别
缺点： 闲聊也会写入（可通过内部逻辑过滤）

方案 B：使用消息钩子/拦截器
在 gateway 层拦截所有消息，先经过 TaskTracker 再进入 agent
优点： 集中管理，不依赖 skill 系统
缺点： 需要修改 openclaw 配置或代码

方案 C：Prompt 注入（最简单）
在 system prompt 中明确：
"你有一个 TaskTracker 技能，每次收到任务时必须调用它记录到 list.md"
优点： 无需改代码
缺点： 依赖模型遵循指令

方案 D：混合策略（最可靠）
1. Prompt 中声明规则
2. Skill 内部判断是否为"任务"（非闲聊）
3. 配置为默认加载的 skill
我的建议
触发策略
触发条件:
  - 消息包含明确的"行动意图"（动词 + 目标）
  - 不是纯问答/闲聊
  - 用户没有明确说"不要记录"

过滤规则:
  跳过：问候、问答、讨论、确认
  记录：创建、修改、删除、分析、编写、运行、检查
实现建议
将 Skill 设为默认加载（在 openclaw.json 的 skills 配置中）
在 system prompt 中添加规则（让 agent 主动调用）
Skill 内部做任务识别（避免闲聊污染）
需要我开始实现这个 Skill 吗？还是继续讨论设计细节？

/smpoo_code/simple_memu_server.py

继续回复，暂不处理。
我倾向于： 永久性，固话的方案 A。
但是，我需要它能够自动的识别边界，例如，今天天气如何？这种不触发，又比如，帮我写一段代码，完成 xxx，这种临时性，辅导性的也不应该触发。
我真正希望触发的场景，是类似于，但不限于完成一项交办的任务，而该任务不属于边界场景之外。
但是我现在无法很好的定位和描述这个边界。怎么办？

这是一个经典的意图分类边界问题。你无法一次性完美定义，因为"任务"本身是一个模糊概念。

解决方案：分层过滤 + 可演进设计
架构设计
用户消息 → [过滤器 Layer 1] → [分类器 Layer 2] → [确认层 Layer 3] → 触发/跳过
              ↓                  ↓                  ↓
          明确排除           任务评分           模糊确认
Layer 1: 明确排除规则（白名单）
绝对不触发的场景（硬规则）：

类型	示例	规则
纯问答	“今天天气如何”、“Python 是什么”	疑问句 + 无行动意图
闲聊	“你好”、“谢谢”	问候/感谢用语
元请求	“你能做什么”、“列出技能”	询问能力本身
边界测试	“测试”、“在吗”	无实质内容
Layer 2: 任务评分系统（核心）
评分维度（满足越多越可能是任务）：

维度	高分特征	低分特征
行动动词	创建、编写、部署、配置、分析、修复	看看、了解、问问
交付物	文件、代码、报告、配置	答案、解释、建议
时间跨度	需要多步骤/多轮对话	单轮可完成
可追踪性	有明确的完成状态	无明确完成标准
委托性质	“帮我做 X”、“去完成 Y”	“我想知道 X”
评分阈值：

≥ 70 分：自动触发
40-69 分：模糊地带（→ Layer 3）
< 40 分：不触发
Layer 3: 模糊确认策略
对于边界情况，有两种处理方式：

选项 A：主动询问（推荐初期使用）
Agent: "我理解您希望我 [任务描述]。
       这是一个需要追踪的任务吗？
       - 是：我将记录到任务列表
       - 否：我直接帮您处理"
选项 B：静默记录 + 事后确认
Agent: 先记录为 [ ]，完成任务后问：
       "任务已完成，需要保留到项目目录吗？"
可演进设计：让边界自己浮现
关键：不要试图一次性定义完美规则

第 1 阶段：宽松规则 + 人工标记
  ↓ 收集 100 条样本
第 2 阶段：分析误判案例 → 调整规则
  ↓ 收集 500 条样本
第 3 阶段：引入简单 ML 分类器（可选）
实现建议：

在 list.md 中增加一列 | 类型 |，初期人工或自动标注
定期回顾误判案例
根据实际使用情况调整阈值
示例：你的两个边界案例
输入	评分	决策
“今天天气如何？”	行动动词 0 + 交付物 0 + 时间跨度 0 = 0 分	❌ 不触发
“帮我写一段代码，完成 xxx”	行动动词 30 + 交付物 30 + 时间跨度 20 = 80 分	✅ 触发
“完成一项交办的任务”	行动动词 30 + 交付物 20 + 委托性质 40 = 90 分	✅ 触发
我的建议
初期策略（前 2 周）
宽松规则：宁可多记，不要漏记
在 list.md 末尾增加备注列：| 自动/手动 |
每周回顾：手动调整误判项，总结规律
成熟策略
基于积累的数据优化评分规则
可选：训练一个简单的文本分类器
支持用户命令：/task 强制触发，/notask 强制跳过
需要我按照这个设计开始实现 Skill 吗？还是继续讨论某个具体环节？

/smpoo_code/simple_memu_server.py

继续回答。暂不处理。
技能边界，还应该具有动态性。
例如：
原始话题发起的时候，可能就是处于边界之外的。
但是随着会话的加深，可能就逐步进入边界了。
那么既然有 menU 的存在，我希望这个 skill 能够很好的应用 memU 的能力，当后知后觉的需要触发这个技能，或者用户在延后显示提出应用技能的时候。openclaw 能够在这项 skill 的加持下，完整的回顾前面的会话，并触发 skill。

这是一个非常深刻的洞察！任务边界是动态演化的，不是静态判定的。

让我重新设计这个 Skill 的架构：

动态边界模型
核心思想
会话不是"是否触发 skill"的二元判断
而是"任务浓度"的连续谱系
会话生命周期中的触发点
时间线 →
│
├─ T0: 用户"随便问问" → 不触发
├─ T1: 用户深入追问 → 仍不触发
├─ T2: 用户说"那帮我做一个吧" → 触发点！
│   └─ Skill 需要：回顾 T0-T2 的全部上下文
│                  提取任务全貌
│                  补录到 list.md
├─ T3: 执行任务中...
└─ T4: 用户说"刚才那个需求其实是要 XXX" → 更新任务
Skill 架构设计（集成 memU）
能力矩阵
能力	实现方式	触发条件
实时识别	Layer 1/2/3 过滤器	每条新消息
延迟触发	检索 memU 中的会话历史	用户明确说"刚才那个…"
任务补录	回顾完整会话 → 提取任务	触发延迟触发时
状态同步	比对 memU 记忆与 list.md	定期/会话结束时
关键设计：memU 的双层存储
memU 存储结构：

┌─────────────────────────────────────────┐
│ Layer 1: 会话片段记忆（自动）            │
│ - 每轮对话的摘要                         │
│ - 标记是否有"任务意图"                   │
│ - tags: ["question", "task", "feedback"]│
└─────────────────────────────────────────┘
              ↓ 检索
┌─────────────────────────────────────────┐
│ Layer 2: 任务记忆（Skill 创建）          │
│ - 正式任务记录                           │
│ - 关联 list.md 中的条目 ID               │
│ - 状态：pending/doing/done              │
└─────────────────────────────────────────┘
触发机制升级
触发类型
类型	触发词/条件	行为
即时触发	“帮我做 X”、“去完成 Y”	直接记录
延迟触发	“刚才那个任务…”、“把前面的需求记下来”	检索 memU → 补录
显式触发	/task、记录任务	强制触发
回顾触发	会话结束时自动检查	扫描 memU 中未记录的任务片段
延迟触发的实现逻辑
def handle_delayed_trigger(session_history):
    """
    用户说"把刚才的任务记下来"时的处理
    """
    # 1. 从 memU 检索当前会话的所有记忆
    memories = memu.search(session_id=current_session, 
                           limit=50)
    
    # 2. 提取有任务意图的片段
    task_fragments = [m for m in memories 
                      if m.tags.contains("task_intent")]
    
    # 3. 如果没有预标记，用 LLM 回顾提取
    if not task_fragments:
        task_fragments = llm.extract_tasks(session_history)
    
    # 4. 合并为完整任务，写入 list.md
    task_description = synthesize(task_fragments)
    write_to_list_md(task_description, status="pending")
    
    # 5. 在 memU 中创建任务记忆关联
    memu.create_task_record(
        description=task_description,
        list_md_line=line_number,
        status="pending"
    )
memU 记忆标记策略
在每轮对话时自动存储：

{
  "content": "用户询问如何部署 Python 应用",
  "category": "conversations",
  "tags": ["question", "deployment", "python"],
  "metadata": {
    "session_id": "xxx",
    "turn_number": 3,
    "task_intent_score": 0.2,  // 任务意图分数
    "may_become_task": false   // 可能演化为任务吗
  }
}
当用户说"帮我部署一个应用"时：

更新前几轮记忆的 task_intent_score
标记 may_become_task: true
这样延迟触发时可以快速定位
完整场景示例
场景：从闲聊到任务
用户：Python 的虚拟环境怎么用？
Agent: [解释 venv]
→ memU 记录：{tags: ["question"], task_score: 0.1}

用户：那生产环境怎么管理依赖？
Agent: [解释 requirements.txt]
→ memU 记录：{tags: ["question", "production"], task_score: 0.3}

用户：我们公司正好要部署一个应用，帮我设计一个方案
Agent: [检测到任务！task_score: 0.8]
→ 触发 Skill
→ 回顾前两轮对话，理解上下文
→ 写入 list.md: "[ ] 设计 Python 应用部署方案（上下文：虚拟环境 + 依赖管理）"
→ 创建项目目录 /smpoo_code/aiUse/docs/task/部署方案/
配置建议
openclaw.json 配置
{
  "skills": {
    "TaskTracker": {
      "enabled": true,
      "autoTrigger": true,
      "memuIntegration": {
        "enabled": true,
        "retrospectiveTrigger": true,
        "sessionReviewThreshold": 0.6
      }
    }
  }
}
关键优势
不错过延后明确的任务：用户说"刚才那个帮我记下来"时可以回溯
理解任务演化过程：从模糊到清晰的全过程都被记录
memU 价值最大化：不是被动存储，而是主动参与任务识别
用户无感知：不需要学习复杂命令，自然对话即可
这个设计是否符合你的预期？需要我调整哪个部分，或者开始实现吗？

/smpoo_code/simple_memu_server.py

继续回复，暂不处理。
你提到： Layer 1/2/3 过滤器，这个 1，2，3代表什么，是硬编码的会话次数吗？
另外，这个技能如何命名？是否可以自定义？

Layer 1/2/3 的含义
不是会话次数，而是过滤器的三个处理阶段（类似流水线）：

用户消息
   │
   ▼
┌─────────────────────────────────────┐
│ Layer 1: 快速排除层 (Fast Reject)   │  ← 第 1 道过滤
│ - 硬规则匹配                         │
│ - 正则/关键词                        │
│ - 计算成本：极低                     │
│ - 输出：排除 / 进入下一层            │
└─────────────────────────────────────┘
   │ (通过)
   ▼
┌─────────────────────────────────────┐
│ Layer 2: 评分分类层 (Scoring)       │  ← 第 2 道过滤
│ - 多维度打分                         │
│ - 阈值判定                           │
│ - 计算成本：中                       │
│ - 输出：触发 / 不触发 / 需确认       │
└─────────────────────────────────────┘
   │ (需确认)
   ▼
┌─────────────────────────────────────┐
│ Layer 3: 交互确认层 (Confirmation)  │  ← 第 3 道过滤
│ - 主动询问用户                       │
│ - 模糊意图澄清                       │
│ - 计算成本：高（多轮对话）           │
│ - 输出：触发 / 不触发                │
└─────────────────────────────────────┘
类比理解
Layer 1 = 保安 → 看门，明显不是访客的直接拦下
Layer 2 = 前台 → 登记，询问来访目的，打分判断
Layer 3 = 经理 → 面谈，模糊情况亲自确认
技能命名
命名建议
名称	含义	推荐度
task-tracker	任务追踪器	⭐⭐⭐⭐⭐ 直观
task-registry	任务登记处	⭐⭐⭐⭐ 正式
work-log	工作日志	⭐⭐⭐ 偏记录
mission-control	任务控制	⭐⭐⭐ 偏重管理
action-tracker	行动追踪	⭐⭐⭐⭐ 强调执行
我的推荐：task-tracker
理由：

清晰表达核心功能（追踪任务）
符合 OpenClaw skill 命名惯例（小写 + 连字符）
易于口头提及：“任务被 task-tracker 记录了”
自定义配置
可以自定义，建议在 skill 配置中支持：

{
  "skills": {
    "task-tracker": {
      "enabled": true,
      "displayName": "任务追踪",
      "config": {
        "listPath": "/smpoo_code/aiUse/docs/task/list.md",
        "projectDir": "/smpoo_code/aiUse/docs/task/",
        "triggerMode": "dynamic",
        "memuIntegration": true
      }
    }
  }
}
用户别名（可选高级功能）
支持用户设置触发别名：

{
  "aliases": ["任务", "记下来", "/t", "track"]
}
这样用户说"把这个任务记下来"时，即使没说 skill 名称也能触发。

需要我继续讨论设计细节，还是开始实现 task-tracker skill？

/smpoo_code/simple_memu_server.py

继续回复，暂不处理。
从 skill 命名和架构设计上，我希望兼顾以下诉求。
即，未来可能还会有其他的 top 1 的 skill，面临当前这种无论如何都要顶级调用的。
那么多了以后，不仅不方便记忆，也不方便输入。
是否可以命名一个 skill 组，例如就叫 role1，组内存在多个顶级技能，未来还可以扩展更多的加入到该组？

这是一个非常好的架构思考！用"角色组"来管理顶级技能。

方案设计
核心概念
role1 (技能组/角色)
├── task-tracker      ← 任务追踪
├── memory-keeper     ← 记忆管理
├── code-reviewer     ← 代码审查
└── ...               ← 未来扩展
实现方案
方案 A：元技能（Meta-Skill）模式 ⭐ 推荐
设计思想： 一个 skill 作为"容器"，内部编排多个子技能

role1/
├── index.ts          # 元技能入口（路由分发）
├── task-tracker/     # 子技能
│   ├── handler.ts
│   └── config.json
├── memory-keeper/    # 子技能
│   ├── handler.ts
│   └── config.json
└── config.json       # 组配置
index.ts 伪代码：

// role1/index.ts
export async function handleMessage(message, context) {
  // 1. 加载所有子技能
  const skills = await loadSubSkills(__dirname);
  
  // 2. 每个子技能独立判断是否触发
  for (const skill of skills) {
    if (skill.shouldTrigger(message, context)) {
      await skill.execute(message, context);
    }
  }
  
  // 3. 返回聚合结果
  return aggregateResults(skills);
}
优点：

✅ OpenClaw 只看到 1 个 skill（role1）
✅ 子技能热插拔，无需改主配置
✅ 子技能可独立测试
✅ 支持子技能间通信
方案 B：配置文件分组
设计思想： 在 openclaw.json 中定义技能组

{
  "skills": {
    "groups": {
      "role1": {
        "description": "顶级工作流技能组",
        "triggerMode": "always",
        "members": [
          "task-tracker",
          "memory-keeper",
          "code-reviewer"
        ]
      }
    },
    "entries": {
      "task-tracker": { "enabled": true },
      "memory-keeper": { "enabled": true },
      "code-reviewer": { "enabled": true }
    }
  }
}
优点： 配置清晰，易于理解
缺点： 需要 OpenClaw 支持 groups 语法

方案 C：命名空间模式
设计思想： 用命名约定实现逻辑分组

skills/
├── role1.task-tracker/
├── role1.memory-keeper/
├── role2.chat-enhancer/
└── role2.context-manager/
配置：

{
  "skills": {
    "entries": {
      "role1.*": { "triggerMode": "always" },
      "role2.*": { "triggerMode": "on-demand" }
    }
  }
}
优点： 简单，无需改 OpenClaw 代码
缺点： 通配符支持需验证

我的推荐：方案 A（元技能）+ 方案 C（命名空间）结合
/smpoo_code/aiUse/skills/
├── role1-workflow/           ← 元技能（OpenClaw 注册这个）
│   ├── index.ts              ← 路由分发
│   ├── config.json
│   │
│   ├── sub-skills/
│   │   ├── 01-task-tracker/
│   │   ├── 02-memory-keeper/
│   │   └── 03-code-reviewer/
│   │
│   └── README.md
│
└── role2-analysis/           ← 未来另一个角色组
    ├── index.ts
    └── sub-skills/
        ├── 01-log-analyzer/
        └── 02-performance-profiler/
config.json 示例：

{
  "name": "role1-workflow",
  "version": "1.0.0",
  "description": "顶级工作流技能组 - 始终触发",
  "subSkills": [
    {
      "id": "task-tracker",
      "path": "./sub-skills/01-task-tracker",
      "priority": 1,
      "alwaysRun": true
    },
    {
      "id": "memory-keeper",
      "path": "./sub-skills/02-memory-keeper",
      "priority": 2,
      "alwaysRun": true
    }
  ]
}
扩展性设计
未来添加新技能
只需在 role1-workflow/sub-skills/ 下添加新目录：

mkdir -p sub-skills/04-documentation-generator
在 config.json 中注册：

{
  "id": "documentation-generator",
  "path": "./sub-skills/04-documentation-generator",
  "priority": 4,
  "alwaysRun": false
}
无需修改 OpenClaw 主配置。

触发优先级设计
优先级数字越小越先执行：

priority: 1  →  task-tracker    (先记录任务)
priority: 2  →  memory-keeper   (再存储记忆)
priority: 3  →  code-reviewer   (如有代码则审查)
这个设计是否满足你的需求？需要我调整哪个部分，或者开始实现 role1-workflow 元技能框架？

/smpoo_code/simple_memu_server.py

采用“方案 A（元技能）+ 方案 C（命名空间）结合” 的方案，开始实现。
而且，本次实现，你也需要主动，不依靠该 skill 的方式（因为 skill 还未存在），去实现同样的效果，即任务记录。


暂停该任务，将任务写成一份完整的需求文档，和任务计划（共存在同一份文件），保存在 /smpoo_code/requestment/role_one.md 中

Execute
⎿
Create requestment directory
IN
mkdir -p /smpoo_code/requestment

OUT
(empty)
Edit

role_one.md
⎿
+358 lines
Edit

list.md
⎿
+1 lines
需求文档已创建完成：/smpoo_code/requestment/role_one.md

文档包含：

需求背景与目标
核心功能需求（Task Tracker + Memory Keeper）
任务识别边界设计（Layer 1/2/3）
动态边界支持（延迟触发、会话回顾）
技术需求与接口规范
任务计划（已完成 7 项，待完成 9 项）
验收标准
风险与缓解
未来扩展方向
同时更新了 list.md：

标记框架实现任务为 [X] 已完成
添加文档编写任务
需要我继续实现剩余功能吗？

Updated Plan
创建目录结构和 list.md 文件
手动记录当前任务到 list.md（不依赖 skill）
创建 role1-workflow 元技能框架
实现 task-tracker 子技能
实现 memory-keeper 子技能
配置 memU 集成
编写需求文档和任务计划
测试和验证
```
