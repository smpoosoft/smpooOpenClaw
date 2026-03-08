#!/usr/bin/env node
/**
 * Task Tracker - 独立版本
 * 
 * 可以直接从命令行调用，或作为 OpenClaw skill 使用
 * 
 * 用法：
 *   node task-tracker.js "任务描述"
 *   node task-tracker.js --status
 *   node task-tracker.js --complete "任务描述"
 */

import fs from 'fs';
import path from 'path';

const CONFIG = {
  listPath: '/smpoo_code/aiUse/docs/task/list.md',
  projectDir: '/smpoo_code/aiUse/docs/task/',
};

/**
 * Layer 1: 快速排除
 */
function layer1FastReject(message) {
  const text = message.toLowerCase().trim();
  
  // 纯问答
  const questions = ['今天天气如何', 'python 是什么', '什么是', '怎么做', '如何'];
  if (questions.some(q => text.includes(q)) && !hasActionVerb(text)) {
    return true;
  }
  
  // 闲聊
  const greetings = ['你好', 'hello', 'hi', '早上好', '晚上好', '谢谢', '感谢', '再见'];
  if (greetings.some(g => text.includes(g))) {
    return true;
  }
  
  // 元请求
  const metaRequests = ['你能做什么', '列出技能', '有什么功能', '你能帮助我什么'];
  if (metaRequests.some(r => text.includes(r))) {
    return true;
  }
  
  // 边界测试
  const boundaryTests = ['测试', '在吗', 'test', 'ping'];
  if (boundaryTests.some(t => text === t || text.startsWith(t + ' '))) {
    return true;
  }
  
  return false;
}

/**
 * Layer 2: 评分
 */
function layer2Score(message) {
  const text = message.toLowerCase();
  let score = 0;
  
  // 行动动词 (30 分)
  const actionVerbs = ['创建', '编写', '部署', '配置', '分析', '修复', '实现', '开发', '构建', '设计', '完成', '执行', '运行', '检查', '修改', '删除', '添加', '更新', '生成', '制作'];
  if (actionVerbs.some(verb => text.includes(verb))) score += 30;
  
  // 交付物 (30 分)
  const deliverables = ['文件', '代码', '报告', '配置', '文档', '脚本', '程序', '应用', '系统', '功能', '模块', '接口', '页面', '数据'];
  if (deliverables.some(d => text.includes(d))) score += 30;
  
  // 时间跨度 (20 分)
  const multiStep = ['多步骤', '多个', '一系列', '然后', '接着', '之后', '需要'];
  if (multiStep.some(m => text.includes(m))) score += 20;
  
  // 可追踪性 (10 分)
  const trackable = ['完成', '结束', '做好', '搞定', '实现'];
  if (trackable.some(t => text.includes(t))) score += 10;
  
  // 委托性质 (10 分)
  const delegation = ['帮我', '请完成', '去做', '去完成', '交办', '任务'];
  if (delegation.some(d => text.includes(d))) score += 10;
  
  return score;
}

function hasActionVerb(message) {
  const actionVerbs = ['创建', '编写', '部署', '配置', '分析', '修复', '实现', '开发', '构建', '设计', '完成', '执行', '运行', '检查', '修改', '删除', '添加', '更新', '生成', '制作'];
  return actionVerbs.some(verb => message.toLowerCase().includes(verb));
}

/**
 * 判断是否为任务
 */
function isTask(message) {
  if (layer1FastReject(message)) {
    return false;
  }
  
  const score = layer2Score(message);
  return score >= 40;
}

/**
 * 读取任务列表
 */
function readTaskList() {
  const listPath = CONFIG.listPath;
  if (!fs.existsSync(listPath)) {
    return '# 任务列表\n\n';
  }
  return fs.readFileSync(listPath, 'utf-8');
}

/**
 * 写入任务列表
 */
function writeTaskList(content) {
  const listPath = CONFIG.listPath;
  const dir = path.dirname(listPath);
  if (!fs.existsSync(dir)) {
    fs.mkdirSync(dir, { recursive: true });
  }
  fs.writeFileSync(listPath, content, 'utf-8');
}

/**
 * 添加任务
 */
function addTask(taskDescription, status = 'pending') {
  try {
    const content = readTaskList();
    const lines = content.split('\n');
    
    // 找到插入位置
    let insertIndex = lines.findIndex(line => line.startsWith('- ['));
    if (insertIndex === -1) {
      insertIndex = lines.findIndex(line => line.startsWith('#')) + 1;
      if (insertIndex === -1) insertIndex = 0;
    }
    
    // 添加新任务
    const taskLine = status === 'pending' ? `- [ ] ${taskDescription}` : `- [X] ${taskDescription}`;
    lines.splice(insertIndex, 0, taskLine);
    
    writeTaskList(lines.join('\n'));
    
    console.log(`✅ 任务已记录：${taskDescription}`);
    console.log(`   位置：${CONFIG.listPath}`);
    
    return { success: true, lineNumber: insertIndex };
  } catch (error) {
    console.error('❌ 添加任务失败:', error.message);
    return { success: false };
  }
}

/**
 * 完成任务
 */
function completeTask(taskDescription) {
  try {
    const content = readTaskList();
    const lines = content.split('\n');
    
    let found = false;
    for (let i = 0; i < lines.length; i++) {
      if (lines[i].includes(taskDescription) && lines[i].startsWith('- [ ]')) {
        lines[i] = lines[i].replace('- [ ]', '- [X]');
        found = true;
        
        // 创建项目目录
        const projectName = taskDescription.substring(0, 30).replace(/[^\w\u4e00-\u9fa5]/g, '_');
        const projectPath = path.join(CONFIG.projectDir, projectName);
        
        if (!fs.existsSync(projectPath)) {
          fs.mkdirSync(projectPath, { recursive: true });
        }
        
        // 追加目录链接
        const dirLink = `\n  - 项目目录：${projectPath}`;
        lines[i] += dirLink;
        
        break;
      }
    }
    
    if (found) {
      writeTaskList(lines.join('\n'));
      console.log(`✅ 任务已完成：${taskDescription}`);
      console.log(`   项目目录：${CONFIG.projectDir}`);
      return { success: true };
    } else {
      console.log(`⚠️  未找到任务：${taskDescription}`);
      return { success: false };
    }
  } catch (error) {
    console.error('❌ 完成任务失败:', error.message);
    return { success: false };
  }
}

/**
 * 显示状态
 */
function showStatus() {
  try {
    const content = readTaskList();
    console.log('📋 任务列表状态:');
    console.log(content);
    
    // 统计
    const lines = content.split('\n');
    const total = lines.filter(line => line.match(/^- \[/)).length;
    const completed = lines.filter(line => line.match(/^- \[X\]/)).length;
    const pending = total - completed;
    
    console.log(`\n统计：`);
    console.log(`  总计：${total}`);
    console.log(`  待完成：${pending}`);
    console.log(`  已完成：${completed}`);
  } catch (error) {
    console.error('❌ 获取状态失败:', error.message);
  }
}

// 主程序
const args = process.argv.slice(2);

if (args.length === 0) {
  console.log('Task Tracker - 任务追踪工具');
  console.log('');
  console.log('用法:');
  console.log('  node task-tracker.js "任务描述"         添加任务');
  console.log('  node task-tracker.js --status          查看状态');
  console.log('  node task-tracker.js --complete "任务"  完成任务');
  console.log('  node task-tracker.js --help            显示帮助');
  console.log('');
} else if (args[0] === '--help' || args[0] === '-h') {
  console.log('Task Tracker - 任务追踪工具');
  console.log('');
  console.log('用法:');
  console.log('  node task-tracker.js "任务描述"         添加任务');
  console.log('  node task-tracker.js --status          查看状态');
  console.log('  node task-tracker.js --complete "任务"  完成任务');
  console.log('  node task-tracker.js --help            显示帮助');
  console.log('');
  console.log('示例:');
  console.log('  node task-tracker.js "创建 Python 脚本"');
  console.log('  node task-tracker.js --complete "创建 Python 脚本"');
  console.log('');
} else if (args[0] === '--status') {
  showStatus();
} else if (args[0] === '--complete') {
  const taskDescription = args.slice(1).join(' ');
  completeTask(taskDescription);
} else {
  const message = args.join(' ');
  
  if (isTask(message)) {
    const score = layer2Score(message);
    console.log(`📝 检测到任务意图 (评分：${score}/100)`);
    addTask(message);
  } else {
    const score = layer2Score(message);
    console.log(`ℹ️  不认为是任务 (评分：${score}/100)`);
    console.log('   如果需要强制记录，请使用：node task-tracker.js --force "任务描述"');
  }
}
