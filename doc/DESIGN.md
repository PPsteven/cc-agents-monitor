Claude Code 远程状态同步方案 (Remote Notifier) 开发需求文档
1. 项目概述
目标：解决开发者在远程服务器运行 Claude Code 时，无法及时获知任务状态（特别是需要授权/报错）的问题。通过构建一套轻量级的跨网通知系统，实现“远程无感触发，本地精准通知”。

核心原则：

全量上报：服务端不进行业务判断，上报所有生命周期事件。
按需通知：客户端负责过滤逻辑，用户可自定义打扰级别。
极速配置：支持多用户/多环境，通过一行命令秒级切换通知通道。
2. 系统架构
采用 Pub/Sub (发布/订阅) 模型，解耦发送端与接收端。

发送端 (Remote Server): Claude Code Hook -> Shell 脚本 -> 动态读取 Channel ID -> HTTP POST。
中转层 (Broker): ntfy.sh (基于 HTTP 的消息总线)。
接收端 (macOS Client): 原生菜单栏应用 -> 轮询/监听 -> 状态机过滤 -> 本地通知。
3. 详细功能需求
3.1 服务端 (Remote Linux)
核心需求：动态 Channel 配置与全量数据发送

Hook 触发器：
监听 Claude Code 的 Start, Notification (Auth), Error, Stop 四种状态。
统一调用入口脚本 ~/claude-notify.sh。
动态通道配置 (关键)：
脚本逻辑：脚本不硬编码 Channel ID。运行时读取 ~/.claude/current_channel 文件获取目标 ID。
快速切换工具：提供 Shell 函数 claude-link <ID>，用于快速写入上述配置文件，实现“一键换号”。
数据发送：
将事件打包为 JSON。
通过 curl 发送至 ntfy.sh/<ID>。
性能要求：必须静默运行（& 后台执行），设置超时（如 3s），绝不阻塞 Claude 主进程。
3.2 通信协议 (JSON Payload)
服务端发送给 ntfy 的 Body 必须包含以下字段，供客户端解析：

JSON

{
  "event_type": "Start | ActionRequired | Error | Stop",  // 事件类型
  "hostname": "dev-server-01",                          // 来源机器
  "timestamp": 1715000000,                                // 发生时间
  "message": "详细日志或提示语"                           // 展示文案
}
3.3 客户端 (macOS Native App)
核心需求：状态监控与通知管理

菜单栏交互 (Menu Bar)：
常驻图标：显示应用状态（连接中/断开），若有未处理的高优事件（如 Error），图标应有视觉变化（如变红）。
任务列表 (List)：点击图标展开 Popover 窗口，显示最近收到的 N 条消息记录（包括 Hostname、时间、状态图标）。
通知过滤配置 (Settings)：
提供开关面板，允许用户独立控制以下事件是否触发系统弹窗：
 任务启动 (Start)
 需要授权 (ActionRequired) - 默认开启
 发生错误 (Error) - 默认开启
 任务结束 (Stop)
系统通知 (OS Notification)：
当收到消息且符合上述过滤规则时，调用 macOS UserNotifications 框架弹出通知。
通知标题显示 Hostname，内容显示 Message。
4. 实现思路概要
4.1 服务端实现 (Shell)
配置文件：利用 ~/.claude/config.json 配置 Hooks。
执行脚本：
编写 claude-notify.sh。
逻辑：if [ -f ~/.claude/current_channel ]; then topic=$(cat ...); curl ...; fi。
便捷指令：
在 .zshrc 中注册 alias 或 function，实现 echo "$1" > ~/.claude/current_channel 的逻辑。
4.2 客户端实现 (SwiftUI + Combine)
数据模型 (Model)：定义 ClaudeEvent 结构体 (Codable)。
网络层 (Service)：
使用 URLSession 对 https://ntfy.sh/<TOPIC>/json?since=... 进行轮询 (Polling) 或长连接 (Streaming)。
解析 JSON Stream，去重（基于 Timestamp）。
业务逻辑 (ViewModel)：
维护一个 published 的 events 数组供 UI 渲染。
监听新事件，读取 UserDefaults 中的过滤设置，决定是否调用 UNUserNotificationCenter。
UI 层 (View)：
使用 MenuBarExtra 构建无窗口应用。
使用 List 或 VStack 展示历史记录。