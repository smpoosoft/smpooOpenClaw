---
name: role1-workflow
description: |
  顶级工作流技能组 - 始终触发，负责任务追踪和记忆管理
  自动识别任务并记录到 list.md，自动存储会话到 memU
---

# role1-workflow - 顶级工作流技能组

这是一个元技能（meta-skill），包含多个子技能，始终触发。

## 子技能

### task-tracker
任务追踪器 - 自动识别并记录任务到 `/smpoo_code/aiUse/docs/task/list.md`

**触发条件**:
- 用户消息包含任务意图（创建、编写、部署等行动动词）
- 评分 ≥ 40 分（基于行动动词、交付物、时间跨度等维度）
- 排除纯问答、闲聊、元请求

**不触发的场景**:
- 纯问答："今天天气如何"、"Python 是什么"
- 闲聊："你好"、"谢谢"
- 元请求："你能做什么"
- 边界测试："测试"、"在吗"

### memory-keeper
记忆管理员 - 自动存储会话到 memU

**功能**:
- 每轮对话自动存储
- 自动打标签（question, task, code, deployment 等）
- 计算任务意图分数
- 支持延迟触发和会话回顾

## 配置

```json
{
  "skills": {
    "entries": {
      "role1-workflow": {
        "enabled": true
      }
    }
  }
}
```

## 文件路径

- 任务列表：`/smpoo_code/aiUse/docs/task/list.md`
- 项目目录：`/smpoo_code/aiUse/docs/task/<任务名称>/`
- memU API: `http://127.0.0.1:8000`
