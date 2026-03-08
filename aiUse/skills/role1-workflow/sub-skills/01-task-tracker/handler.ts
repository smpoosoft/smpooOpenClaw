import fs from 'fs';
import path from 'path';
import { Message, Context, SkillResult } from '../../../index';
import { TaskRecognizer, TaskRecognitionResult } from './task-recognizer';
import { ListManager } from './list-manager';

/**
 * 重要规则：
 * 所有通过 eshop.md 或任何形式接收的任务，都必须经过 task-tracker 技能记录到 list.md
 * 这是最高优先级的工作规范，不得跳过任务记录步骤。
 */

const EXPLICIT_TRIGGER_COMMANDS = ['/task', '/记录任务', '/记下来'];
const DELAYED_TRIGGER_PATTERNS = ['刚才那个任务', '把前面的需求记下来', '把刚才的记下来', '记录刚才的任务'];
const CONFIRMATION_RESPONSES = ['是', '对的', '没错', '是的', '好', '可以', '确认'];
const CANCEL_RESPONSES = ['否', '不是', '不用', '取消', '不需要', '不'];

export async function handleMessage(message: Message, context: Context): Promise<SkillResult> {
  const configPath = path.join(__dirname, 'config.json');
  const config = JSON.parse(fs.readFileSync(configPath, 'utf8'));
  
  const recognizer = new TaskRecognizer(config);
  const listManager = new ListManager(config);
  
  const content = message.content.trim();
  
  // 显式触发：/task 命令
  if (EXPLICIT_TRIGGER_COMMANDS.some(cmd => content.startsWith(cmd))) {
    const taskDescription = content.replace(/^\/task\s*/, '').replace(/^\/记录任务\s*/, '').replace(/^\/记下来\s*/, '');
    if (taskDescription) {
      const task = await listManager.addTask(taskDescription);
      return {
        triggered: true,
        result: {
          type: 'explicit_trigger',
          task,
          message: `任务已记录：${taskDescription}`
        }
      };
    } else {
      return {
        triggered: true,
        result: {
          type: 'explicit_trigger',
          message: '请提供任务描述，例如：/task 完成用户登录功能'
        }
      };
    }
  }
  
  // 延迟触发：用户说"刚才那个任务记下来"
  if (DELAYED_TRIGGER_PATTERNS.some(pattern => content.includes(pattern))) {
    return await handleDelayedTrigger(message, context, listManager);
  }
  
  // Layer 3 交互确认响应处理
  if (context.config?.pendingConfirmation) {
    if (CONFIRMATION_RESPONSES.some(r => content.includes(r))) {
      const task = await listManager.addTask(context.config.pendingTaskDescription);
      return {
        triggered: true,
        result: {
          type: 'confirmation_accepted',
          task,
          message: `任务已记录：${context.config.pendingTaskDescription}`
        }
      };
    } else if (CANCEL_RESPONSES.some(r => content.includes(r))) {
      return {
        triggered: true,
        result: {
          type: 'confirmation_rejected',
          message: '好的，我不会记录这个任务。'
        }
      };
    }
  }
  
  // 任务完成检测
  if (content.includes('完成') || content.includes('已完成') || content.includes('搞定了') || content.includes('做好了')) {
    const tasks = await listManager.getTasks();
    const pendingTasks = tasks.filter(t => t.status === 'pending');
    
    for (const task of pendingTasks) {
      if (content.includes(task.description) || isTaskMatch(content, task.description)) {
        const completedTask = await listManager.completeTask(task.description);
        return {
          triggered: true,
          result: {
            type: 'task_completed',
            task: completedTask,
            message: `任务已完成：${task.description}`
          }
        };
      }
    }
  }
  
  // 正常任务识别流程
  const recognitionResult = recognizer.recognize(message, context);
  
  if (recognitionResult.isTask) {
    // 任务去重检查
    const existingTasks = await listManager.getTasks();
    const duplicateTask = existingTasks.find(t => 
      t.status === 'pending' && isSimilarTask(t.description, message.content)
    );
    
    if (duplicateTask) {
      return {
        triggered: false,
        result: {
          type: 'duplicate_task',
          reason: 'Similar task already exists',
          existingTask: duplicateTask
        }
      };
    }
    
    const task = await listManager.addTask(message.content);
    return {
      triggered: true,
      result: {
        type: 'auto_recorded',
        task,
        recognition: recognitionResult
      }
    };
  } else if (recognitionResult.needsConfirmation) {
    return {
      triggered: true,
      result: {
        type: 'needs_confirmation',
        recognition: recognitionResult,
        confirmationMessage: recognitionResult.confirmationMessage,
        pendingTaskDescription: message.content
      }
    };
  }
  
  return {
    triggered: false,
    result: {
      type: 'not_a_task',
      recognition: recognitionResult
    }
  };
}

async function handleDelayedTrigger(message: Message, context: Context, listManager: ListManager): Promise<SkillResult> {
  if (!context.messages || context.messages.length < 2) {
    return {
      triggered: false,
      result: {
        type: 'delayed_trigger_failed',
        reason: 'No previous messages found'
      }
    };
  }
  
  const previousMessages = context.messages.slice(0, -1);
  const candidateMessages: Message[] = [];
  
  for (const msg of previousMessages.reverse()) {
    if (msg.role === 'user') {
      const recognizer = new TaskRecognizer({});
      const result = recognizer.recognize(msg, context);
      if (result.score > 0.3) {
        candidateMessages.push(msg);
      }
    }
  }
  
  if (candidateMessages.length === 0) {
    const lastUserMessage = previousMessages.find(m => m.role === 'user');
    if (lastUserMessage) {
      const task = await listManager.addTask(lastUserMessage.content);
      return {
        triggered: true,
        result: {
          type: 'delayed_trigger_fallback',
          task,
          message: `已记录最近的请求：${lastUserMessage.content}`
        }
      };
    }
    
    return {
      triggered: false,
      result: {
        type: 'delayed_trigger_failed',
        reason: 'No candidate messages found'
      }
    };
  }
  
  const tasks = [];
  for (const msg of candidateMessages) {
    const existingTasks = await listManager.getTasks();
    const isDuplicate = existingTasks.some(t => 
      t.status === 'pending' && isSimilarTask(t.description, msg.content)
    );
    
    if (!isDuplicate) {
      const task = await listManager.addTask(msg.content);
      tasks.push(task);
    }
  }
  
  return {
    triggered: true,
    result: {
      type: 'delayed_trigger_success',
      tasks,
      message: `已补录 ${tasks.length} 个任务`
    }
  };
}

function isSimilarTask(desc1: string, desc2: string): boolean {
  const normalize = (s: string) => s.toLowerCase().replace(/\s+/g, '').replace(/[？?！!。，,]/g, '');
  const n1 = normalize(desc1);
  const n2 = normalize(desc2);
  
  if (n1 === n2) return true;
  if (n1.includes(n2) || n2.includes(n1)) return true;
  
  const words1 = n1.split('');
  const words2 = n2.split('');
  let commonCount = 0;
  for (const w of words1) {
    if (words2.includes(w)) commonCount++;
  }
  const similarity = commonCount / Math.max(words1.length, words2.length);
  
  return similarity > 0.7;
}

function isTaskMatch(content: string, taskDescription: string): boolean {
  const keywords = taskDescription.split(/\s+/).filter(w => w.length > 2);
  let matchCount = 0;
  for (const kw of keywords) {
    if (content.includes(kw)) matchCount++;
  }
  return matchCount >= Math.ceil(keywords.length * 0.5);
}

export function shouldTrigger(message: Message, context: Context): boolean {
  return true;
}
