import { Message, Context } from '../../../index';

export interface TaskRecognitionResult {
  isTask: boolean;
  score: number;
  reason: string;
  needsConfirmation: boolean;
  confirmationMessage?: string;
}

export class TaskRecognizer {
  private excludedPatterns: string[];
  private weights: any;
  private thresholds: any;

  constructor(config: any) {
    this.excludedPatterns = config.taskRecognition?.layer1?.excludedPatterns || [];
    this.weights = config.taskRecognition?.layer2?.weights || {
      actionVerbs: 0.3,
      deliverables: 0.3,
      timeSpan: 0.2,
      traceability: 0.1,
      delegation: 0.1
    };
    this.thresholds = config.taskRecognition?.layer2?.thresholds || {
      autoTrigger: 0.7,
      confirmation: 0.4,
      noTrigger: 0.4
    };
  }

  recognize(message: Message, context: Context): TaskRecognitionResult {
    const layer1Result = this.layer1(message);
    if (!layer1Result.passed) {
      return {
        isTask: false,
        score: 0,
        reason: layer1Result.reason,
        needsConfirmation: false
      };
    }

    const score = this.layer2(message, context);
    
    if (score >= this.thresholds.autoTrigger) {
      return {
        isTask: true,
        score,
        reason: 'Task score above auto-trigger threshold',
        needsConfirmation: false
      };
    } else if (score >= this.thresholds.confirmation) {
      return {
        isTask: false,
        score,
        reason: 'Task score in confirmation zone - Layer 3 required',
        needsConfirmation: true,
        confirmationMessage: `我理解您希望我执行某个任务。这是一个需要追踪的任务吗？\n- 是：我将记录到任务列表\n- 否：我直接帮您处理`
      };
    } else {
      return {
        isTask: false,
        score,
        reason: 'Task score below threshold',
        needsConfirmation: false
      };
    }
  }

  private layer1(message: Message): { passed: boolean; reason: string } {
    const content = message.content.toLowerCase().trim();
    
    if (!content || content.length < 2) {
      return { passed: false, reason: 'Empty or too short message' };
    }

    for (const pattern of this.excludedPatterns) {
      if (content.includes(pattern.toLowerCase())) {
        return { passed: false, reason: `Matched excluded pattern: ${pattern}` };
      }
    }

    const pureQuestionPatterns = [
      '今天天气', '是什么', '什么是', '为什么', '怎么理解', '如何理解',
      '有什么区别', '哪个更好', '怎么样', '如何选择'
    ];
    for (const pattern of pureQuestionPatterns) {
      if (content.includes(pattern) && !this.containsActionVerb(content)) {
        return { passed: false, reason: `Pure question pattern: ${pattern}` };
      }
    }

    const greetings = ['你好', '嗨', '哈喽', 'hi', 'hello', '早上好', '晚上好', '再见', '拜拜', '谢谢', '感谢'];
    for (const greeting of greetings) {
      if (content === greeting || content === greeting + '！' || content === greeting + '!') {
        return { passed: false, reason: 'Pure greeting detected' };
      }
    }

    const metaRequests = ['你能做什么', '你有什么功能', '你的能力', '列出技能', 'help', '帮助'];
    for (const meta of metaRequests) {
      if (content.includes(meta)) {
        return { passed: false, reason: 'Meta request detected' };
      }
    }

    const boundaryTests = ['测试', '在吗', '在不在', '有人吗', 'ping', 'test'];
    for (const test of boundaryTests) {
      if (content === test || content === test + '！' || content === test + '!') {
        return { passed: false, reason: 'Boundary test detected' };
      }
    }

    if ((content.includes('?') || content.includes('？')) && !this.containsActionVerb(content) && !this.containsDeliverable(content)) {
      return { passed: false, reason: 'Pure question without action intent' };
    }

    return { passed: true, reason: 'Passed Layer 1 filters' };
  }

  private layer2(message: Message, context: Context): number {
    const content = message.content;
    let score = 0;

    const actionVerbs = ['创建', '编写', '部署', '配置', '分析', '修复', '实现', '开发', '设计', '测试', '构建', '搭建', '优化', '重构', '迁移', '安装', '更新', '删除', '整理', '总结'];
    for (const verb of actionVerbs) {
      if (content.includes(verb)) {
        score += this.weights.actionVerbs;
        break;
      }
    }

    const deliverables = ['文件', '代码', '报告', '配置', '方案', '文档', '系统', '应用', '项目', '脚本', '工具', '接口', '模块', '功能', '页面', '服务'];
    for (const deliverable of deliverables) {
      if (content.includes(deliverable)) {
        score += this.weights.deliverables;
        break;
      }
    }

    if (context.messages && context.messages.length > 2) {
      score += this.weights.timeSpan;
    }

    const traceabilityIndicators = ['完成后', '做完后', '搞定后', '实现后', '交付', '验收', '截止', 'deadline'];
    const hasTraceability = traceabilityIndicators.some(ind => content.includes(ind));
    if (hasTraceability || this.hasClearCompletionState(content)) {
      score += this.weights.traceability;
    }

    const delegationPhrases = ['帮我', '帮我做', '去完成', '请帮我', '麻烦帮我', '能否帮我', '是否可以帮我', '帮我实现', '帮我创建', '帮我编写'];
    for (const phrase of delegationPhrases) {
      if (content.includes(phrase)) {
        score += this.weights.delegation;
        break;
      }
    }

    return Math.min(1, score);
  }

  private containsActionVerb(content: string): boolean {
    const actionVerbs = ['创建', '编写', '部署', '配置', '分析', '修复', '实现', '开发', '设计', '测试', '构建', '搭建', '优化', '重构', '迁移', '安装', '更新', '删除', '整理', '总结'];
    return actionVerbs.some(verb => content.includes(verb));
  }

  private containsDeliverable(content: string): boolean {
    const deliverables = ['文件', '代码', '报告', '配置', '方案', '文档', '系统', '应用', '项目', '脚本', '工具', '接口', '模块', '功能', '页面', '服务'];
    return deliverables.some(d => content.includes(d));
  }

  private hasClearCompletionState(content: string): boolean {
    const completionMarkers = ['完成后', '做完', '搞定', '实现', '交付', '验收'];
    return completionMarkers.some(marker => content.includes(marker));
  }
}
