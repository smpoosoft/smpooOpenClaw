# role1-workflow - 顶级工作流技能组

## 概述

role1-workflow 是一个元技能（Meta-Skill），作为顶级工作流技能组的入口，负责路由分发到各个子技能。

### 核心特性

- **始终触发**: 不依赖内容识别，每条消息都会经过处理
- **子技能编排**: 按优先级顺序执行多个子技能
- **动态扩展**: 支持热插拔添加新子技能
- **memU 集成**: 与记忆系统深度整合

## 目录结构

```
role1-workflow/
├── index.ts              # 元技能入口（路由分发）
├── config.json           # 配置文件
├── README.md             # 本文档
└── sub-skills/
    ├── 01-task-tracker/  # 任务追踪子技能
    │   ├── handler.ts    # 任务追踪逻辑
    │   └── config.json
    └── 02-memory-keeper/ # 记忆管理子技能
        ├── handler.ts    # 记忆存储逻辑
        └── config.json
```

## 子技能说明

### 1. task-tracker (任务追踪)

**功能**:
- 自动识别并记录任务
- 三层过滤机制（Layer 1/2/3）
- 任务完成后创建项目目录
- 支持延迟触发和会话回顾

**触发条件**:
- 用户消息包含明确的行动意图
- 评分 ≥ 40 分（满分 100）

**配置**:
```json
{
  "listPath": "/smpoo_code/aiUse/docs/task/list.md",
  "projectDir": "/smpoo_code/aiUse/docs/task/",
  "triggerMode": "dynamic"
}
```

### 2. memory-keeper (记忆管理)

**功能**:
- 自动存储对话到 memU
- 自动打标签和分类
- 支持按 session_id 检索
- 支持延迟触发和会话回顾

**配置**:
```json
{
  "memuEndpoint": "http://127.0.0.1:8000",
  "autoStore": true,
  "retrospectiveTrigger": true
}
```

## 任务识别机制

### Layer 1: 快速排除（硬规则）

明确不触发的场景：
- 纯问答："今天天气如何"、"Python 是什么"
- 闲聊："你好"、"谢谢"
- 元请求："你能做什么"
- 边界测试："测试"、"在吗"

### Layer 2: 评分分类（多维度）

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

### Layer 3: 交互确认

对于模糊地带的处理：
- 主动询问："这是一个需要追踪的任务吗？"
- 模糊意图澄清

## 安装与配置

### 1. 在 OpenClaw 中注册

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

### 2. 依赖安装

```bash
cd /smpoo_code/aiUse/skills/role1-workflow
npm install node-fetch
```

### 3. 启动 memU 服务

确保 memU 服务正在运行：

```bash
systemctl status memu
```

## 使用示例

### 示例 1: 新任务

**用户**: "帮我创建一个 Python 脚本，用于监控系统日志"

**技能行为**:
1. task-tracker 识别为任务（评分：80 分）
2. 写入 `list.md`: `- [ ] 帮我创建一个 Python 脚本，用于监控系统日志`
3. memory-keeper 存储对话到 memU

### 示例 2: 任务完成

**用户**: "刚才的 Python 脚本已经完成了"

**技能行为**:
1. 更新 `list.md`: `- [X] 帮我创建一个 Python 脚本，用于监控系统日志`
2. 创建项目目录：`/smpoo_code/aiUse/docs/task/Python 脚本监控日志/`
3. 在任务后追加目录链接

### 示例 3: 延迟触发

**用户**: "把刚才那个任务记下来"

**技能行为**:
1. 检索 memU 中当前会话的记忆
2. 提取有任务意图的片段
3. 合并为完整任务并补录到 `list.md`

## 配置文件说明

### config.json

```json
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
```

| 字段 | 说明 |
|------|------|
| `priority` | 执行优先级，数字越小越先执行 |
| `alwaysRun` | 是否始终运行，不依赖触发条件 |

## 扩展子技能

### 添加新子技能步骤

1. 创建子技能目录：
```bash
mkdir -p sub-skills/03-code-reviewer
```

2. 实现 handler.ts：
```typescript
export async function execute(message: string, context: any) {
  // 子技能逻辑
}

export async function shouldTrigger(message: string, context: any): Promise<boolean> {
  return true;
}
```

3. 在 config.json 中注册：
```json
{
  "id": "code-reviewer",
  "path": "./sub-skills/03-code-reviewer",
  "priority": 3,
  "alwaysRun": false
}
```

## 故障排除

### 问题 1: 任务未记录

**检查**:
1. list.md 文件是否存在且可写
2. 任务评分是否达到阈值（40 分）
3. 是否被 Layer 1 排除

### 问题 2: memU 连接失败

**检查**:
1. memU 服务是否运行：`systemctl status memu`
2. 端口 8000 是否监听：`ss -tlnp | grep 8000`
3. 防火墙规则

### 问题 3: 性能问题

**优化建议**:
1. 调整 memU 存储策略（异步存储）
2. 设置合理的超时时间
3. 减少不必要的子技能

## 未来扩展

### 计划中的子技能

| 名称 | 功能 | 优先级 |
|------|------|--------|
| code-reviewer | 代码自动审查 | P2 |
| documentation-generator | 文档自动生成 | P2 |
| context-manager | 上下文管理 | P1 |
| log-analyzer | 日志分析 | P3 |

### 角色组扩展

| 角色组 | 用途 | 触发模式 |
|--------|------|----------|
| role1-workflow | 工作流管理 | always |
| role2-analysis | 分析工具 | on-demand |
| role3-creative | 创意辅助 | on-demand |

## 变更记录

| 版本 | 日期 | 变更内容 |
|------|------|----------|
| v1.0.0 | 2026-02-25 | 初始版本 |

## 相关文件

- 需求文档：`/smpoo_code/requestment/role_one.md`
- 任务列表：`/smpoo_code/aiUse/docs/task/list.md`
- memU 服务：`/smpoo_code/aiUse/memery/simple_memu_server.py`

## 许可证

MIT License
