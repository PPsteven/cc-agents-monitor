# Claude Code 远程状态同步方案 (Remote Notifier)

## 📋 文档信息

- **项目名称**: Claude Code Remote Notifier
- **版本**: v1.0
- **最后更新**: 2026-02-21
- **文档类型**: 系统设计与开发需求文档

---

## 1. 项目概述

### 1.1 背景与问题

在远程服务器上运行 Claude Code 进行开发时，开发者面临以下痛点：

- ❌ **通知缺失**: 无法及时获知任务状态变化（授权请求、错误、完成等）
- ❌ **响应延迟**: 需要频繁手动检查远程终端，影响工作效率
- ❌ **上下文切换**: 在本地和远程环境间切换，容易中断思维流程

### 1.2 解决方案

构建一套 **轻量级跨网通知系统**，实现"远程无感触发，本地精准通知"：

```
远程服务器 (Claude Code) → ntfy.sh (消息中转) → 本地客户端 (macOS) → 系统通知
```

### 1.3 核心设计原则

| 原则 | 描述 | 实现方式 |
|------|------|----------|
| **全量上报** | 服务端不进行业务判断，上报所有生命周期事件 | Hook 捕获所有状态变化 |
| **按需通知** | 客户端负责过滤逻辑，用户可自定义打扰级别 | 本地过滤规则引擎 |
| **极速配置** | 支持多用户/多环境，通过一行命令秒级切换通知通道 | 动态 Channel ID 配置 |
| **零侵入性** | 不影响 Claude Code 主进程性能和稳定性 | 异步非阻塞发送 |

---

## 2. 系统架构

### 2.1 整体架构图

```
┌─────────────────────────────────────────────────────────────────┐
│                        远程服务器 (Linux)                         │
│  ┌──────────────┐      ┌──────────────┐      ┌──────────────┐  │
│  │ Claude Code  │─────>│    Hooks     │─────>│   Shell 脚本  │  │
│  │   (主进程)   │      │  (生命周期)   │      │ (claude-notify)│ │
│  └──────────────┘      └──────────────┘      └───────┬────────┘  │
└────────────────────────────────────────────────────────│──────────┘
                                                         │ HTTP POST
                                                         ▼
                            ┌─────────────────────────────────┐
                            │      消息中转层 (ntfy.sh)        │
                            │    Topic-based Pub/Sub Broker   │
                            └────────────────┬────────────────┘
                                             │ HTTP GET/SSE
                                             ▼
┌─────────────────────────────────────────────────────────────────┐
│                        本地设备 (macOS)                          │
│  ┌──────────────┐      ┌──────────────┐      ┌──────────────┐  │
│  │  Menu Bar App│<─────│  过滤引擎     │<─────│   网络层     │  │
│  │  (SwiftUI)   │      │  (State M.)  │      │ (URLSession) │  │
│  └──────┬───────┘      └──────────────┘      └──────────────┘  │
│         │                                                        │
│         └─────> macOS UserNotifications (系统通知)               │
└─────────────────────────────────────────────────────────────────┘
```

### 2.2 架构模式

采用 **Pub/Sub (发布/订阅)** 模型，实现组件解耦：

- **发送端** (Remote Server): `Claude Code Hook` → `Shell 脚本` → `动态读取 Channel ID` → `HTTP POST`
- **中转层** (Broker): `ntfy.sh` (基于 HTTP 的消息总线，无需注册，支持匿名订阅)
- **接收端** (macOS Client): `原生菜单栏应用` → `轮询/SSE 监听` → `状态机过滤` → `本地通知`

### 2.3 技术栈选型

| 组件 | 技术选型 | 理由 |
|------|----------|------|
| 服务端脚本 | Bash/Shell | 轻量级，无需额外依赖，Claude Code 原生支持 |
| 消息中转 | ntfy.sh | 开源免费，支持 HTTP 长轮询和 SSE，无需认证 |
| 客户端 | SwiftUI + Combine | 原生性能，与 macOS 系统深度集成 |
| 通信协议 | JSON over HTTP | 简单易解析，跨平台兼容性好 |

---

## 3. 详细功能需求

### 3.1 服务端 (Remote Linux)

#### 3.1.1 核心需求

**动态 Channel 配置与全量数据发送**

#### 3.1.2 Hook 触发器

监听 Claude Code 的完整生命周期事件。以下是所有支持的 Hook 事件及其触发时机：

##### 核心 Hook 事件列表

| 事件类型 | 触发时机 | Matcher 支持 | 关键 Input 字段 |
|---------|---------|-------------|----------------|
| `SessionStart` | 会话开始或恢复 | ✅ `startup`, `resume`, `clear`, `compact` | `source`, `model`, `agent_type` |
| `UserPromptSubmit` | 用户提交提示词 | ❌ | `prompt` |
| `PreToolUse` | 工具调用前（可阻止） | ✅ 工具名称 | `tool_name`, `tool_input`, `tool_use_id` |
| `PermissionRequest` | 权限对话框显示 | ✅ 工具名称 | `tool_name`, `tool_input` |
| `PostToolUse` | 工具调用成功后 | ✅ 工具名称 | `tool_name`, `tool_input`, `tool_response`, `tool_use_id` |
| `PostToolUseFailure` | 工具调用失败后 | ✅ 工具名称 | `tool_name`, `tool_input`, `tool_use_id` |
| `Notification` | 发送通知时 | ✅ 类型 | `message`, `title`, `notification_type` |
| `SubagentStart` | 子代理启动 | ✅ 代理类型 | `agent_id`, `agent_type` |
| `SubagentStop` | 子代理结束 | ✅ 代理类型 | `agent_id`, `agent_type`, `agent_transcript_path` |
| `Stop` | 主代理响应结束 | ❌ | `stop_hook_active`, `last_assistant_message` |
| `TeammateIdle` | 队友即将空闲 | ❌ | - |
| `TaskCompleted` | 任务标记完成 | ❌ | - |
| `ConfigChange` | 配置文件变更 | ✅ 来源 | `source`, `file_path` |
| `WorktreeCreate` | 工作树创建 | ❌ | `name` |
| `WorktreeRemove` | 工作树移除 | ❌ | - |
| `PreCompact` | 上下文压缩前 | ✅ `manual`, `auto` | - |
| `SessionEnd` | 会话结束 | ✅ 原因 | `reason` |

##### 各 Hook 事件的 Input 结构

**SessionStart** - 会话开始或恢复时触发
```json
{
  "session_id": "abc123",
  "transcript_path": "/path/to/transcript.jsonl",
  "cwd": "/current/working/dir",
  "permission_mode": "default",
  "hook_event_name": "SessionStart",
  "source": "startup|resume|clear|compact",
  "model": "claude-sonnet-4-6"
}
```

**UserPromptSubmit** - 用户提交提示词时触发
```json
{
  "session_id": "abc123",
  "hook_event_name": "UserPromptSubmit",
  "prompt": "用户提交的提示词内容"
}
```

**PreToolUse** - 工具调用前触发（可阻止执行）
```json
{
  "session_id": "abc123",
  "hook_event_name": "PreToolUse",
  "tool_name": "Bash|Edit|Write|Read|Glob|Grep|Task|...",
  "tool_input": {
    // 工具特定参数
  },
  "tool_use_id": "toolu_01ABC123..."
}
```

**PreToolUse 工具 Input 字段示例**

| 工具 | Input 字段 |
|------|-----------|
| `Bash` | `command`, `description`, `timeout`, `run_in_background` |
| `Write` | `file_path`, `content` |
| `Edit` | `file_path`, `old_string`, `new_string`, `replace_all` |
| `Read` | `file_path`, `offset`, `limit` |
| `Glob` | `pattern`, `limit` |
| `Grep` | `regex`, `path`, `includes`, `limit` |
| `Task` | `prompt`, `agent_name`, `run_in_background` |
| `WebFetch` | `url`, `prompt` |
| `WebSearch` | `query`, `num_results` |

**PostToolUse** - 工具调用成功后触发
```json
{
  "session_id": "abc123",
  "hook_event_name": "PostToolUse",
  "tool_name": "Write",
  "tool_input": {
    "file_path": "/path/to/file.txt",
    "content": "file content"
  },
  "tool_response": {
    "filePath": "/path/to/file.txt",
    "success": true
  },
  "tool_use_id": "toolu_01ABC123..."
}
```

**Notification** - 发送通知时触发
```json
{
  "session_id": "abc123",
  "hook_event_name": "Notification",
  "message": "通知内容",
  "title": "通知标题",
  "notification_type": "permission_prompt|idle_prompt|auth_success|elicitation_dialog"
}
```

**SubagentStart** - 子代理启动时触发
```json
{
  "session_id": "abc123",
  "hook_event_name": "SubagentStart",
  "agent_id": "agent-abc123",
  "agent_type": "Bash|Explore|Plan|<自定义代理名>"
}
```

**SubagentStop** - 子代理结束时触发
```json
{
  "session_id": "abc123",
  "hook_event_name": "SubagentStop",
  "stop_hook_active": false,
  "agent_id": "agent-abc123",
  "agent_type": "Explore",
  "agent_transcript_path": "/path/to/subagent/transcript.jsonl",
  "last_assistant_message": "子代理的最终响应"
}
```

**Stop** - 主代理响应结束时触发
```json
{
  "session_id": "abc123",
  "hook_event_name": "Stop",
  "stop_hook_active": true,
  "last_assistant_message": "Claude的最终响应"
}
```

**ConfigChange** - 配置文件变更时触发
```json
{
  "session_id": "abc123",
  "hook_event_name": "ConfigChange",
  "source": "user_settings|project_settings|local_settings|policy_settings|skills",
  "file_path": "/path/to/changed/file.json"
}
```

**SessionEnd** - 会话结束时触发
```json
{
  "session_id": "abc123",
  "hook_event_name": "SessionEnd",
  "reason": "clear|logout|prompt_input_exit|bypass_permissions_disabled|other"
}
```

##### 所有事件共同包含的字段

每个 Hook 事件都包含以下公共字段：

| 字段 | 类型 | 说明 |
|------|------|------|
| `session_id` | string | 当前会话的唯一标识符 |
| `transcript_path` | string | 对话 JSON 转录文件路径 |
| `cwd` | string | Hook 调用时的工作目录 |
| `permission_mode` | string | 权限模式：`default`, `plan`, `acceptEdits`, `dontAsk`, `bypassPermissions` |
| `hook_event_name` | string | 触发的事件名称 |

##### Matcher 模式参考

不同事件支持不同的 Matcher 过滤模式：

```json
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "Bash|Edit|Write",  // 匹配工具名称
        "hooks": [...]
      }
    ],
    "SessionStart": [
      {
        "matcher": "startup|resume|compact",  // 匹配会话启动方式
        "hooks": [...]
      }
    ],
    "Notification": [
      {
        "matcher": "permission_prompt|idle_prompt",  // 匹配通知类型
        "hooks": [...]
      }
    ],
    "SubagentStart": [
      {
        "matcher": "Explore|Plan|Bash",  // 匹配代理类型
        "hooks": [...]
      }
    ]
  }
}
```

##### 推荐监控事件

根据多代理可观测性需求，建议监听以下核心事件：

| 优先级 | 事件 | 用途 |
|-------|------|------|
| 🔴 高 | `PreToolUse` | 监控所有工具调用意图 |
| 🔴 高 | `PostToolUse` | 记录工具执行结果 |
| 🔴 高 | `SubagentStart` | 追踪子代理创建 |
| 🔴 高 | `SubagentStop` | 追踪子代理完成 |
| 🟡 中 | `SessionStart` | 会话初始化 |
| 🟡 中 | `SessionEnd` | 会话清理 |
| 🟡 中 | `Notification` | 权限请求等通知 |
| 🟢 低 | `UserPromptSubmit` | 用户输入监控 |
| 🟢 低 | `Stop` | 响应完成点 |

**统一调用入口**: `~/.claude/hooks/claude-notify.sh`（接收完整 JSON 输入，可解析 `hook_event_name` 和对应字段）

#### 3.1.3 动态通道配置 (关键特性)

##### 配置文件结构

```bash
# ~/.claude/current_channel
claude-dev-user-001
```

##### 脚本逻辑

```bash
#!/bin/bash
# ~/.claude/hooks/claude-notify.sh

CHANNEL_FILE="$HOME/.claude/current_channel"

# 读取动态 Channel ID
if [ ! -f "$CHANNEL_FILE" ]; then
    echo "No channel configured. Run: claude-link <channel-id>"
    exit 0
fi

CHANNEL_ID=$(cat "$CHANNEL_FILE")

# 从 stdin 读取完整的 JSON 输入（Claude Code Hook 会传递完整的 JSON）
INPUT_JSON=$(cat)

# 提取关键字段（便于客户端过滤/展示）
HOOK_EVENT=$(echo "$INPUT_JSON" | jq -r '.hook_event_name // "unknown"')
SESSION_ID=$(echo "$INPUT_JSON" | jq -r '.session_id // "unknown"')
CWD=$(echo "$INPUT_JSON" | jq -r '.cwd // ""')

# 构建发送到 ntfy 的消息体
PAYLOAD=$(jq -n \
    --arg hook_event "$HOOK_EVENT" \
    --arg session_id "$SESSION_ID" \
    --arg cwd "$CWD" \
    --arg host "$(hostname)" \
    --arg ts "$(date +%s)" \
    --argjson input "$INPUT_JSON" \
    '{hook_event_name: $hook_event, session_id: $session_id, cwd: $cwd, hostname: $host, timestamp: ($ts|tonumber), data: $input}')

# 异步发送（后台执行 + 超时保护）
(curl -s -m 3 -X POST "https://ntfy.sh/${CHANNEL_ID}" \
    -H "Content-Type: application/json" \
    -d "$PAYLOAD" &) 2>/dev/null
```

##### 快速切换工具

```bash
# 在 ~/.zshrc 或 ~/.bashrc 中添加
claude-link() {
    if [ -z "$1" ]; then
        echo "Usage: claude-link <channel-id>"
        return 1
    fi
    
    mkdir -p ~/.claude
    echo "$1" > ~/.claude/current_channel
    echo "✓ Linked to channel: $1"
    echo "  Subscribe URL: https://ntfy.sh/$1"
}

# 使用示例
# $ claude-link my-claude-notifications
# ✓ Linked to channel: my-claude-notifications
```

#### 3.1.4 性能要求

- ✅ **非阻塞执行**: 使用后台任务 (`&`) + 子 shell `()`
- ✅ **超时保护**: `curl -m 3` 限制最大执行时间为 3 秒
- ✅ **静默运行**: 错误输出重定向到 `/dev/null`
- ✅ **零影响**: 绝不阻塞 Claude Code 主进程

---

### 3.2 通信协议 (JSON Payload)

#### 3.2.1 数据格式规范

由于 Hook 事件从 stdin 接收完整的 JSON 输入，通信协议直接透传原始 Hook 数据，并添加必要的传输元数据：

```json
{
  "hook_event_name": "PreToolUse",
  "session_id": "abc123def456",
  "transcript_path": "/Users/.../.claude/projects/.../abc123.jsonl",
  "cwd": "/current/working/dir",
  "permission_mode": "default",
  "source_app": "claude-code",
  "hostname": "dev-server-01",
  "timestamp": 1715000000,
  "tool_name": "Bash",
  "tool_input": {
    "command": "npm run build",
    "description": "Build the project"
  },
  "tool_use_id": "toolu_01ABC123..."
}
```

#### 3.2.2 字段说明

##### 传输层字段（必需）

| 字段 | 类型 | 必填 | 说明 |
|------|------|------|------|
| `hook_event_name` | String | ✅ | Hook 事件名称（如 `PreToolUse`, `SubagentStart` 等） |
| `hostname` | String | ✅ | 来源机器标识，便于多服务器场景 |
| `timestamp` | Integer (Unix) | ✅ | 事件发生时间戳 (秒级) |
| `source_app` | String | ✅ | 来源应用标识，固定为 `claude-code` |

##### 公共 Hook 字段

| 字段 | 类型 | 必填 | 说明 |
|------|------|------|------|
| `session_id` | String | ✅ | 当前会话的唯一标识符，用于关联同一会话的所有事件 |
| `transcript_path` | String | ✅ | 对话 JSON 转录文件路径 |
| `cwd` | String | ✅ | Hook 调用时的工作目录 |
| `permission_mode` | String | ✅ | 权限模式：`default`, `plan`, `acceptEdits`, `dontAsk`, `bypassPermissions` |

##### 事件特定字段（根据 hook_event_name 动态包含）

| 事件类型 | 特有字段 |
|---------|---------|
| `PreToolUse` | `tool_name`, `tool_input`, `tool_use_id` |
| `PostToolUse` | `tool_name`, `tool_input`, `tool_response`, `tool_use_id` |
| `Notification` | `message`, `title`, `notification_type` |
| `SubagentStart` | `agent_id`, `agent_type` |
| `SubagentStop` | `agent_id`, `agent_type`, `agent_transcript_path`, `last_assistant_message` |
| `UserPromptSubmit` | `prompt` |
| `ConfigChange` | `source`, `file_path` |
| `SessionStart` | `source`, `model` |
| `SessionEnd` | `reason` |
| `WorktreeCreate` | `name` |
| `Stop` | `stop_hook_active`, `last_assistant_message` |

#### 3.2.3 事件类型参考（仅供文档参考）

> ⚠️ **注意**: 以下枚举仅供文档参考，Claude Code Hook 发送的 JSON 中已包含完整的字符串值，客户端直接使用即可，无需再做映射转换。

**Hook 事件名称**: `SessionStart`, `UserPromptSubmit`, `PreToolUse`, `PostToolUse`, `PostToolUseFailure`, `PermissionRequest`, `Notification`, `SubagentStart`, `SubagentStop`, `Stop`, `TeammateIdle`, `TaskCompleted`, `ConfigChange`, `WorktreeCreate`, `WorktreeRemove`, `PreCompact`, `SessionEnd`

**工具名称**: `Bash`, `Edit`, `Write`, `Read`, `Glob`, `Grep`, `Task`, `WebFetch`, `WebSearch`, `Terminal`, `Iframe`, `Respec`, `ReplaceInFile`, `Notebook` 等

**通知类型**: `permission_prompt`, `idle_prompt`, `auth_success`, `elicitation_dialog`

**代理类型**: `Bash`, `Explore`, `Plan`, `Read`, `Task` 或自定义代理名称

#### 3.2.4 多代理场景下的事件关联

在多代理可观测性场景中，通过以下字段组合实现事件关联：

```json
{
  "hook_event_name": "SubagentStop",
  "session_id": "abc123",           // 主会话 ID
  "source_app": "claude-code",
  "agent_id": "agent-xyz789",      // 子代理唯一 ID
  "agent_type": "Explore",
  "timestamp": 1715000000,
  "hostname": "dev-server-01"
}
```

**关联规则**：
- 同一 `session_id` 下的所有事件属于同一会话
- `SubagentStart` 和 `SubagentStop` 的 `agent_id` 配对标识子代理生命周期
- 可通过 `transcript_path` 和 `agent_transcript_path` 追溯完整对话上下文

---

### 3.3 客户端 (macOS Native App)

#### 3.3.1 核心需求

**状态监控与通知管理**

#### 3.3.2 菜单栏交互 (Menu Bar)

##### 常驻图标

- **正常状态**: 灰色图标，表示连接正常
- **有新消息**: 蓝色徽章显示未读数量
- **有错误**: 红色图标 + 震动效果

##### 任务列表 (Popover)

点击图标展开窗口，显示：

```
┌─────────────────────────────────────┐
│  Claude Code Notifications      [⚙️] │
├─────────────────────────────────────┤
│ 🔴 dev-server-01    2分钟前          │
│    Error: Build failed              │
├─────────────────────────────────────┤
│ 🟡 staging-01       5分钟前          │
│    ActionRequired: Approve deploy   │
├─────────────────────────────────────┤
│ 🟢 dev-server-02    10分钟前         │
│    Task completed successfully      │
└─────────────────────────────────────┘
```

**功能特性**:
- 显示最近 50 条消息
- 支持按 Hostname 过滤
- 点击消息可查看详细信息
- 右键支持删除/标记已读

#### 3.3.3 通知过滤配置 (Settings)

```
┌─────────────────────────────────────┐
│         Notification Settings       │
├─────────────────────────────────────┤
│ 📢 System Notifications             │
│                                     │
│ ☐ SessionStart                      │
│ ☐ UserPromptSubmit                  │
│ ☑ PreToolUse (工具调用前)          │
│ ☑ PostToolUse (工具调用后)         │
│ ☑ Notification (权限请求等)         │
│ ☑ SubagentStart (子代理启动)       │
│ ☑ SubagentStop (子代理结束)        │
│ ☐ SessionEnd                        │
│                                     │
│ 🔔 Notification Style               │
│ ○ Banner   ● Alert   ○ None        │
│                                     │
│ 🔕 Quiet Hours                      │
│ ☐ Enable (22:00 - 08:00)           │
└─────────────────────────────────────┘
```

**默认策略**:
- ✅ `Notification` (permission_prompt) - **默认开启** (高优先级)
- ✅ `SubagentStart` - **默认开启** (追踪子代理)
- ✅ `SubagentStop` - **默认开启** (追踪子代理)
- ✅ `PostToolUse` - **默认开启** (记录执行结果)
- ❌ `SessionStart` - **默认关闭** (低打扰)
- ❌ `SessionEnd` - **默认关闭** (低打扰)
- ❌ `UserPromptSubmit` - **默认关闭** (隐私/低价值)

#### 3.3.4 系统通知 (OS Notification)

```swift
// 通知内容示例
title: "dev-server-01"
subtitle: "Claude Code - Action Required"
body: "Task needs your approval to proceed"
actions: ["View", "Dismiss"]
```

**触发条件**:
1. 收到新消息
2. 事件类型在过滤规则中启用
3. 不在勿扰时段
4. 应用有通知权限

---

## 4. 实现思路概要

### 4.1 服务端实现 (Shell)

#### 4.1.1 Claude Code Hook 配置

Claude Code 的 Hook 配置存储在 `~/.claude/settings.json` 文件中，使用标准的 Hook 事件名称：

```json
// ~/.claude/settings.json
{
  "hooks": {
    "PreToolUse": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "~/.claude/hooks/claude-notify.sh"
          }
        ]
      }
    ],
    "PostToolUse": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "~/.claude/hooks/claude-notify.sh"
          }
        ]
      }
    ],
    "Notification": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "~/.claude/hooks/claude-notify.sh"
          }
        ]
      }
    ],
    "SubagentStart": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "~/.claude/hooks/claude-notify.sh"
          }
        ]
      }
    ],
    "SubagentStop": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "~/.claude/hooks/claude-notify.sh"
          }
        ]
      }
    ],
    "SessionStart": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "~/.claude/hooks/claude-notify.sh"
          }
        ]
      }
    ],
    "SessionEnd": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "~/.claude/hooks/claude-notify.sh"
          }
        ]
      }
    ]
  }
}
```

> **注意**: Hook 脚本从 stdin 接收完整的 JSON 输入，脚本内通过解析 `hook_event_name` 字段来区分不同事件类型。

#### 4.1.2 安装脚本

```bash
#!/bin/bash
# install.sh

echo "Installing Claude Notifier..."

# 1. 创建 Hook 脚本目录并复制通知脚本
mkdir -p ~/.claude/hooks
cp claude-notify.sh ~/.claude/hooks/claude-notify.sh
chmod +x ~/.claude/hooks/claude-notify.sh

# 2. 添加 Shell 函数到 .zshrc
cat >> ~/.zshrc << 'EOF'

# Claude Notifier Functions
claude-link() {
    if [ -z "$1" ]; then
        echo "Usage: claude-link <channel-id>"
        return 1
    fi
    mkdir -p ~/.claude
    echo "$1" > ~/.claude/current_channel
    echo "✓ Linked to channel: $1"
    echo "  Subscribe: https://ntfy.sh/$1"
}

EOF

# 3. 配置 Claude Code Hooks（使用标准格式）
mkdir -p ~/.claude
cat > ~/.claude/settings.json << 'EOF'
{
  "hooks": {
    "PreToolUse": [{ "hooks": [{ "type": "command", "command": "~/.claude/hooks/claude-notify.sh" }] }],
    "PostToolUse": [{ "hooks": [{ "type": "command", "command": "~/.claude/hooks/claude-notify.sh" }] }],
    "Notification": [{ "hooks": [{ "type": "command", "command": "~/.claude/hooks/claude-notify.sh" }] }],
    "SubagentStart": [{ "hooks": [{ "type": "command", "command": "~/.claude/hooks/claude-notify.sh" }] }],
    "SubagentStop": [{ "hooks": [{ "type": "command", "command": "~/.claude/hooks/claude-notify.sh" }] }],
    "SessionStart": [{ "hooks": [{ "type": "command", "command": "~/.claude/hooks/claude-notify.sh" }] }],
    "SessionEnd": [{ "hooks": [{ "type": "command", "command": "~/.claude/hooks/claude-notify.sh" }] }]
  }
}
EOF

echo "✓ Installation complete!"
echo ""
echo "Next steps:"
echo "1. Run: source ~/.zshrc"
echo "2. Run: claude-link <your-channel-id>"
echo "3. Start using Claude Code!"
```

---

### 4.2 客户端实现 (SwiftUI + Combine)

#### 4.2.1 项目结构

```
ClaudeNotifier/
├── Models/
│   ├── ClaudeEvent.swift           # 数据模型
│   └── NotificationSettings.swift  # 配置模型
├── Services/
│   ├── NtfyService.swift          # 网络层
│   └── NotificationService.swift  # 通知服务
├── ViewModels/
│   └── EventViewModel.swift       # 业务逻辑
├── Views/
│   ├── MenuBarView.swift          # 菜单栏
│   ├── EventListView.swift        # 事件列表
│   └── SettingsView.swift         # 设置面板
└── App/
    └── ClaudeNotifierApp.swift    # 应用入口
```

#### 4.2.2 数据模型 (Model)

```swift
// ClaudeEvent.swift
// 直接映射 Claude Code Hook 的 JSON 结构
struct ClaudeHookEvent: Codable, Identifiable {
    let hookEventName: String      // hook_event_name
    let sessionId: String          // session_id
    let transcriptPath: String     // transcript_path
    let cwd: String               // cwd
    let permissionMode: String    // permission_mode
    let hostname: String          // 发送时添加
    let timestamp: Int            // 发送时添加
    let sourceApp: String         // "claude-code" 发送时添加
    
    // 工具相关字段（PreToolUse/PostToolUse/PostToolUseFailure）
    let toolName: String?
    let toolInput: [String: AnyCodable]?
    let toolResponse: [String: AnyCodable]?
    let toolUseId: String?
    
    // 通知相关字段（Notification）
    let message: String?
    let title: String?
    let notificationType: String?
    
    // 子代理相关字段（SubagentStart/SubagentStop）
    let agentId: String?
    let agentType: String?
    let agentTranscriptPath: String?
    let lastAssistantMessage: String?
    
    // 会话相关字段（SessionStart/SessionEnd）
    let source: String?
    let model: String?
    let reason: String?
    
    enum CodingKeys: String, CodingKey {
        case hookEventName = "hook_event_name"
        case sessionId = "session_id"
        case transcriptPath = "transcript_path"
        case cwd
        case permissionMode = "permission_mode"
        case hostname
        case timestamp
        case sourceApp = "source_app"
        case toolName = "tool_name"
        case toolInput = "tool_input"
        case toolResponse = "tool_response"
        case toolUseId = "tool_use_id"
        case message
        case title
        case notificationType = "notification_type"
        case agentId = "agent_id"
        case agentType = "agent_type"
        case agentTranscriptPath = "agent_transcript_path"
        case lastAssistantMessage = "last_assistant_message"
        case source
        case model
        case reason
    }
    
    var id: String { toolUseId ?? sessionId }
}

// 辅助类型：支持任意 JSON 值
struct AnyCodable: Codable {
    let value: Any
    
    init(_ value: Any) {
        self.value = value
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let string = try? container.decode(String.self) {
            value = string
        } else if let int = try? container.decode(Int.self) {
            value = int
        } else if let double = try? container.decode(Double.self) {
            value = double
        } else if let bool = try? container.decode(Bool.self) {
            value = bool
        } else if let dict = try? container.decode([String: AnyCodable].self) {
            value = dict.mapValues { $0.value }
        } else if let array = try? container.decode([AnyCodable].self) {
            value = array.map { $0.value }
        } else {
            value = NSNull()
        }
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch value {
        case let string as String:
            try container.encode(string)
        case let int as Int:
            try container.encode(int)
        case let double as Double:
            try container.encode(double)
        case let bool as Bool:
            try container.encode(bool)
        case let dict as [String: Any]:
            try container.encode(dict.mapValues { AnyCodable($0) })
        case let array as [Any]:
            try container.encode(array.map { AnyCodable($0) })
        default:
            try container.encodeNil()
        }
    }
}
```

#### 4.2.3 网络层 (Service)

```swift
// NtfyService.swift
class NtfyService: ObservableObject {
    @Published var events: [ClaudeEvent] = []
    private var channelId: String
    private var cancellables = Set<AnyCancellable>()
    
    func startListening() {
        // 使用 Server-Sent Events (SSE) 进行实时监听
        let url = URL(string: "https://ntfy.sh/\(channelId)/json?since=all")!
        
        URLSession.shared.dataTaskPublisher(for: url)
            .map(\.data)
            .decode(type: ClaudeEvent.self, decoder: JSONDecoder())
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { _ in },
                receiveValue: { [weak self] event in
                    self?.handleNewEvent(event)
                }
            )
            .store(in: &cancellables)
    }
    
    private func handleNewEvent(_ event: ClaudeEvent) {
        // 去重逻辑
        guard !events.contains(where: { $0.timestamp == event.timestamp }) else {
            return
        }
        events.append(event)
    }
}
```

#### 4.2.4 业务逻辑 (ViewModel)

```swift
// EventViewModel.swift
class EventViewModel: ObservableObject {
    @Published var events: [ClaudeHookEvent] = []
    @AppStorage("notifyOnSessionStart") var notifyOnSessionStart = false
    @AppStorage("notifyOnUserPromptSubmit") var notifyOnUserPromptSubmit = false
    @AppStorage("notifyOnPreToolUse") var notifyOnPreToolUse = true
    @AppStorage("notifyOnPostToolUse") var notifyOnPostToolUse = true
    @AppStorage("notifyOnNotification") var notifyOnNotification = true
    @AppStorage("notifyOnSubagentStart") var notifyOnSubagentStart = true
    @AppStorage("notifyOnSubagentStop") var notifyOnSubagentStop = true
    @AppStorage("notifyOnSessionEnd") var notifyOnSessionEnd = false
    
    private let ntfyService = NtfyService()
    private let notificationService = NotificationService()
    
    func processEvent(_ event: ClaudeHookEvent) {
        events.append(event)
        
        // 根据 hook_event_name 过滤并决定是否发送通知
        let shouldNotify: Bool
        switch event.hookEventName {
        case "SessionStart": shouldNotify = notifyOnSessionStart
        case "UserPromptSubmit": shouldNotify = notifyOnUserPromptSubmit
        case "PreToolUse": shouldNotify = notifyOnPreToolUse
        case "PostToolUse": shouldNotify = notifyOnPostToolUse
        case "Notification": shouldNotify = notifyOnNotification
        case "SubagentStart": shouldNotify = notifyOnSubagentStart
        case "SubagentStop": shouldNotify = notifyOnSubagentStop
        case "SessionEnd": shouldNotify = notifyOnSessionEnd
        default: shouldNotify = false
        }
        
        if shouldNotify {
            notificationService.sendNotification(for: event)
        }
    }
}
```

#### 4.2.5 UI 层 (View)

```swift
// ClaudeNotifierApp.swift
@main
struct ClaudeNotifierApp: App {
    @StateObject private var viewModel = EventViewModel()
    
    var body: some Scene {
        MenuBarExtra {
            EventListView(viewModel: viewModel)
        } label: {
            MenuBarIconView(viewModel: viewModel)
        }
    }
}
```

---

## 5. 部署与使用

### 5.1 服务端部署

```bash
# 1. 克隆仓库
git clone https://github.com/your-repo/claude-notifier.git
cd claude-notifier

# 2. 运行安装脚本
chmod +x install.sh
./install.sh

# 3. 配置通知通道
source ~/.zshrc
claude-link my-unique-channel-id
```

### 5.2 客户端安装

```bash
# 1. 下载 macOS 应用
# 从 GitHub Releases 下载 ClaudeNotifier.dmg

# 2. 安装应用
# 拖拽到 Applications 文件夹

# 3. 首次运行配置
# - 授予通知权限
# - 输入与服务端相同的 Channel ID
# - 配置通知偏好
```

---

## 6. 安全与隐私

### 6.1 数据安全

- ✅ **无敏感数据**: JSON Payload 不包含代码内容或密钥
- ✅ **匿名通道**: ntfy.sh 无需注册，Channel ID 即密钥
- ✅ **临时存储**: 消息在 ntfy.sh 保留 12 小时后自动删除

### 6.2 隐私保护

- ✅ **本地过滤**: 敏感信息过滤在客户端完成
- ✅ **可选加密**: 未来版本支持端到端加密 (AES-256)
- ✅ **Channel 独占**: 使用 UUID 作为 Channel ID，防止信道劫持

---

## 7. 未来规划

### 7.1 短期目标 (v1.1)

- [ ] 支持 Windows/Linux 客户端
- [ ] 消息端到端加密
- [ ] 自定义通知声音

### 7.2 长期目标 (v2.0)

- [ ] 多服务器聚合视图
- [ ] 历史消息持久化
- [ ] Webhook 集成 (Slack/Discord/钉钉)
- [ ] Web Dashboard

---

## 8. 参考资料

- [ntfy.sh 官方文档](https://ntfy.sh/)
- [Claude Code Hooks API](https://docs.anthropic.com/claude-code/hooks)
- [macOS UserNotifications Framework](https://developer.apple.com/documentation/usernotifications)
- [SwiftUI MenuBarExtra](https://developer.apple.com/documentation/swiftui/menubarextra)

---

## 附录 A: 故障排查

### A.1 服务端问题

**问题**: 消息发送失败

```bash
# 检查网络连接
curl -I https://ntfy.sh

# 测试手动发送
curl -X POST "https://ntfy.sh/test-channel" \
    -H "Content-Type: application/json" \
    -d '{"message": "test"}'
```

**问题**: Channel ID 未配置

```bash
# 检查配置文件
cat ~/.claude/current_channel

# 重新配置
claude-link your-channel-id
```

### A.2 客户端问题

**问题**: 收不到通知

1. 检查系统通知权限 (系统偏好设置 → 通知)
2. 验证 Channel ID 与服务端一致
3. 检查网络连接状态

---

## 附录 B: API 接口文档

### B.1 ntfy.sh REST API

#### 发送消息

```http
POST /your-channel-id
Host: ntfy.sh
Content-Type: application/json

{
  "event_type": "Error",
  "hostname": "server-01",
  "timestamp": 1715000000,
  "message": "Build failed"
}
```

#### 订阅消息 (SSE)

```http
GET /your-channel-id/json?since=all
Host: ntfy.sh
Accept: text/event-stream
```

响应格式:

```
data: {"event_type":"Start","hostname":"server-01",...}

data: {"event_type":"Stop","hostname":"server-01",...}
```

---

**文档结束**
