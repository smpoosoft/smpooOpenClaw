# 飞书插件全局错误处理修改

## 修改内容

在 `/root/.openclaw/extensions/feishu/src/bot.ts` 中添加了全局未捕获错误处理机制。

## 修改点

### 1. catch 块增强 (第 1003-1006 行)

原始代码只记录日志：
```typescript
} catch (err) {
  error(`feishu[${account.accountId}]: failed to dispatch message: ${String(err)}`);
}
```

修改后发送错误回复给用户：
```typescript
} catch (err) {
  error(`feishu[${account.accountId}]: failed to dispatch message: ${String(err)}`);
  
  await sendErrorReplyToUser({ cfg, chatId: ctx.chatId, messageId: ctx.messageId, mentionTargets: ctx.mentionTargets, accountId: account.accountId, error: err, log, errorFn: error });
}
```

### 2. 新增错误回复函数 (第 1009-1020 行)

```typescript
async function sendErrorReplyToUser(params: {...}): Promise<void> {
  // 错误类型识别
  - 权限错误：提取授权 URL
  - 超时错误：友好提示
  - 其他错误：显示原始消息
  
  // 发送错误回复到飞书
  await sendMessageFeishu({...})
}
```

## 错误类型处理

| 错误类型 | 识别条件 | 用户提示 |
|---------|---------|---------|
| 权限错误 | 包含 "permission" 或错误码 99991672 | 显示授权 URL |
| 超时 | 包含 "timeout" | "请稍后重试" |
| 其他 | 默认 | 显示原始错误信息 |

## 测试方法

1. 重启服务：`systemctl restart openclaw.service`
2. 在飞书中发送消息触发错误
3. 验证是否收到错误回复

## 注意事项

- 此修改是本地修改，插件更新时会被覆盖
- 建议向 openclaw 官方提交 PR 合并此功能
- 备份文件位于：`/smpoo_code/aiUse/lib/feishu-error-handler/`
