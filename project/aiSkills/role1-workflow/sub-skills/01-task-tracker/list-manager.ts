import fs from 'fs';
import path from 'path';

export interface TaskItem {
  id: string;
  description: string;
  status: 'pending' | 'completed';
  createdAt: string;
  completedAt?: string;
  projectPath?: string;
}

export class ListManager {
  private listPath: string;
  private projectDir: string;

  constructor(config: any) {
    this.listPath = config.listPath || '/smpoo_code/aiUse/docs/task/list.md';
    this.projectDir = config.projectDir || '/smpoo_code/aiUse/docs/task/';
    
    const listDir = path.dirname(this.listPath);
    if (!fs.existsSync(listDir)) {
      fs.mkdirSync(listDir, { recursive: true });
    }
    
    if (!fs.existsSync(this.listPath)) {
      fs.writeFileSync(this.listPath, '# 任务列表\n\n', 'utf8');
    }
  }

  async addTask(description: string): Promise<TaskItem> {
    const task: TaskItem = {
      id: Date.now().toString(),
      description,
      status: 'pending',
      createdAt: new Date().toISOString()
    };

    const content = fs.readFileSync(this.listPath, 'utf8');
    const newTaskLine = `- [ ] ${description}\n`;
    const newContent = content + newTaskLine;
    
    fs.writeFileSync(this.listPath, newContent, 'utf8');
    
    return task;
  }

  async completeTask(description: string): Promise<TaskItem | null> {
    const content = fs.readFileSync(this.listPath, 'utf8');
    const lines = content.split('\n');
    
    let taskFound = false;
    let taskLineIndex = -1;
    
    const newLines = lines.map((line, index) => {
      if (line.startsWith('- [ ]') && line.includes(description)) {
        taskFound = true;
        taskLineIndex = index;
        return line.replace('- [ ]', '- [X]');
      }
      return line;
    });
    
    if (taskFound) {
      const projectName = this.sanitizeProjectName(description);
      const projectPath = path.join(this.projectDir, projectName);
      
      if (!fs.existsSync(projectPath)) {
        fs.mkdirSync(projectPath, { recursive: true });
        
        const readmeContent = `# ${description}\n\n## 任务描述\n${description}\n\n## 完成时间\n${new Date().toISOString()}\n\n## 相关文件\n- 待补充\n`;
        fs.writeFileSync(path.join(projectPath, 'README.md'), readmeContent, 'utf8');
        
        const experienceContent = `# 经验总结\n\n## 遇到的问题\n- 待补充\n\n## 解决方案\n- 待补充\n\n## 注意事项\n- 待补充\n`;
        fs.writeFileSync(path.join(projectPath, 'EXPERIENCE.md'), experienceContent, 'utf8');
      }
      
      if (taskLineIndex >= 0) {
        newLines[taskLineIndex] = `${newLines[taskLineIndex]} → [${projectName}](./${projectName}/)`;
      }
      
      fs.writeFileSync(this.listPath, newLines.join('\n'), 'utf8');
      
      return {
        id: Date.now().toString(),
        description,
        status: 'completed',
        createdAt: new Date().toISOString(),
        completedAt: new Date().toISOString(),
        projectPath
      };
    }
    
    return null;
  }

  async getTasks(): Promise<TaskItem[]> {
    const content = fs.readFileSync(this.listPath, 'utf8');
    const lines = content.split('\n');
    const tasks: TaskItem[] = [];
    
    lines.forEach(line => {
      if (line.startsWith('- [ ]') || line.startsWith('- [X]')) {
        const status = line.startsWith('- [X]') ? 'completed' as const : 'pending' as const;
        const descriptionPart = line.replace(/^- \[[X ]\] /, '').split(' → ')[0];
        
        tasks.push({
          id: Date.now().toString(),
          description: descriptionPart,
          status,
          createdAt: new Date().toISOString()
        });
      }
    });
    
    return tasks;
  }

  private sanitizeProjectName(description: string): string {
    const sanitized = description
      .toLowerCase()
      .replace(/[^\w\u4e00-\u9fa5-]/g, '-')
      .replace(/-+/g, '-')
      .replace(/^-|-$/g, '')
      .slice(0, 50);
    
    if (!sanitized || sanitized.length < 2) {
      return `task-${Date.now()}`;
    }
    
    return sanitized;
  }
}
