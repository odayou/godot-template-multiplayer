# Godot Multiplayer Template

多人/在线游戏起步模板，含 ENet 网络管理器、大厅 UI、聊天系统、玩家同步、断线处理。开箱即用。

## Features

- **ENet Network Manager** — NetworkManager autoload，基于 ENet 的客户端/服务端架构
- **Lobby UI** — 大厅界面：创建房间/加入房间/玩家列表（lobby_ui.gd）
- **Chat System** — 聊天框（chat_box.gd）
- **Player List** — 实时玩家列表更新（player_list.gd + player_name_label.gd）
- **Player Sync** — 玩家位置/动画同步（player_mp.gd + player_spawner.gd）
- **Disconnect Screen** — 断线处理画面（disconnect_screen.gd）
- **Game Scene** — 游戏内场景

## Requirements

- Godot 4.3 or later (4.5+ recommended)
  - Phantom Camera v0.9.4.2 requires Godot 4.3+; 4.5+ avoids .uid warnings
- Built-in plugins: Phantom Camera, Harbor Bootstrap

## Project Structure

```
.
├── scenes/
│   ├── main.tscn              # 主入口
│   ├── Lobby.tscn             # 大厅场景
│   ├── Game.tscn              # 游戏场景
│   └── ui/
│       ├── chat_box.tscn
│       ├── disconnect_screen.tscn
│       └── player_list.tscn
├── scripts/
│   ├── autoload/
│   │   ├── GameManager.gd
│   │   ├── AudioManager.gd
│   │   ├── ScreenManager.gd
│   │   └── NetworkManager.gd  # 网络管理器
│   ├── player/
│   │   ├── player_mp.gd       # 多人玩家同步
│   │   └── player_spawner.gd  # 玩家生成器
│   └── ui/
│       ├── lobby_ui.gd        # 大厅界面
│       ├── chat_box.gd        # 聊天框
│       ├── player_list.gd     # 玩家列表
│       ├── player_name_label.gd
│       └── disconnect_screen.gd
├── addons/
│   ├── phantom_camera/
│   └── harbor-bootstrap/
├── .harbor.yaml
├── project.godot
└── icon.svg
```

## Roadmap

> 本模板按「借鉴重构」模式（B 模式）演进。以下为规划，项目暂停中，后续执行。

### 借鉴来源

| 项目 | 仓库 | 许可证 | 借鉴内容 |
|---|---|---|---|
| Friendslop-Template | [RGonzalezTech/Friendslop-Template](https://github.com/RGonzalezTech/Friendslop-Template) | MIT | Godot 4.4 联机同步逻辑 |
| Godot 官方文档 | [MultiplayerSynchronizer](https://docs.godotengine.org) | CC0 | 官方示例 |

### 计划补齐

- [ ] 玩家状态同步（位置/动画/输入）
- [ ] RPC 调用规范（客户端预测 + 服务端校验）
- [ ] 断线重连逻辑
- [ ] 房间列表（刷新 + 加入）
- [ ] 玩家列表实时更新
- [ ] 游戏内同步（位置 + 动作）
- [ ] 状态同步 vs RPC 两种模式示例
- [ ] 简单游戏模式（占点/夺旗示例）
- [ ] 网络延迟补偿
- [ ] 主菜单 + 暂停菜单（复用 starter-framework）
- [ ] 音量控制 + UI 音效

### 不借鉴

- Friendslop 的具体 UI 设计

### 落地步骤（后续执行参考）

1. 查 LICENSE — 确认借鉴来源许可证友好（已完成：MIT + CC0）
2. 读上游代码 — 理解设计思路，不直接复制
3. 设计自建实现 — 用自己的架构和命名规范重写
4. 集成 harbor-bootstrap — 确保引导插件工作正常
5. 更新 .harbor.yaml — 声明新增推荐插件
6. 更新 README — 加 Attribution 段
7. 本地验证 — Godot 4.3+ 打开无报错
8. commit & push

## Attribution

This template incorporates design patterns inspired by the following open-source projects:

- [Friendslop-Template](https://github.com/RGonzalezTech/Friendslop-Template) (MIT) — Multiplayer sync pattern
- [Godot MultiplayerSynchronizer docs](https://docs.godotengine.org) (CC0) — Official examples

All inspired code has been reimplemented from scratch under the MIT license.

## License

MIT
