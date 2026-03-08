#!/usr/bin/env python3
"""
Simple memU server for OpenClaw memory management
"""

import json
from http.server import HTTPServer, BaseHTTPRequestHandler
import urllib.parse
import time
import os

class MemuServer(BaseHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        self.memories = []
        self.data_dir = os.path.join(os.path.dirname(__file__), 'data')
        os.makedirs(self.data_dir, exist_ok=True)
        self.load_memories()
        super().__init__(*args, **kwargs)
    
    def load_memories(self):
        memory_file = os.path.join(self.data_dir, 'memories.json')
        if os.path.exists(memory_file):
            with open(memory_file, 'r', encoding='utf-8') as f:
                try:
                    self.memories = json.load(f)
                except json.JSONDecodeError:
                    self.memories = []
    
    def save_memories(self):
        memory_file = os.path.join(self.data_dir, 'memories.json')
        with open(memory_file, 'w', encoding='utf-8') as f:
            json.dump(self.memories, f, ensure_ascii=False, indent=2)
    
    def do_GET(self):
        parsed_path = urllib.parse.urlparse(self.path)
        
        if parsed_path.path == '/api/health':
            self.send_response(200)
            self.send_header('Content-type', 'application/json')
            self.end_headers()
            self.wfile.write(json.dumps({'status': 'ok'}).encode('utf-8'))
            return
        
        elif parsed_path.path == '/api/memories/search':
            query = urllib.parse.parse_qs(parsed_path.query).get('query', [''])[0]
            results = []
            
            for memory in self.memories:
                if query.lower() in memory['content'].lower():
                    results.append(memory)
            
            self.send_response(200)
            self.send_header('Content-type', 'application/json')
            self.end_headers()
            self.wfile.write(json.dumps(results).encode('utf-8'))
            return
        
        elif parsed_path.path == '/api/memories/stats':
            stats = {
                'total_memories': len(self.memories),
                'categories': {}
            }
            
            for memory in self.memories:
                category = memory.get('category', 'unknown')
                stats['categories'][category] = stats['categories'].get(category, 0) + 1
            
            self.send_response(200)
            self.send_header('Content-type', 'application/json')
            self.end_headers()
            self.wfile.write(json.dumps(stats).encode('utf-8'))
            return
        
        self.send_response(404)
        self.end_headers()
    
    def do_POST(self):
        if self.path == '/api/memories':
            content_length = int(self.headers['Content-Length'])
            post_data = self.rfile.read(content_length).decode('utf-8')
            
            try:
                memory = json.loads(post_data)
                memory['id'] = str(int(time.time() * 1000))
                memory['createdAt'] = time.strftime('%Y-%m-%dT%H:%M:%S.%fZ', time.gmtime())
                self.memories.append(memory)
                self.save_memories()
                
                self.send_response(201)
                self.send_header('Content-type', 'application/json')
                self.end_headers()
                self.wfile.write(json.dumps(memory).encode('utf-8'))
                return
            except json.JSONDecodeError:
                self.send_response(400)
                self.end_headers()
                self.wfile.write(json.dumps({'error': 'Invalid JSON'}).encode('utf-8'))
                return
        
        self.send_response(404)
        self.end_headers()

def run_server(port=8000):
    server_address = ('', port)
    httpd = HTTPServer(server_address, MemuServer)
    print(f"memU server running on port {port}...")
    httpd.serve_forever()

if __name__ == '__main__':
    run_server()