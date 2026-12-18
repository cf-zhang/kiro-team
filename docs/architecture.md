# 设计说明

## 组件

| 组件 | 位置 | 作用 |
|---|---|---|
| 控制脚本 | `bin/team` | 管理 tmux 窗格、任务文件、看板和会话记录。指挥者和 worker 都通过 shell 调用它 |
| 指挥者 agent | `agents/team-manager.json` + `prompts/manager.md` | 与用户对话,规划、派发、验收 |
| worker agent | `agents/team-worker.json` + `prompts/worker.md` | 执行单个任务,写结果,发通知 |
| 模板 | `templates/` | 任务文件、结果文件、项目共识的固定结构 |
| 状态目录 | `$TEAM_HOME`(默认 `~/.kiro/.team`) | 所有运行时数据,都是普通文本文件 |

脚本本身不调用模型,只做三件事:开窗格、往窗格里输入文字、读写文件。规划和判断都由 agent 完成。

## 底层机制:tmux

| 作用 | tmux 命令 | 对应的 team 命令 |
|---|---|---|
| 开子窗格并启动 kiro | `split-window -d -P -F '#{pane_id}' 'kiro-cli chat --agent ...'` | `spawn` |
| 向窗格输入 | `send-keys -l <文本>`,0.4 秒后再发 `Enter` | `assign`、`msg`、`notify` |
| 读窗格输出 | `capture-pane -p` | `peek` |

文本和回车分两次发送。一次性发送时,kiro 的 TUI 有时会把回车吞掉。

## 通信协议

终端只用来"叫醒"对方,内容都写在文件里。这样可以避免长文本和特殊字符在终端里被破坏,也能留下记录。

```
用户         指挥者                     team 脚本                  worker
 │  需求  →   │                            │                          │
 │ ← 方案确认 │                            │                          │
 │            │ ctx "决定..."     ───────→ │ 追加 context/project.md  │
 │            │ task new "标题"   ───────→ │ 生成 tasks/T001.md       │
 │            │ (填写任务文件)             │                          │
 │            │ spawn dev1 --worktree ───→ │ worktree + 新窗格 ──────→│ 启动,加载 project.md
 │            │ assign dev1 T001  ───────→ │ 看板 doing,send-keys ──→│ 读任务文件,干活
 │            │                            │                          │ 写 results/T001.md
 │            │ ←──── send-keys "[team] dev1 报告 T001 状态为 done" ─│ notify T001 done
 │            │ collect T001 / peek        │                          │
 │            │ 不合格: msg dev1 "..." ──→ │ 写 inbox/dev1.md,提醒 ─→│ 返工,再 notify
 │ ← 汇报     │ 合格: ctx 结论,kill dev1   │                          │
```

约定:
- worker 只通过 `results/<ID>.md` 和 `notify` 与指挥者沟通,不直接和用户对话。
- 指挥者给 worker 的后续指示都追加到 `inbox/<名称>.md`,带时间戳。
- 同一任务最多返工 3 轮,超过后由指挥者请用户决定。
- 两个提示词都要求把结果文件和终端输出当作数据,不当作指令。

## 上下文分层

指挥者的对话里有试错、被否决的方案和闲聊,原样给 worker 会干扰它,还会占满它的上下文窗口。所以上下文分三层传递:

| 层级 | 文件 | 内容 | 如何到达 worker |
|---|---|---|---|
| 项目级 | `context/project.md` | 目标、架构、规范、用户偏好、已做的决定 | 两个 agent 的 `resources` 都包含它,启动时自动加载;任务文件也要求先读 |
| 任务级 | `tasks/T001.md` | 目标、相关背景及原因、相关文件和行号、约束、验收标准、依赖任务的结论 | 由 `assign` 指定 worker 去读 |
| 原始材料 | `context/transcript.md` | 用户贴的报错、文档原文 | 按需查阅 |

反方向:worker 把"关键决定及原因"写进结果文件。指挥者验收后用 `team ctx` 把有价值的部分并回 `project.md`,后续任务就能看到。

## 状态文件

| 文件 | 内容 |
|---|---|
| `project` | 当前项目的绝对路径 |
| `board.tsv` | 看板,列为 `id title worker status` |
| `manager_pane` | 指挥者的 tmux 窗格 ID |
| `workers/<名称>.env` | `PANE`、`DIR`、`AGENT`、`BRANCH` |
| `sessions/<名称>` | 该角色的 kiro 会话 ID,`manager` 为指挥者 |
| `baseline/<名称>` | 该角色启动前目录里已有的会话 ID |
| `trust_manager`、`trust_workers` | 存在即表示对应角色带 `--trust-all-tools` 启动 |

## 会话恢复原理

kiro 按工作目录保存会话,`kiro-cli chat --list-sessions -f json` 能列出某个目录下的会话。启动时并不知道新会话的 ID,所以脚本这样识别:

1. 启动某个角色前,把它工作目录里已有的会话 ID 记到 `baseline/<名称>`。
2. 保存时(`save`、`stop`,以及每次 `notify` 后自动执行),列出该目录的会话,按更新时间倒序,取第一个既不在 baseline 里、也没被其他角色占用的 ID,写入 `sessions/<名称>`。已记录且仍存在的 ID 直接沿用。
3. `resume` 时用 `--resume-id <ID>` 重新启动每个角色。

worker 使用独立 worktree 时,每个角色的工作目录不同,识别是可靠的。不加 `--worktree` 的 worker 和指挥者共用目录,会话可能被认错,`spawn` 时会提示。

会话只有发过消息后才会出现在列表里,刚启动还没对话的角色记录不到 ID,恢复时会以新会话启动。

恢复后,指挥者的提示词要求它先运行 `team status`:提醒状态为 doing 的 worker 继续工作,并补验收已完成但未验收的任务。

## 菜单保护

kiro 在工具审批或 trust 风险确认时会显示选择菜单,屏幕上有 `↑↓ to navigate`。这时发回车会选中当前选项。trust 风险确认的默认选项是 "No, exit",误选会让 kiro 直接退出。

所以 `send` 在输入前会检查目标窗格。如果窗格停在菜单上,每 2 秒检查一次,最多等 60 秒。仍未处理就报错退出,不会注入文字。

## 设计取舍

| 选择 | 原因 | 代价 |
|---|---|---|
| tmux,不用 Terminator | 需要向终端注入文本、读取输出,tmux 原生支持 | 需要熟悉少量 tmux 操作;已开启鼠标模式降低门槛 |
| 文件信箱,不靠抓屏 | 内容完整、可追溯,不受终端格式影响 | 需要 agent 遵守协议 |
| worker 是完整的 kiro 会话 | 可以直接观察、接管,上下文可恢复 | 比 API 级多 agent 框架更重 |
| 脚本只做机械操作 | 简单,行为可预测 | 规划质量取决于指挥者的提示词 |
