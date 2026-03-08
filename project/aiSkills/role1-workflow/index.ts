import fs from 'fs';
import path from 'path';

export interface Message {
  content: string;
  role: 'user' | 'assistant';
  timestamp: number;
}

export interface Context {
  sessionId: string;
  messages: Message[];
  config: any;
}

export interface SkillResult {
  triggered: boolean;
  result: any;
  error?: string;
}

interface SubSkill {
  id: string;
  path: string;
  priority: number;
  alwaysRun: boolean;
}

interface SubSkillModule {
  handleMessage: (message: Message, context: Context) => Promise<SkillResult>;
  shouldTrigger: (message: Message, context: Context) => boolean;
}

export async function handleMessage(message: Message, context: Context): Promise<SkillResult> {
  const configPath = path.join(__dirname, 'config.json');
  const config = JSON.parse(fs.readFileSync(configPath, 'utf8'));
  
  const results: SkillResult[] = [];
  
  // Load and execute sub-skills in priority order
  for (const subSkillConfig of config.subSkills.sort((a: SubSkill, b: SubSkill) => a.priority - b.priority)) {
    try {
      const subSkillPath = path.join(__dirname, subSkillConfig.path, 'handler.ts');
      if (fs.existsSync(subSkillPath)) {
        // Dynamic import
        const subSkill: SubSkillModule = await import(subSkillPath);
        
        if (subSkillConfig.alwaysRun || subSkill.shouldTrigger(message, context)) {
          const result = await subSkill.handleMessage(message, context);
          results.push(result);
        }
      }
    } catch (error) {
      results.push({
        triggered: false,
        result: null,
        error: `Error loading sub-skill ${subSkillConfig.id}: ${(error as Error).message}`
      });
    }
  }
  
  return {
    triggered: results.some(r => r.triggered),
    result: results
  };
}

export function shouldTrigger(message: Message, context: Context): boolean {
  // Always run as this is a top-level workflow skill
  return true;
}

export default {
  handleMessage,
  shouldTrigger
};