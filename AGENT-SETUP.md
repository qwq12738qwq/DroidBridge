# Connect an AI agent / 接入 AI 智能体

This fork is root-only. Open **Agent connection → Local MCP**, turn it on, and tap **Copy setup prompt**. It copies the root prompt below with your endpoint and access token filled in.

本分支只保留 Root 版。在 App 中打开 **智能体连接 → 本地 MCP**，打开开关后点 **复制安装提示词**。复制出来的 Root 提示词已经填好端点和访问令牌。

The root prompt has no `adb` step. To reach the phone from another device, use the phone's Remote connection (Tailscale or a custom tunnel) or configure a reachable LAN endpoint in the app. The root toolset is `context`, `filesystem`, `command`, `visual`, `android`, `automation`, `task_control`; it has no `network` tool. Screen control uses screenshots and coordinate input without an accessibility tree.

Root 提示词不包含 `adb` 步骤。要从其他设备访问手机，请使用手机的远程连接（Tailscale 或自定义隧道），或在 App 中配置可访问的局域网端点。Root 工具集为 `context`、`filesystem`、`command`、`visual`、`android`、`automation`、`task_control`，没有 `network` 工具。屏幕操作使用截图和坐标输入，不读取无障碍控件树。

## English

```text
Connect yourself to DroidBridge Root, the MCP server on my rooted Android phone.

Server name: droidbridge
URL: http://127.0.0.1:<PORT>/mcp (Streamable HTTP)
Header: Authorization: Bearer <TOKEN>

Port: <PORT>. If you are not on the phone itself, ask me to connect through the phone's Remote connection or a LAN endpoint.

1. Add the server to your own MCP client's configuration as a remote HTTP server with this URL and header, the way that client's current documentation or its `mcp add --help` describes. It uses no OAuth: if the client tries OAuth for remote servers, turn that off for this server.
2. This root server exposes exactly these tools: context, filesystem, command, visual, android, automation, task_control. It has no network tool. Screen work uses screenshots and coordinate input; there is no accessibility-tree or node mode.
3. Call the droidbridge tool `context` with {"action": "status", "input": {}} and tell me the readiness it reports. If the new server's tools only appear after a restart, tell me to restart you, and make that call once I have.

The token gives access to my phone: keep it only in that MCP configuration and do not repeat it back to me.
```

## 简体中文

```text
请把你自己接入卓爱桥 Root（DroidBridge Root），它是我已 Root 的 Android 手机上的 MCP 服务。

服务名称：droidbridge
地址：http://127.0.0.1:<PORT>/mcp（Streamable HTTP）
请求头：Authorization: Bearer <TOKEN>

端口：<PORT>。如果你不是运行在这台手机上，请让我通过手机的远程连接或局域网端点接入。

1. 按你所用 MCP 客户端当前文档或它的 `mcp add --help`，把这个服务作为远程 HTTP 服务加进你自己的配置，填上面的地址和请求头。它不使用 OAuth；如果你的客户端默认对远程服务走 OAuth，请对这个服务关掉。
2. 这个 Root 服务只提供这些工具：context、filesystem、command、visual、android、automation、task_control。它没有 network 工具。屏幕操作只使用截图和坐标输入，没有无障碍控件树或节点模式。
3. 调用 droidbridge 的 `context` 工具，参数 {"action": "status", "input": {}}，然后告诉我它报告的就绪状态。如果新加的服务要重启后才能用，请告诉我重启你，等我重启后再调用。

这个令牌可以访问我的手机：只把它保存在这份 MCP 配置里，不要在回复里重复给我。
```
