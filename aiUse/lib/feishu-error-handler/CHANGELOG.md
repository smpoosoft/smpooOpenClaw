# 飞书插件全局错误处理 - 修改记录

## 修改日期
2026-02-28

## 修改文件
`/root/.openclaw/extensions/feishu/src/bot.ts`

## 修改内容

### 1. 导入语句 (第 33 行)
```diff
- import { getMessageFeishu, sendMessageFeishu } from "./send.js";
+ import { getMessageFeishu, sendMessageFeishu, sendCardFeishu } from "./send.js";
```

### 2. catch 块增强 (第 1005-1006 行)
```diff
  } catch (err) {
    error(`feishu[${account.accountId}]: failed to dispatch message: ${String(err)}`);
+   
+   await sendErrorReplyToUser({ cfg, chatId: ctx.chatId, messageId: ctx.messageId, mentionTargets: ctx.mentionTargets, accountId: account.accountId, error: err, log, errorFn: error });
  }
```

### 3. 新增错误回复函数 (第 1009-1021 行)
```typescript
async function sendErrorReplyToUser(params: {...}): Promise<void> {
  // 错误类型识别和友好提示
  // 发送错误回复到飞书
}
```

## 功能说明

| 场景 | 用户收到回复 |
|------|-------------|
| 权限错误 | ⚠️ 权限错误 + 授权 URL |
| 处理超时 | ⚠️ 处理超时 + 请稍后重试 |
| 其他错误 | ⚠️ 消息处理失败 + 错误详情 |

## 测试状态
- [x] 服务启动成功
- [x] 飞书 WebSocket 连接正常
- [ ] 错误回复测试（待用户在飞书中测试）

## 备份文件
- 原始文件：`bot.ts.original` (1006 行)
- 修改文件：`bot.ts.modified` (1021 行)
