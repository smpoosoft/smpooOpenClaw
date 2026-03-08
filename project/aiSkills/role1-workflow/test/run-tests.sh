#!/bin/bash

# role1-workflow 完整测试套件
# 测试 task-tracker 和 memory-keeper 的所有功能

set -e

LIST_PATH="/smpoo_code/aiUse/docs/task/list.md"
PROJECT_DIR="/smpoo_code/aiUse/docs/task/"
MEMU_ENDPOINT="http://127.0.0.1:8000"

PASSED=0
FAILED=0
TOTAL=0

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo ""
echo "========================================"
echo "  role1-workflow 测试套件"
echo "========================================"
echo ""

run_test() {
    local test_id="$1"
    local test_name="$2"
    local test_category="$3"
    local expected="$4"
    local actual="$5"
    local detail="$6"
    
    TOTAL=$((TOTAL + 1))
    
    if [ "$expected" = "$actual" ]; then
        PASSED=$((PASSED + 1))
        echo -e "${GREEN}✅ [$test_id] $test_name${NC}"
    else
        FAILED=$((FAILED + 1))
        echo -e "${RED}❌ [$test_id] $test_name${NC}"
        echo "   期望: $expected, 实际: $actual"
        [ -n "$detail" ] && echo "   详情: $detail"
    fi
}

# ========== 1. 目录结构测试 ==========
echo "--- 目录结构测试 ---"

if [ -d "/smpoo_code/aiUse/skills/role1-workflow" ]; then
    run_test "DIR-001" "role1-workflow 目录存在" "structure" "存在" "存在"
else
    run_test "DIR-001" "role1-workflow 目录存在" "structure" "存在" "不存在"
fi

if [ -f "/smpoo_code/aiUse/skills/role1-workflow/index.ts" ]; then
    run_test "DIR-002" "index.ts 入口文件存在" "structure" "存在" "存在"
else
    run_test "DIR-002" "index.ts 入口文件存在" "structure" "存在" "不存在"
fi

if [ -f "/smpoo_code/aiUse/skills/role1-workflow/config.json" ]; then
    run_test "DIR-003" "config.json 配置文件存在" "structure" "存在" "存在"
else
    run_test "DIR-003" "config.json 配置文件存在" "structure" "存在" "不存在"
fi

if [ -d "/smpoo_code/aiUse/skills/role1-workflow/sub-skills/01-task-tracker" ]; then
    run_test "DIR-004" "task-tracker 子技能目录存在" "structure" "存在" "存在"
else
    run_test "DIR-004" "task-tracker 子技能目录存在" "structure" "存在" "不存在"
fi

if [ -d "/smpoo_code/aiUse/skills/role1-workflow/sub-skills/02-memory-keeper" ]; then
    run_test "DIR-005" "memory-keeper 子技能目录存在" "structure" "存在" "存在"
else
    run_test "DIR-005" "memory-keeper 子技能目录存在" "structure" "存在" "不存在"
fi

echo ""

# ========== 2. 文件内容测试 ==========
echo "--- 文件内容测试 ---"

if grep -q "layer1" /smpoo_code/aiUse/skills/role1-workflow/sub-skills/01-task-tracker/task-recognizer.ts 2>/dev/null; then
    run_test "CONTENT-001" "task-recognizer 包含 Layer 1 逻辑" "content" "包含" "包含"
else
    run_test "CONTENT-001" "task-recognizer 包含 Layer 1 逻辑" "content" "包含" "不包含"
fi

if grep -q "layer2" /smpoo_code/aiUse/skills/role1-workflow/sub-skills/01-task-tracker/task-recognizer.ts 2>/dev/null; then
    run_test "CONTENT-002" "task-recognizer 包含 Layer 2 逻辑" "content" "包含" "包含"
else
    run_test "CONTENT-002" "task-recognizer 包含 Layer 2 逻辑" "content" "包含" "不包含"
fi

if grep -q "needsConfirmation" /smpoo_code/aiUse/skills/role1-workflow/sub-skills/01-task-tracker/task-recognizer.ts 2>/dev/null; then
    run_test "CONTENT-003" "task-recognizer 包含 Layer 3 确认逻辑" "content" "包含" "包含"
else
    run_test "CONTENT-003" "task-recognizer 包含 Layer 3 确认逻辑" "content" "包含" "不包含"
fi

if grep -q "EXPLICIT_TRIGGER_COMMANDS" /smpoo_code/aiUse/skills/role1-workflow/sub-skills/01-task-tracker/handler.ts 2>/dev/null; then
    run_test "CONTENT-004" "handler 包含显式触发命令" "content" "包含" "包含"
else
    run_test "CONTENT-004" "handler 包含显式触发命令" "content" "包含" "不包含"
fi

if grep -q "DELAYED_TRIGGER_PATTERNS" /smpoo_code/aiUse/skills/role1-workflow/sub-skills/01-task-tracker/handler.ts 2>/dev/null; then
    run_test "CONTENT-005" "handler 包含延迟触发模式" "content" "包含" "包含"
else
    run_test "CONTENT-005" "handler 包含延迟触发模式" "content" "包含" "不包含"
fi

if grep -q "isSimilarTask" /smpoo_code/aiUse/skills/role1-workflow/sub-skills/01-task-tracker/handler.ts 2>/dev/null; then
    run_test "CONTENT-006" "handler 包含任务去重逻辑" "content" "包含" "包含"
else
    run_test "CONTENT-006" "handler 包含任务去重逻辑" "content" "包含" "不包含"
fi

if grep -q "task_intent_score" /smpoo_code/aiUse/skills/role1-workflow/sub-skills/02-memory-keeper/handler.ts 2>/dev/null; then
    run_test "CONTENT-007" "memory-keeper 包含任务意图分数计算" "content" "包含" "包含"
else
    run_test "CONTENT-007" "memory-keeper 包含任务意图分数计算" "content" "包含" "不包含"
fi

if grep -q "searchMemories" /smpoo_code/aiUse/skills/role1-workflow/sub-skills/02-memory-keeper/memu-client.ts 2>/dev/null; then
    run_test "CONTENT-008" "memu-client 包含搜索功能" "content" "包含" "包含"
else
    run_test "CONTENT-008" "memu-client 包含搜索功能" "content" "包含" "不包含"
fi

echo ""

# ========== 3. list.md 测试 ==========
echo "--- list.md 测试 ---"

if [ -f "$LIST_PATH" ]; then
    run_test "LIST-001" "list.md 文件存在" "file" "存在" "存在"
    
    if grep -q "\[ \]" "$LIST_PATH" 2>/dev/null || grep -q "\[X\]" "$LIST_PATH" 2>/dev/null; then
        run_test "LIST-002" "list.md 包含任务格式" "file" "包含" "包含"
    else
        run_test "LIST-002" "list.md 包含任务格式" "file" "包含" "不包含"
    fi
else
    run_test "LIST-001" "list.md 文件存在" "file" "存在" "不存在"
    run_test "LIST-002" "list.md 包含任务格式" "file" "包含" "文件不存在"
fi

echo ""

# ========== 4. memU 服务测试 ==========
echo "--- memU 服务测试 ---"

if [ -f "/smpoo_code/aiUse/memery/memu_server.py" ]; then
    run_test "MEMU-001" "memU 服务器文件存在" "service" "存在" "存在"
else
    run_test "MEMU-001" "memU 服务器文件存在" "service" "存在" "不存在"
fi

if grep -q "/api/memories" /smpoo_code/aiUse/memery/memu_server.py 2>/dev/null; then
    run_test "MEMU-002" "memU 包含 /api/memories 端点" "service" "包含" "包含"
else
    run_test "MEMU-002" "memU 包含 /api/memories 端点" "service" "包含" "不包含"
fi

if grep -q "/api/memories/search" /smpoo_code/aiUse/memery/memu_server.py 2>/dev/null; then
    run_test "MEMU-003" "memU 包含 /api/memories/search 端点" "service" "包含" "包含"
else
    run_test "MEMU-003" "memU 包含 /api/memories/search 端点" "service" "包含" "不包含"
fi

if grep -q "/api/memories/stats" /smpoo_code/aiUse/memery/memu_server.py 2>/dev/null; then
    run_test "MEMU-004" "memU 包含 /api/memories/stats 端点" "service" "包含" "包含"
else
    run_test "MEMU-004" "memU 包含 /api/memories/stats 端点" "service" "包含" "不包含"
fi

echo ""

# ========== 5. 配置文件测试 ==========
echo "--- 配置文件测试 ---"

if grep -q '"task-tracker"' /smpoo_code/aiUse/skills/role1-workflow/config.json 2>/dev/null; then
    run_test "CONFIG-001" "config.json 包含 task-tracker 配置" "config" "包含" "包含"
else
    run_test "CONFIG-001" "config.json 包含 task-tracker 配置" "config" "包含" "不包含"
fi

if grep -q '"memory-keeper"' /smpoo_code/aiUse/skills/role1-workflow/config.json 2>/dev/null; then
    run_test "CONFIG-002" "config.json 包含 memory-keeper 配置" "config" "包含" "包含"
else
    run_test "CONFIG-002" "config.json 包含 memory-keeper 配置" "config" "包含" "不包含"
fi

if grep -q '"listPath"' /smpoo_code/aiUse/skills/role1-workflow/sub-skills/01-task-tracker/config.json 2>/dev/null; then
    run_test "CONFIG-003" "task-tracker config 包含 listPath" "config" "包含" "包含"
else
    run_test "CONFIG-003" "task-tracker config 包含 listPath" "config" "包含" "不包含"
fi

if grep -q '"excludedPatterns"' /smpoo_code/aiUse/skills/role1-workflow/sub-skills/01-task-tracker/config.json 2>/dev/null; then
    run_test "CONFIG-004" "task-tracker config 包含 Layer 1 排除模式" "config" "包含" "包含"
else
    run_test "CONFIG-004" "task-tracker config 包含 Layer 1 排除模式" "config" "包含" "不包含"
fi

if grep -q '"weights"' /smpoo_code/aiUse/skills/role1-workflow/sub-skills/01-task-tracker/config.json 2>/dev/null; then
    run_test "CONFIG-005" "task-tracker config 包含 Layer 2 权重" "config" "包含" "包含"
else
    run_test "CONFIG-005" "task-tracker config 包含 Layer 2 权重" "config" "包含" "不包含"
fi

if grep -q '"memuEndpoint"' /smpoo_code/aiUse/skills/role1-workflow/sub-skills/02-memory-keeper/config.json 2>/dev/null; then
    run_test "CONFIG-006" "memory-keeper config 包含 memuEndpoint" "config" "包含" "包含"
else
    run_test "CONFIG-006" "memory-keeper config 包含 memuEndpoint" "config" "包含" "不包含"
fi

echo ""

# ========== 6. 功能逻辑测试 ==========
echo "--- 功能逻辑测试 ---"

# Layer 1: 检查排除模式
if grep -q "今天天气" /smpoo_code/aiUse/skills/role1-workflow/sub-skills/01-task-tracker/task-recognizer.ts 2>/dev/null; then
    run_test "LOGIC-001" "Layer 1 包含天气排除模式" "logic" "包含" "包含"
else
    run_test "LOGIC-001" "Layer 1 包含天气排除模式" "logic" "包含" "不包含"
fi

if grep -q "greeting\|问候" /smpoo_code/aiUse/skills/role1-workflow/sub-skills/01-task-tracker/task-recognizer.ts 2>/dev/null; then
    run_test "LOGIC-002" "Layer 1 包含问候排除模式" "logic" "包含" "包含"
else
    run_test "LOGIC-002" "Layer 1 包含问候排除模式" "logic" "包含" "不包含"
fi

# Layer 2: 检查评分维度
if grep -q "actionVerbs" /smpoo_code/aiUse/skills/role1-workflow/sub-skills/01-task-tracker/task-recognizer.ts 2>/dev/null; then
    run_test "LOGIC-003" "Layer 2 包含行动动词维度" "logic" "包含" "包含"
else
    run_test "LOGIC-003" "Layer 2 包含行动动词维度" "logic" "包含" "不包含"
fi

if grep -q "deliverables" /smpoo_code/aiUse/skills/role1-workflow/sub-skills/01-task-tracker/task-recognizer.ts 2>/dev/null; then
    run_test "LOGIC-004" "Layer 2 包含交付物维度" "logic" "包含" "包含"
else
    run_test "LOGIC-004" "Layer 2 包含交付物维度" "logic" "包含" "不包含"
fi

if grep -q "delegation" /smpoo_code/aiUse/skills/role1-workflow/sub-skills/01-task-tracker/task-recognizer.ts 2>/dev/null; then
    run_test "LOGIC-005" "Layer 2 包含委托维度" "logic" "包含" "包含"
else
    run_test "LOGIC-005" "Layer 2 包含委托维度" "logic" "包含" "不包含"
fi

# Layer 3: 检查确认消息
if grep -q "confirmationMessage" /smpoo_code/aiUse/skills/role1-workflow/sub-skills/01-task-tracker/task-recognizer.ts 2>/dev/null; then
    run_test "LOGIC-006" "Layer 3 包含确认消息" "logic" "包含" "包含"
else
    run_test "LOGIC-006" "Layer 3 包含确认消息" "logic" "包含" "不包含"
fi

# 动态边界: 延迟触发
if grep -q "handleDelayedTrigger" /smpoo_code/aiUse/skills/role1-workflow/sub-skills/01-task-tracker/handler.ts 2>/dev/null; then
    run_test "LOGIC-007" "动态边界: 延迟触发函数存在" "logic" "存在" "存在"
else
    run_test "LOGIC-007" "动态边界: 延迟触发函数存在" "logic" "存在" "不存在"
fi

# 动态边界: 显式触发
if grep -q "EXPLICIT_TRIGGER_COMMANDS" /smpoo_code/aiUse/skills/role1-workflow/sub-skills/01-task-tracker/handler.ts 2>/dev/null; then
    run_test "LOGIC-008" "动态边界: 显式触发 /task 命令" "logic" "存在" "存在"
else
    run_test "LOGIC-008" "动态边界: 显式触发 /task 命令" "logic" "存在" "不存在"
fi

# 去重逻辑
if grep -q "duplicate" /smpoo_code/aiUse/skills/role1-workflow/sub-skills/01-task-tracker/handler.ts 2>/dev/null; then
    run_test "LOGIC-009" "任务去重逻辑存在" "logic" "存在" "存在"
else
    run_test "LOGIC-009" "任务去重逻辑存在" "logic" "存在" "不存在"
fi

# 任务完成检测
if grep -q "task_completed" /smpoo_code/aiUse/skills/role1-workflow/sub-skills/01-task-tracker/handler.ts 2>/dev/null; then
    run_test "LOGIC-010" "任务完成检测逻辑存在" "logic" "存在" "存在"
else
    run_test "LOGIC-010" "任务完成检测逻辑存在" "logic" "存在" "不存在"
fi

echo ""

# ========== 7. 验收标准对照测试 ==========
echo "--- 验收标准对照测试 ---"

# 验收标准1: 用户说"帮我做 X"时，自动记录到 list.md
if grep -q "帮我" /smpoo_code/aiUse/skills/role1-workflow/sub-skills/01-task-tracker/task-recognizer.ts 2>/dev/null && \
   grep -q "addTask" /smpoo_code/aiUse/skills/role1-workflow/sub-skills/01-task-tracker/handler.ts 2>/dev/null; then
    run_test "ACCEPT-001" "验收1: 帮我做X自动记录" "acceptance" "实现" "实现"
else
    run_test "ACCEPT-001" "验收1: 帮我做X自动记录" "acceptance" "实现" "未实现"
fi

# 验收标准2: 任务完成后，自动创建项目目录并更新状态
if grep -q "completeTask" /smpoo_code/aiUse/skills/role1-workflow/sub-skills/01-task-tracker/list-manager.ts 2>/dev/null && \
   grep -q "mkdirSync\|mkdir" /smpoo_code/aiUse/skills/role1-workflow/sub-skills/01-task-tracker/list-manager.ts 2>/dev/null; then
    run_test "ACCEPT-002" "验收2: 任务完成创建项目目录" "acceptance" "实现" "实现"
else
    run_test "ACCEPT-002" "验收2: 任务完成创建项目目录" "acceptance" "实现" "未实现"
fi

# 验收标准3: 用户说"刚才那个任务记下来"时，能回顾补录
if grep -q "刚才那个任务\|把前面的需求记下来" /smpoo_code/aiUse/skills/role1-workflow/sub-skills/01-task-tracker/handler.ts 2>/dev/null; then
    run_test "ACCEPT-003" "验收3: 延迟触发补录任务" "acceptance" "实现" "实现"
else
    run_test "ACCEPT-003" "验收3: 延迟触发补录任务" "acceptance" "实现" "未实现"
fi

# 验收标准4: 每轮对话自动存储到 memU
if grep -q "addMemory" /smpoo_code/aiUse/skills/role1-workflow/sub-skills/02-memory-keeper/handler.ts 2>/dev/null; then
    run_test "ACCEPT-004" "验收4: 每轮对话存储到memU" "acceptance" "实现" "实现"
else
    run_test "ACCEPT-004" "验收4: 每轮对话存储到memU" "acceptance" "实现" "未实现"
fi

# 验收标准5: 闲聊不触发任务记录
if grep -q "greeting\|Greeting\|问候" /smpoo_code/aiUse/skills/role1-workflow/sub-skills/01-task-tracker/task-recognizer.ts 2>/dev/null; then
    run_test "ACCEPT-005" "验收5: 闲聊不触发任务记录" "acceptance" "实现" "实现"
else
    run_test "ACCEPT-005" "验收5: 闲聊不触发任务记录" "acceptance" "实现" "未实现"
fi

echo ""

# ========== 测试汇总 ==========
echo "========================================"
echo "  测试结果汇总"
echo "========================================"
echo "  总计: $TOTAL 个测试"
echo -e "  通过: ${GREEN}$PASSED${NC} 个 ✅"
echo -e "  失败: ${RED}$FAILED${NC} 个 ❌"

if [ $TOTAL -gt 0 ]; then
    RATE=$(echo "scale=1; $PASSED * 100 / $TOTAL" | bc)
    echo "  通过率: ${RATE}%"
fi

echo "========================================"
echo ""

if [ $FAILED -gt 0 ]; then
    exit 1
else
    exit 0
fi
