# kiro-team

在 tmux 里组建一支 [Kiro CLI](https://kiro.dev/docs/cli/) agent 团队。主窗格里的**指挥者**是唯一和你对话的 agent。它负责澄清需求、拆分任务、开子窗格启动 **worker**、分派任务、验收结果并向你汇报。每个 worker 都是一个真实的 `kiro-cli chat` 会话,你可以随时切过去观察或接管。

```
┌──────────────────────────┬───────────────────────┐
│ manager(指挥者)          │ dev-test(worker)      │
│                          │                       │
│  你 ⇄ 指挥者              ├───────────────────────┤
│  拆任务 / 派发 / 验收      │ dev-docs(worker)      │
│                          │                       │
└──────────────────────────┴───────────────────────┘
      ▲ team notify(完成通知)     │ team assign / msg(派任务、返工)
      └────────── 共享文件信箱 ~/.kiro/.team ──────────┘
```

## 功能

- **一个入口**:只和指挥者对话,由它管理整个团队。
- **双向通信**:指挥者用 `assign`、`msg` 派任务和追加指示。worker 完成后用 `notify` 主动通知指挥者。内容都放在文件里,终端只负责"叫醒"对方。
- **上下文传递**:项目共识存放在 `project.md`,所有 agent 启动时自动加载。每个任务文件带有该任务需要的背景、相关文件和验收标准。worker 的结论经指挥者验收后并回项目共识。
- **隔离**:每个 worker 可以使用独立的 `git worktree` 和 `team/<名称>` 分支,互不覆盖。合并前指挥者会先征求你的同意。
- **停止与恢复**:`team stop` 会记录每个会话的 ID,`team resume` 用 `kiro-cli chat --resume-id` 恢复指挥者和所有 worker 的上下文。
- **权限可控**:默认只自动放行只读操作和团队协议命令。`--trust-*` 选项可按角色开启 `--trust-all-tools`。

## 环境要求

| 依赖 | 已验证版本 |
|---|---|
| Linux + bash | Ubuntu, bash 5 |
| tmux | 3.4 |
| kiro-cli | 2.30.0 |
| git | 用于 worktree |
| python3 | 用于解析会话列表 |

## 安装

```bash
git clone git@github.com:cf-zhang/kiro-team.git
cd kiro-team
./install.sh --alias        # --alias 会在 ~/.bashrc 里加上 team 别名
source ~/.bashrc
```

安装内容:
- `~/.kiro/.team/`:控制脚本 `bin/team`、提示词、模板、速查表 `CHEATSHEET.md`。
- `~/.kiro/agents/team-manager.json`、`team-worker.json`:两个 agent 配置。

`install.sh` 可以重复运行。内容有变化的文件会先备份为 `*.bak.<时间>`,看板、任务、会话记录等运行时状态不会被改动。安装到其他位置可设置 `TEAM_HOME=/绝对路径 ./install.sh`。

## 快速开始

```bash
team start ~/你的项目
```

然后在主窗格里对指挥者说:

```
给 calc.py 写单元测试并修复发现的 bug,另外写一份 README。
拆成并行任务分给两个 worker,先把方案告诉我,我确认后再派发。
```

完整的演示流程(含示例项目)见 [docs/tutorial.md](docs/tutorial.md)。

## 文档

| 文档 | 内容 |
|---|---|
| [docs/tutorial.md](docs/tutorial.md) | 上手教程:用示例项目走一遍完整流程 |
| [docs/commands.md](docs/commands.md) | 命令速查:team 命令、tmux 操作、文件位置、合并分支 |
| [docs/architecture.md](docs/architecture.md) | 设计:组件、通信协议、上下文分层、会话恢复原理 |
| [docs/configuration.md](docs/configuration.md) | 配置:环境变量、agent 配置、权限与 trust、自定义角色 |
| [docs/troubleshooting.md](docs/troubleshooting.md) | 已知问题与排查 |
| [CHANGELOG.md](CHANGELOG.md) | 版本记录 |

## 仓库结构

```
bin/team                 控制脚本(所有子命令)
install.sh               安装脚本
agents/                  kiro agent 配置(team-manager、team-worker)
prompts/                 指挥者和 worker 的系统提示词,含通信协议
templates/               任务、结果、项目共识模板
examples/create-demo.sh  生成教程用的示例项目
docs/                    文档
```

仓库里的文件用 `__TEAM_HOME__` 作为路径占位符,`install.sh` 安装时会替换成实际路径。

## 已知限制

- 同一时间只管理一个项目,状态都放在同一个 `TEAM_HOME` 下。
- 通信基于 `tmux send-keys` 向终端输入文本。worker 正停在确认菜单上时,消息会等待最多 60 秒,超时就放弃发送。
- worker 用 `&&` 串联的命令不匹配自动放行规则,会停下来等你确认。

更多见 [docs/troubleshooting.md](docs/troubleshooting.md)。
