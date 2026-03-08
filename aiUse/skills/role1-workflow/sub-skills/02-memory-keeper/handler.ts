import fs from 'fs';
import path from 'path';
import { Message, Context, SkillResult } from '../../../index';
import { MemuClient } from './memu-client';

export async function handleMessage(message: Message, context: Context): Promise<SkillResult> {
  const configPath = path.join(__dirname, 'config.json');
  const config = JSON.parse(fs.readFileSync(configPath, 'utf8'));
  
  const client = new MemuClient(config.memuEndpoint);
  
  const isHealthy = await client.healthCheck();
  if (!isHealthy) {
    return {
      triggered: false,
      result: {
        error: 'memU service not available'
      }
    };
  }
  
  const tags = generateTags(message.content, config.tags);
  const category = determineCategory(message.content, tags);
  const taskIntentScore = calculateTaskIntentScore(message.content);
  
  const memory = {
    content: message.content,
    category,
    tags,
    metadata: {
      session_id: context.sessionId,
      turn_number: context.messages?.length || 1,
      task_intent_score: taskIntentScore,
      may_become_task: taskIntentScore > 0.4,
      role: message.role,
      timestamp: Date.now()
    }
  };
  
  const storedMemory = await client.addMemory(memory);
  
  if (storedMemory) {
    return {
      triggered: true,
      result: {
        memory: storedMemory,
        taskIntentScore,
        mayBecomeTask: taskIntentScore > 0.4
      }
    };
  } else {
    return {
      triggered: false,
      result: {
        error: 'Failed to store memory'
      }
    };
  }
}

export async function searchBySessionId(sessionId: string, endpoint: string): Promise<any[]> {
  const client = new MemuClient(endpoint);
  return await client.searchMemories(`session_id:${sessionId}`);
}

export async function searchPotentialTasks(minScore: number, endpoint: string): Promise<any[]> {
  const client = new MemuClient(endpoint);
  const allMemories = await client.searchMemories('task');
  return allMemories.filter((m: any) => 
    m.metadata?.task_intent_score >= minScore && m.metadata?.may_become_task
  );
}

export function shouldTrigger(message: Message, context: Context): boolean {
  return true;
}

function generateTags(content: string, tagConfig: any): string[] {
  const tags: string[] = [];
  
  const tagPatterns = {
    question: ['?', '？', '询问', '如何', '什么', '为什么', '怎么', '怎样'],
    task: ['帮我', '完成', '创建', '编写', '部署', '配置', '分析', '修复', '实现', '开发', '设计'],
    code: ['代码', '编程', 'function', 'class', 'import', 'const', 'let', 'var', 'def ', 'async', 'await'],
    deployment: ['部署', 'deploy', '发布', 'release', '上线'],
    documentation: ['文档', 'readme', '说明', '注释'],
    bug: ['bug', '错误', '问题', '异常', '报错', '修复'],
    feature: ['功能', 'feature', '新特性', '需求']
  };
  
  Object.entries(tagPatterns).forEach(([tag, patterns]) => {
    for (const pattern of patterns) {
      if (content.toLowerCase().includes(pattern.toLowerCase())) {
        tags.push(tag);
        break;
      }
    }
  });
  
  return [...new Set(tags)];
}

function determineCategory(content: string, tags: string[]): string {
  if (tags.includes('task') || tags.includes('feature') || tags.includes('bug')) {
    return 'tasks';
  } else if (tags.includes('question')) {
    return 'conversations';
  } else if (tags.includes('code') || tags.includes('deployment')) {
    return 'context';
  } else {
    return 'conversations';
  }
}

function calculateTaskIntentScore(content: string): number {
  const taskKeywords = [
    { word: '帮我', score: 0.25 },
    { word: '创建', score: 0.15 },
    { word: '编写', score: 0.15 },
    { word: '部署', score: 0.15 },
    { word: '配置', score: 0.15 },
    { word: '分析', score: 0.15 },
    { word: '修复', score: 0.15 },
    { word: '实现', score: 0.15 },
    { word: '开发', score: 0.15 },
    { word: '设计', score: 0.15 },
    { word: '完成', score: 0.1 },
    { word: '做', score: 0.05 },
    { word: '搞', score: 0.05 }
  ];
  
  let score = 0;
  for (const { word, score: wordScore } of taskKeywords) {
    if (content.includes(word)) {
      score += wordScore;
    }
  }
  
  return Math.min(1, score);
}
