# role1-workflow 深度解读与问题分析

## 一、项目定位

这是为 **OpenClaw**（AI 助手框架）开发的顶级工作流插件。设计理念：作为 AI 对话的中间层，拦截每一条用户消息，在 AI 回答之前/之后默默完成两件事——追踪任务和存储记忆。

用户跟 AI 聊天，这个插件在后台自动判断用户是不是在交代一个任务，如果是就记到 `list.md` 里；同时把每轮对话都存到 memU 记忆服务里，方便日后检索。

## 二、架构设计分析

### 2.1 插件式架构

```
OpenClaw 框架
  └── role1-workflow（元技能 - 路由器）
        ├── 01-task-tracker（子技能 - 优先级 1）
        └── 02-memory-keeper（子技能 - 优先级 2）
```

设计了一套子技能编排机制：
- `config.json` 声明子技能列表，每个有 `priority` 和 `alwaysRun` 属性
- `index.ts` 作为路由器，按优先级排序后依次调用
- 每个子技能暴露统一接口：`handleMessage()` + `shouldTrigger()`

架构的好处是**可扩展**——README 中规划了 `03-code-reviewer`、`04-documentation-generator` 等未来子技能，加一个只需要建目录、实现接口、在 config 中注册。

**设计问题**：`alwaysRun: true` 时直接跳过 `shouldTrigger()`，而两个子技能都是 `alwaysRun: true`，同时 `shouldTrigger()` 也都 `return true`——触发机制目前是冗余的，没有实际生效的场景。

### 2.2 消息处理流

```
用户发消息
  │
  ▼
index.ts (路由器)
  │
  ├──▶ task-tracker/handler.ts
  │     │
  │     ├── 显式命令？（/task、/记录任务）──▶ 直接记录
  │     ├── 延迟触发？（刚才那个任务记下来）──▶ 回溯历史
  │     ├── 确认回复？（上下文有 pendingConfirmation）──▶ 确认/取消
  │     ├── 完成检测？（完成了、搞定了）──▶ 标记完成 + 建目录
  │     └── 常规识别 ──▶ Layer1 排除 → Layer2 评分 → Layer3 确认
  │                        │
  │                        ├── ≥70 分：自动记录
  │                        ├── 40-69 分：问用户要记录吗？
  │                        └── <40 分：跳过
  │
  └──▶ memory-keeper/handler.ts
        │
        ├── memU 健康检查
        ├── 自动打标签（question/task/code/deployment/bug/feature/documentation）
        ├── 自动分类（tasks/conversations/context）
        ├── 计算任务意图分数
        └── POST 到 memU API 存储
```

## 三、核心模块逐个拆解

### 3.1 TaskRecognizer（任务识别引擎）

三层漏斗式意图识别系统：

**Layer 1 - 硬规则快速排除**：

| 排除类型 | 示例 | 条件 |
|---------|------|------|
| 纯问答 | 今天天气如何、Python 是什么 | 无行动动词时排除 |
| 闲聊 | 你好、谢谢 | 完全匹配时排除 |
| 元请求 | 你能做什么 | 包含即排除 |
| 边界测试 | 测试、在吗 | 完全匹配时排除 |
| 纯问句 | 包含 ?/？ | 无行动动词和交付物时排除 |

**Layer 2 - 五维度加权评分**：

| 维度 | 权重 | 关键词示例 | 设计意图 |
|------|------|-----------|---------|
| 行动动词 | 30% | 创建、编写、部署、修复 | 有没有动手做的意图 |
| 交付物 | 30% | 文件、代码、报告、脚本 | 做完后有没有产出物 |
| 时间跨度 | 20% | 基于对话轮次 >2 判断 | 是不是需要多步骤的事 |
| 可追踪性 | 10% | 完成后、截止、deadline | 能不能判断做完了没 |
| 委托性质 | 10% | 帮我、请帮我、去完成 | 是不是在交代别人做 |

**Layer 3 - 交互确认**：
分数落在 40-70 的灰色地带时，返回确认消息让用户决定。通过 `context.config.pendingConfirmation` 状态机实现跨轮次的确认/取消流程。

### 3.2 ListManager（任务列表管理）

操作 Markdown 格式的 `list.md` 文件：

```markdown
# 任务列表

- [ ] 帮我创建 Python 脚本
- [X] 部署 Nginx 配置 → [部署-nginx-配置](./部署-nginx-配置/)
```

任务完成时的行为：
1. `- [ ]` 改为 `- [X]`
2. 自动创建项目目录（用任务描述做目录名，限 50 字符，特殊字符替换为 `-`）
3. 在目录下生成 `README.md`（任务描述 + 完成时间）和 `EXPERIENCE.md`（经验总结模板）
4. 在 list.md 的该行追加目录链接

### 3.3 MemuClient（memU 客户端）

HTTP 封装层，调用 `localhost:8000` 的 REST API：

| 方法 | 端点 | 用途 |
|------|------|------|
| `healthCheck()` | `GET /api/health` | 检查服务存活 |
| `addMemory()` | `POST /api/memories` | 存储一条记忆 |
| `searchMemories()` | `GET /api/memories/search?query=` | 搜索记忆 |
| `getStats()` | `GET /api/memories/stats` | 获取统计信息 |

### 3.4 memory-keeper 标签系统

```
消息内容 → 模式匹配 → 打标签 → 决定分类
                         │
                         ├── 含 task/feature/bug → 分类为 tasks
                         ├── 含 question         → 分类为 conversations
                         ├── 含 code/deployment  → 分类为 context
                         └── 其他               → 默认 conversations
```

### 3.5 task-tracker.js（独立 CLI 工具）

task-tracker 子技能的独立命令行版本，可以脱离 OpenClaw 单独使用：

```bash
node task-tracker.js 帮我创建一个 Python 脚本   # 自动识别+记录
node task-tracker.js --status                     # 查看任务列表
node task-tracker.js --complete 任务描述          # 标记完成
```

### 3.6 init.js（初始化脚本）

检查清单式的初始化工具（CommonJS 格式，可直接 `node init.js` 运行）：
1. 检查所有必要文件是否存在
2. 创建 `list.md`（如果不存在）
3. 检查 memU 服务状态（`systemctl status memu`）
4. 检查 OpenClaw 配置中是否注册了此插件

## 四、外部依赖关系图

```
                    ┌─────────────────────┐
                    │   OpenClaw 框架      │
                    │  (~/.openclaw/       │
                    │   openclaw.json)     │
                    └──────────┬──────────┘
                               │ 加载插件
                               ▼
                    ┌─────────────────────┐
                    │  role1-workflow      │
                    │  (index.ts)         │
                    └───┬─────────────┬───┘
                        │             │
            ┌───────────▼──┐    ┌────▼────────────┐
            │ task-tracker │    │ memory-keeper    │
            └───────┬──────┘    └────┬────────────┘
                    │                │
        ┌───────────▼──┐    ┌───────▼─────────┐
        │  list.md     │    │  memU 服务       │
        │  (文件系统)   │    │  (localhost:8000)│
        └──────────────┘    └─────────────────┘
```

## 五、问题汇总

### 🔴 阻塞级问题（无法运行）

| # | 问题 | 详情 |
|---|------|------|
| 1 | TypeScript 项目缺少构建依赖 | `package.json` 中没有 `typescript`、`@types/node` 等 devDependencies，没有 `build` 脚本，无法编译 |
| 2 | `task-tracker.js` 使用了 ES Module 的 `import` 语法 | 文件扩展名是 `.js` 但用了 `import from` 语法，直接 `node` 运行会报语法错误 |
| 3 | `node_modules/` 不存在 | `node-fetch` 等依赖未安装 |

### 🟡 设计/逻辑问题

| # | 问题 | 详情 |
|---|------|------|
| 4 | 两套独立的任务意图评分系统 | `task-tracker` 的 `TaskRecognizer` 和 `memory-keeper` 的 `calculateTaskIntentScore()` 是完全独立的两套评分，权重和阈值都不同，可能导致两者对同一条消息的判断矛盾——task-tracker 说不是任务，memory-keeper 却标记 `may_become_task: true` |
| 5 | 触发机制冗余 | `alwaysRun: true` + `shouldTrigger() return true` 双重冗余，触发机制形同虚设 |
| 6 | Layer 2 时间跨度维度逻辑偏差 | 看的是 `context.messages.length > 2`（对话已经进行了多少轮），而不是这个任务是否需要多步骤。第一轮对话永远拿不到这 20% 的分数 |
| 7 | `getTasks()` 中 task ID 重复 | 每个 task 的 `id` 都是 `Date.now().toString()`，同一次调用中所有任务的 ID 相同 |
| 8 | `isSimilarTask()` 相似度算法不适合中文 | 按单字 `split('')` 拆分算相似度，创建脚本和创建文档会因为共享创、建两个字而得到高相似度，准确性差 |
| 9 | 任务完成匹配可能误命中 | `isTaskMatch()` 是关键词命中 ≥50%，短描述的任务容易误匹配（如Python 脚本完成了误匹配到Node 脚本） |
| 10 | 评分只有二值 | 每个维度只要命中一个关键词就拿满分，帮我创建一个 Python 脚本用于监控系统日志和单独一个帮我的委托分数一样 |

### 🟢 代码风格问题

| # | 问题 | 详情 |
|---|------|------|
| 11 | 同步文件 IO 包在 async 函数里 | `fs.readFileSync/writeFileSync` 在 `async` 函数中使用，既没有性能优势也不一致 |
| 12 | import 路径引用 .ts 文件 | `import ... from '../../../index'` 需要特殊运行时支持（ts-node 或 bundler） |

## 六、总体评价

**设计意图很好**——自动化任务追踪 + 对话记忆存储，是 AI 助手提升体验的关键能力。三层漏斗式识别机制的思路清晰，架构可扩展。

**但目前是一个半成品**——架构搭好了，代码写了，但还没走到能跑的阶段。主要卡在 TypeScript 构建链缺失、依赖未安装。代码层面有若干逻辑 bug 和设计不一致需要修复后才能投入使用。

## 七、文件清单

| 文件 | 用途 | 格式 | 可直接运行 |
|------|------|------|-----------|
| `index.ts` | 元技能入口（路由分发） | TypeScript ESM | ❌ 需编译 |
| `config.json` | 子技能注册表 | JSON | - |
| `openclaw.plugin.json` | OpenClaw 插件声明 | JSON | - |
| `package.json` | npm 包配置 | JSON | - |
| `tsconfig.json` | TypeScript 编译配置 | JSON | - |
| `init.js` | 初始化检查脚本 | CommonJS | ✅ |
| `task-tracker.js` | 独立 CLI 任务追踪器 | ESM（有问题） | ❌ import 语法错误 |
| `SKILL.md` | OpenClaw 技能描述文件 | Markdown | - |
| `README.md` | 项目文档 | Markdown | - |
| `sub-skills/01-task-tracker/handler.ts` | 任务追踪核心逻辑 | TypeScript ESM | ❌ 需编译 |
| `sub-skills/01-task-tracker/task-recognizer.ts` | 三层识别引擎 | TypeScript ESM | ❌ 需编译 |
| `sub-skills/01-task-tracker/list-manager.ts` | list.md 读写管理 | TypeScript ESM | ❌ 需编译 |
| `sub-skills/01-task-tracker/config.json` | task-tracker 配置 | JSON | - |
| `sub-skills/02-memory-keeper/handler.ts` | 记忆存储核心逻辑 | TypeScript ESM | ❌ 需编译 |
| `sub-skills/02-memory-keeper/memu-client.ts` | memU HTTP 客户端 | TypeScript ESM | ❌ 需编译 |
| `sub-skills/02-memory-keeper/config.json` | memory-keeper 配置 | JSON | - |
| `test/run-tests.sh` | 测试脚本 | Shell | 未验证 |
| `test/test-suite.ts` | 测试用例 | TypeScript | ❌ 需编译 |
