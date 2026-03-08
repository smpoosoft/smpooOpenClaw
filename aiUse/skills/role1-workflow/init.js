#!/usr/bin/env node
/**
 * role1-workflow 初始化脚本
 * 
 * 功能：
 * 1. 检查依赖
 * 2. 创建必要的目录结构
 * 3. 初始化配置文件
 */

const fs = require('fs');
const path = require('path');

const BASE_DIR = '/smpoo_code/aiUse/skills/role1-workflow';
const TASK_LIST_PATH = '/smpoo_code/aiUse/docs/task/list.md';
const TASK_PROJECT_DIR = '/smpoo_code/aiUse/docs/task/';

console.log('🚀 role1-workflow 初始化脚本');
console.log('=' .repeat(50));

// 检查必要文件
const requiredFiles = [
  'index.ts',
  'config.json',
  'sub-skills/01-task-tracker/handler.ts',
  'sub-skills/02-memory-keeper/handler.ts',
];

console.log('\n📋 检查必要文件...');
requiredFiles.forEach(file => {
  const filePath = path.join(BASE_DIR, file);
  if (fs.existsSync(filePath)) {
    console.log(`  ✅ ${file}`);
  } else {
    console.log(`  ❌ ${file} (缺失)`);
  }
});

// 创建任务列表文件（如果不存在）
console.log('\n📝 检查任务列表文件...');
if (!fs.existsSync(TASK_LIST_PATH)) {
  console.log(`  创建 ${TASK_LIST_PATH}`);
  fs.mkdirSync(path.dirname(TASK_LIST_PATH), { recursive: true });
  fs.writeFileSync(TASK_LIST_PATH, '# 任务列表\n\n', 'utf-8');
  console.log('  ✅ 任务列表已创建');
} else {
  console.log('  ✅ 任务列表已存在');
}

// 检查 memU 服务
console.log('\n🔍 检查 memU 服务...');
const { execSync } = require('child_process');
try {
  execSync('systemctl is-active memu', { stdio: 'pipe' });
  console.log('  ✅ memU 服务正在运行');
} catch (error) {
  console.log('  ⚠️  memU 服务未运行，请先启动：systemctl start memu');
}

// 检查 OpenClaw 配置
console.log('\n⚙️  检查 OpenClaw 配置...');
const openclawConfigPath = '/root/.openclaw/openclaw.json';
if (fs.existsSync(openclawConfigPath)) {
  const config = JSON.parse(fs.readFileSync(openclawConfigPath, 'utf-8'));
  const hasRole1Workflow = config.skills?.entries?.['role1-workflow'];
  
  if (hasRole1Workflow) {
    console.log('  ✅ role1-workflow 已在 OpenClaw 中注册');
  } else {
    console.log('  ⚠️  role1-workflow 尚未在 OpenClaw 中注册');
    console.log('\n  请在 ~/.openclaw/openclaw.json 中添加：');
    console.log(`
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
    `);
  }
} else {
  console.log('  ⚠️  OpenClaw 配置文件不存在');
}

console.log('\n' + '=' .repeat(50));
console.log('✅ 初始化完成！');
console.log('\n下一步：');
console.log('1. 确保 memU 服务运行：systemctl start memu');
console.log('2. 在 OpenClaw 配置中注册 role1-workflow');
console.log('3. 重启 OpenClaw：openclaw-ctl restart');
console.log('4. 测试：告诉 OpenClaw "帮我创建一个任务"');
