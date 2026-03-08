import fetch from 'node-fetch';

interface Memory {
  content: string;
  category: string;
  tags: string[];
  metadata: any;
}

interface MemoryResponse {
  id: string;
  content: string;
  category: string;
  tags: string[];
  metadata: any;
  createdAt: string;
}

export class MemuClient {
  private endpoint: string;

  constructor(endpoint: string) {
    this.endpoint = endpoint;
  }

  async healthCheck(): Promise<boolean> {
    try {
      const response = await fetch(`${this.endpoint}/api/health`);
      return response.ok;
    } catch (error) {
      console.error('memU health check failed:', error);
      return false;
    }
  }

  async addMemory(memory: Memory): Promise<MemoryResponse | null> {
    try {
      const response = await fetch(`${this.endpoint}/api/memories`, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json'
        },
        body: JSON.stringify(memory)
      });

      if (response.ok) {
        return await response.json();
      } else {
        console.error('Failed to add memory:', await response.text());
        return null;
      }
    } catch (error) {
      console.error('Error adding memory:', error);
      return null;
    }
  }

  async searchMemories(query: string): Promise<MemoryResponse[]> {
    try {
      const response = await fetch(`${this.endpoint}/api/memories/search?query=${encodeURIComponent(query)}`);
      
      if (response.ok) {
        return await response.json();
      } else {
        console.error('Failed to search memories:', await response.text());
        return [];
      }
    } catch (error) {
      console.error('Error searching memories:', error);
      return [];
    }
  }

  async getStats(): Promise<any> {
    try {
      const response = await fetch(`${this.endpoint}/api/memories/stats`);
      
      if (response.ok) {
        return await response.json();
      } else {
        console.error('Failed to get stats:', await response.text());
        return null;
      }
    } catch (error) {
      console.error('Error getting stats:', error);
      return null;
    }
  }
}