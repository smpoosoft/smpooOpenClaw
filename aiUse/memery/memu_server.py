#!/root/.local/share/mise/installs/python/3.13.12/bin/python3
"""
memU 记忆系统服务器
提供 REST API 接口供 OpenClaw 调用
"""

import os
import json
import logging
from datetime import datetime
from typing import Dict, List, Optional, Any
from pathlib import Path
from flask import Flask, request, jsonify
from flask_cors import CORS
import numpy as np
from sentence_transformers import SentenceTransformer
import hashlib

# 配置
BASE_DIR = Path("/smpoo_code/aiUse/memery")
CATEGORIES = ["conversations", "knowledge", "preferences", "tasks", "context"]
PORT = 8000
HOST = "127.0.0.1"

# 设置日志
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s',
    handlers=[
        logging.FileHandler(BASE_DIR / "memu_server.log"),
        logging.StreamHandler()
    ]
)
logger = logging.getLogger(__name__)

# 初始化 Flask 应用
app = Flask(__name__)
CORS(app)

# 初始化嵌入模型
try:
    model = SentenceTransformer('all-MiniLM-L6-v2')
    logger.info("嵌入模型加载成功")
except Exception as e:
    logger.error(f"嵌入模型加载失败: {e}")
    model = None

class MemoryManager:
    """记忆管理器"""
    
    def __init__(self, base_dir: Path):
        self.base_dir = base_dir
        self.ensure_directories()
        self.load_index()
        
    def ensure_directories(self):
        """确保所有目录存在"""
        for category in CATEGORIES:
            (self.base_dir / category).mkdir(exist_ok=True)
        (self.base_dir / "embeddings").mkdir(exist_ok=True)
        (self.base_dir / "metadata").mkdir(exist_ok=True)
        
    def load_index(self):
        """加载索引文件"""
        index_file = self.base_dir / "index.json"
        if index_file.exists():
            with open(index_file, 'r', encoding='utf-8') as f:
                self.index = json.load(f)
        else:
            self.index = {
                "total_memories": 0,
                "categories": {cat: 0 for cat in CATEGORIES},
                "last_updated": datetime.now().isoformat(),
                "memories": []
            }
            self.save_index()
            
    def save_index(self):
        """保存索引文件"""
        self.index["last_updated"] = datetime.now().isoformat()
        with open(self.base_dir / "index.json", 'w', encoding='utf-8') as f:
            json.dump(self.index, f, ensure_ascii=False, indent=2)
            
    def generate_id(self, content: str) -> str:
        """生成记忆ID"""
        return hashlib.md5(content.encode()).hexdigest()[:16]
    
    def get_embedding(self, text: str) -> Optional[List[float]]:
        """获取文本嵌入向量"""
        if model is None:
            return None
        try:
            embedding = model.encode(text)
            return embedding.tolist()
        except Exception as e:
            logger.error(f"生成嵌入向量失败: {e}")
            return None
    
    def add_memory(self, content: str, category: str, tags: List[str] = None, 
                  metadata: Dict[str, Any] = None) -> Dict[str, Any]:
        """添加新记忆"""
        if category not in CATEGORIES:
            raise ValueError(f"无效的分类: {category}")
            
        memory_id = self.generate_id(content)
        timestamp = datetime.now().isoformat()
        
        memory_data = {
            "id": memory_id,
            "content": content,
            "category": category,
            "tags": tags or [],
            "metadata": metadata or {},
            "timestamp": timestamp,
            "embedding": self.get_embedding(content)
        }
        
        # 保存记忆文件
        memory_file = self.base_dir / category / f"{memory_id}.json"
        with open(memory_file, 'w', encoding='utf-8') as f:
            json.dump(memory_data, f, ensure_ascii=False, indent=2)
            
        # 更新索引
        self.index["total_memories"] += 1
        self.index["categories"][category] += 1
        self.index["memories"].append({
            "id": memory_id,
            "category": category,
            "timestamp": timestamp,
            "content_preview": content[:100] + "..." if len(content) > 100 else content
        })
        
        # 保存嵌入向量
        if memory_data["embedding"]:
            embedding_file = self.base_dir / "embeddings" / f"{memory_id}.json"
            with open(embedding_file, 'w', encoding='utf-8') as f:
                json.dump({
                    "id": memory_id,
                    "embedding": memory_data["embedding"],
                    "content": content[:200]
                }, f)
                
        self.save_index()
        logger.info(f"添加记忆成功: {memory_id} ({category})")
        return memory_data
    
    def search_memories(self, query: str, category: str = None, limit: int = 10) -> List[Dict[str, Any]]:
        """搜索记忆"""
        results = []
        query_embedding = self.get_embedding(query)
        
        if query_embedding is None:
            # 如果没有嵌入模型，使用简单文本匹配
            return self.simple_search(query, category, limit)
            
        # 计算相似度
        for cat in (CATEGORIES if category is None else [category]):
            category_dir = self.base_dir / cat
            if not category_dir.exists():
                continue
                
            for memory_file in category_dir.glob("*.json"):
                with open(memory_file, 'r', encoding='utf-8') as f:
                    memory_data = json.load(f)
                    
                if memory_data.get("embedding"):
                    # 计算余弦相似度
                    memory_embedding = np.array(memory_data["embedding"])
                    similarity = np.dot(query_embedding, memory_embedding) / (
                        np.linalg.norm(query_embedding) * np.linalg.norm(memory_embedding)
                    )
                    
                    results.append({
                        **memory_data,
                        "similarity": float(similarity)
                    })
                    
        # 按相似度排序
        results.sort(key=lambda x: x.get("similarity", 0), reverse=True)
        return results[:limit]
    
    def simple_search(self, query: str, category: str = None, limit: int = 10) -> List[Dict[str, Any]]:
        """简单文本搜索"""
        results = []
        query_lower = query.lower()
        
        for cat in (CATEGORIES if category is None else [category]):
            category_dir = self.base_dir / cat
            if not category_dir.exists():
                continue
                
            for memory_file in category_dir.glob("*.json"):
                with open(memory_file, 'r', encoding='utf-8') as f:
                    memory_data = json.load(f)
                    
                content_lower = memory_data["content"].lower()
                if query_lower in content_lower:
                    results.append(memory_data)
                    
        return results[:limit]
    
    def get_stats(self) -> Dict[str, Any]:
        """获取统计信息"""
        return {
            "total_memories": self.index["total_memories"],
            "categories": self.index["categories"],
            "last_updated": self.index["last_updated"],
            "storage_size": self.get_storage_size()
        }
    
    def get_storage_size(self) -> str:
        """获取存储大小"""
        total_size = 0
        for root, dirs, files in os.walk(self.base_dir):
            for file in files:
                file_path = os.path.join(root, file)
                total_size += os.path.getsize(file_path)
                
        # 转换为可读格式
        for unit in ['B', 'KB', 'MB', 'GB']:
            if total_size < 1024.0:
                return f"{total_size:.1f} {unit}"
            total_size /= 1024.0
        return f"{total_size:.1f} TB"

# 初始化记忆管理器
memory_manager = MemoryManager(BASE_DIR)

# API 路由
@app.route('/api/health', methods=['GET'])
def health_check():
    """健康检查"""
    return jsonify({
        "status": "healthy",
        "service": "memU Memory System",
        "version": "1.0.0",
        "timestamp": datetime.now().isoformat()
    })

@app.route('/api/memories', methods=['POST'])
def add_memory():
    """添加新记忆"""
    try:
        data = request.get_json()
        if not data or 'content' not in data:
            return jsonify({"error": "缺少必要参数: content"}), 400
            
        content = data['content']
        category = data.get('category', 'conversations')
        tags = data.get('tags', [])
        metadata = data.get('metadata', {})
        
        memory = memory_manager.add_memory(content, category, tags, metadata)
        return jsonify(memory), 201
        
    except Exception as e:
        logger.error(f"添加记忆失败: {e}")
        return jsonify({"error": str(e)}), 500

@app.route('/api/memories/search', methods=['GET', 'POST'])
def search_memories():
    """搜索记忆"""
    try:
        if request.method == 'POST':
            data = request.get_json()
            query = data.get('query', '')
            category = data.get('category')
            limit = data.get('limit', 10)
        else:
            query = request.args.get('query', '')
            category = request.args.get('category')
            limit = int(request.args.get('limit', 10))
            
        if not query:
            return jsonify({"error": "查询参数不能为空"}), 400
            
        results = memory_manager.search_memories(query, category, limit)
        return jsonify({
            "query": query,
            "count": len(results),
            "results": results
        })
        
    except Exception as e:
        logger.error(f"搜索记忆失败: {e}")
        return jsonify({"error": str(e)}), 500

@app.route('/api/memories/stats', methods=['GET'])
def get_stats():
    """获取统计信息"""
    try:
        stats = memory_manager.get_stats()
        return jsonify(stats)
    except Exception as e:
        logger.error(f"获取统计失败: {e}")
        return jsonify({"error": str(e)}), 500

@app.route('/api/memories/categories', methods=['GET'])
def get_categories():
    """获取分类列表"""
    return jsonify({
        "categories": CATEGORIES,
        "count": len(CATEGORIES)
    })

@app.route('/api/memories/<category>/<memory_id>', methods=['GET'])
def get_memory(category, memory_id):
    """获取特定记忆"""
    try:
        if category not in CATEGORIES:
            return jsonify({"error": "无效的分类"}), 404
            
        memory_file = BASE_DIR / category / f"{memory_id}.json"
        if not memory_file.exists():
            return jsonify({"error": "记忆不存在"}), 404
            
        with open(memory_file, 'r', encoding='utf-8') as f:
            memory_data = json.load(f)
            
        return jsonify(memory_data)
        
    except Exception as e:
        logger.error(f"获取记忆失败: {e}")
        return jsonify({"error": str(e)}), 500

@app.route('/api/memories/<category>/<memory_id>', methods=['DELETE'])
def delete_memory(category, memory_id):
    """删除记忆"""
    try:
        if category not in CATEGORIES:
            return jsonify({"error": "无效的分类"}), 404
            
        memory_file = BASE_DIR / category / f"{memory_id}.json"
        if not memory_file.exists():
            return jsonify({"error": "记忆不存在"}), 404
            
        # 删除记忆文件
        os.remove(memory_file)
        
        # 删除嵌入文件
        embedding_file = BASE_DIR / "embeddings" / f"{memory_id}.json"
        if embedding_file.exists():
            os.remove(embedding_file)
            
        # 更新索引
        memory_manager.index["total_memories"] -= 1
        memory_manager.index["categories"][category] -= 1
        memory_manager.index["memories"] = [
            m for m in memory_manager.index["memories"] 
            if not (m["id"] == memory_id and m["category"] == category)
        ]
        memory_manager.save_index()
        
        logger.info(f"删除记忆成功: {memory_id} ({category})")
        return jsonify({"message": "记忆删除成功", "id": memory_id})
        
    except Exception as e:
        logger.error(f"删除记忆失败: {e}")
        return jsonify({"error": str(e)}), 500

if __name__ == '__main__':
    logger.info(f"启动 memU 记忆系统服务器...")
    logger.info(f"服务地址: http://{HOST}:{PORT}")
    logger.info(f"数据目录: {BASE_DIR}")
    
    # 检查依赖
    try:
        import flask
        import numpy
        import sentence_transformers
        logger.info("所有依赖检查通过")
    except ImportError as e:
        logger.error(f"缺少依赖: {e}")
        logger.info("请安装依赖: pip install flask flask-cors numpy sentence-transformers")
        exit(1)
    
    app.run(host=HOST, port=PORT, debug=False)