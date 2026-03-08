# 电商选品分析 n8n 工作流

> 2025 年电商平台公开交易数据自动化分析报告

## 项目概述

本项目使用 n8n 工作流自动化平台，实现电商选品分析的完整流程：
- 数据采集与清洗
- 多维度统计分析
- AI 深度分析（可选）
- 自动生成 Markdown 报告

## 目录结构

```
/smpoo_code/aiUse/docs/n8n-ecommerce-analysis/
├── workflow/                    # 工作流配置目录
│   ├── ecommerce-selection-workflow.json       # 完整版工作流（含 AI 分析）
│   ├── ecommerce-selection-workflow-local.json # 本地数据版工作流
│   ├── ecommerce-selection-workflow-simple.json # 纯本地简化版
│   └── execute-workflow.js      # 独立执行脚本
├── data/                        # 数据文件目录
│   └── sample-ecommerce-data.json  # 示例电商数据
├── reports/                     # 报告输出目录
│   └── ecommerce-analysis-report-2026-03-01.md
└── README.md                    # 项目文档
```

## 环境要求

- **Node.js**: 24.14.0+
- **pnpm**: 10.x+
- **n8n**: 2.9.4+

## 安装步骤

### 1. 安装 n8n

```bash
# 设置 pnpm 全局目录
export PNPM_HOME="/root/.local/share/pnpm"
export PATH="$PNPM_HOME:$PATH"

# 全局安装 n8n
pnpm add -g n8n
```

### 2. 安装 sqlite3（如需要）

```bash
cd /root/.local/share/pnpm/global/5
pnpm add sqlite3
cd /root/.local/share/pnpm/global/5/.pnpm/sqlite3@5.1.7/node_modules/sqlite3
node-gyp rebuild
```

### 3. 启动 n8n 服务

```bash
export PNPM_HOME="/root/.local/share/pnpm"
export PATH="$PNPM_HOME:$PATH"
export N8N_USER_FOLDER="/smpoo_code/aiUse/workspace/.n8n"

# 后台启动 n8n
n8n start &
```

访问 n8n UI: http://localhost:5678

## 使用方法

### 方法 1: 使用独立脚本（推荐）

```bash
node /smpoo_code/aiUse/docs/n8n-ecommerce-analysis/workflow/execute-workflow.js
```

### 方法 2: 在 n8n UI 中导入工作流

1. 访问 http://localhost:5678
2. 点击 "Create new workflow"
3. 点击右上角菜单 → "Import from File"
4. 选择 `ecommerce-selection-workflow-simple.json`
5. 点击 "Execute Workflow" 运行

### 方法 3: 使用 n8n CLI（需要解决端口冲突）

```bash
export PNPM_HOME="/root/.local/share/pnpm"
export PATH="$PNPM_HOME:$PATH"
n8n execute --file=/smpoo_code/aiUse/docs/n8n-ecommerce-analysis/workflow/ecommerce-selection-workflow-simple.json
```

## 工作流节点说明

### 简化版工作流节点

| 节点名称 | 类型 | 功能 |
|----------|------|------|
| Load E-commerce Data | Code | 加载并清洗电商数据 |
| Aggregate & Analyze | Code | 数据聚合和统计分析 |
| Generate Report | Code | 生成 Markdown 报告 |
| Save Report | Write Binary File | 保存报告到文件系统 |

### 完整版工作流节点（含 AI）

| 节点名称 | 类型 | 功能 |
|----------|------|------|
| Schedule Trigger | Schedule | 定时触发（每天/每周） |
| Fetch E-commerce Data | HTTP Request | 获取电商数据 |
| Data Cleaning | Code | 数据清洗 |
| Data Aggregation | Code | 数据聚合 |
| AI Analysis | HTTP Request | Qwen AI 深度分析 |
| Report Generation | Code | 生成报告 |
| Save Report | Write Binary File | 保存报告 |
| Notify Complete | HTTP Request | 发送完成通知 |

## 数据说明

### 示例数据字段

```json
{
  "product_id": "P001",           // 产品 ID
  "product_name": "智能手表 Pro",   // 产品名称
  "category": "智能穿戴",          // 品类
  "price": 1299,                 // 价格（元）
  "sales_volume": 15420,         // 销量（件）
  "revenue": 20030580,           // 营收（元）
  "rating": 4.8,                 // 评分
  "review_count": 8932,          // 评论数
  "transaction_date": "2025-01-15T10:30:00Z",  // 交易日期
  "platform": "天猫",            // 平台
  "region": "华东"               // 地区
}
```

## 报告内容

生成的报告包含以下章节：

1. **执行摘要** - 核心指标概览
2. **市场概况** - 整体规模和关键发现
3. **TOP10 热销品类排行榜** - 销量前 10 品类详细对比
4. **价格带深度分析** - 各价格带分布和最优价格区间建议
5. **品类详细分析** - 每个品类的完整数据和分析
6. **选品策略建议** - 推荐品类、风险提示和行动建议

## AI 分析配置（可选）

如需使用 AI 深度分析功能，需要配置 NVIDIA API：

1. 获取 NVIDIA API Key: https://build.nvidia.com/
2. 在 n8n 中创建 HTTP Header Auth 凭证
3. 配置 AI Analysis 节点：
   - Model: `qwen/qwen3.5-397b-a17b`
   - Base URL: `https://integrate.api.nvidia.com/v1`

## 输出示例

报告输出位置：`/smpoo_code/aiUse/docs/n8n-ecommerce-analysis/reports/`

文件名格式：`ecommerce-analysis-report-YYYY-MM-DD.md`

## 自定义数据

替换 `/smpoo_code/aiUse/docs/n8n-ecommerce-analysis/data/sample-ecommerce-data.json` 文件，使用自己的电商数据。

数据格式保持与示例一致即可。

## 定时任务配置

在 n8n UI 中：
1. 打开工作流
2. 点击 Schedule Trigger 节点
3. 配置触发间隔（如：每天 09:00）
4. 激活工作流

## 故障排除

### n8n 启动失败

```bash
# 检查端口占用
ss -tlnp | grep 5678

# 查看 n8n 进程
ps aux | grep n8n

# 重启 n8n
pkill -f n8n
n8n start
```

### sqlite3 错误

```bash
# 重新构建 sqlite3
cd /root/.local/share/pnpm/global/5/.pnpm/sqlite3@5.1.7/node_modules/sqlite3
node-gyp rebuild
```

### 报告生成失败

检查数据文件路径和权限：
```bash
ls -la /smpoo_code/aiUse/docs/n8n-ecommerce-analysis/data/
ls -la /smpoo_code/aiUse/docs/n8n-ecommerce-analysis/reports/
```

## 项目状态

- ✅ n8n 安装和配置完成
- ✅ 工作流设计完成
- ✅ 示例数据准备完成
- ✅ 报告生成功能测试通过
- ⏸️ AI 分析节点待配置（需要 API Key）

## 相关文件

- 工作流配置：`/smpoo_code/aiUse/docs/n8n-ecommerce-analysis/workflow/`
- 数据文件：`/smpoo_code/aiUse/docs/n8n-ecommerce-analysis/data/`
- 报告输出：`/smpoo_code/aiUse/docs/n8n-ecommerce-analysis/reports/`
- n8n 用户目录：`/smpoo_code/aiUse/workspace/.n8n/`

## 许可证

MIT

---

**最后更新**: 2026-03-01
**n8n 版本**: 2.9.4
**Node.js 版本**: 24.14.0
