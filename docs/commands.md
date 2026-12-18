# 命令速查

下文的 `team` 指 `~/.kiro/.team/bin/team`。用 `./install.sh --alias` 安装后就可以直接输入 `team`。`team help` 可查看内置用法。

## 启动与恢复(你自己用)

| 命令 | 作用 |
|---|---|
| `team start ~/项目` | 新开团队,主窗口启动指挥者 |
| `team start --trust-manager ~/项目` | 指挥者免确认 |
| `team start --trust-workers ~/项目` | worker 免确认 |
| `team start --trust-all ~/项目` | 指挥者和 worker 都免确认 |
| `team start --no-trust ~/项目` | 清除保存的免确认设置 |
| `team start --fresh ~/项目` | 丢弃上次遗留的会话记录,重新开始 |
| `team stop` | 保存会话 ID 并关闭 tmux 会话 |
| `team resume` | 恢复指挥者和所有 worker 的上下文 |
| `team save` | 只保存会话 ID,不关闭 |
| `team status` | 看任务看板和 worker 状态 |
| `team init [目录]` | 只初始化状态目录,`start` 会自动调用 |

- trust 设置会保存在 `TEAM_HOME` 里,之后的 `start` 和 `resume` 不带参数也会沿用。
- 带 trust 选项启动时,kiro 会弹出风险确认,默认选项是 "No, exit",要用方向键选 "Yes"。
- `start` 发现上次的状态没清理时会拒绝启动,这时用 `resume` 恢复,或者加 `--fresh`。
- `resume` 时 tmux 会话还在的话,只补建丢失的窗格。

## 分派与协作(主要由指挥者执行,你也可以手动用)

| 命令 | 作用 |
|---|---|
| `team spawn dev1 --worktree` | 新建 worker,使用独立分支 `team/dev1` |
| `team spawn rev1 --agent my-reviewer` | 用其他 agent 配置启动 worker |
| `team task new "标题"` | 从模板创建任务文件,打印路径 |
| `team assign dev1 T001` | 把任务派给 worker,看板状态变为 doing |
| `team msg dev1 "内容"` | 把指示写进 `inbox/dev1.md` 并提醒 worker 阅读 |
| `team peek dev1 [行数]` | 看 worker 窗格最近的输出,默认 60 行 |
| `team collect T001` | 读取任务结果 |
| `team ctx "内容"` | 追加一条带日期的项目共识 |
| `team kill dev1` | 关闭 worker,分支和 worktree 保留 |
| `team killall` | 关闭所有 worker |
| `team notify T001 done` | worker 通知指挥者(由 worker 执行) |

`notify` 的状态取值:

| 状态 | 含义 |
|---|---|
| `done` | 全部验收标准满足 |
| `blocked` | 缺信息或依赖 |
| `failed` | 尝试后无法完成 |
| `question` | 需要指挥者决定 |

## tmux 操作

团队会话默认开启鼠标模式并显示窗格标题。这些设置只作用于 `team` 会话,不改 `~/.tmux.conf`。

| 操作 | 按键 |
|---|---|
| 切换窗格 | 鼠标点击 |
| 翻看历史 | 滚轮,`q` 退出 |
| 调整窗格大小 | 拖动边框 |
| 放大 / 还原当前窗格 | `Ctrl-b` `z` |
| 离开但不关闭 | `Ctrl-b` `d` |
| 回到团队 | `tmux attach -t team` |
| 复制到系统剪贴板 | 按住 Shift 拖选 |

## 文件位置

| 内容 | 路径 |
|---|---|
| 项目共识(所有 agent 启动时加载) | `~/.kiro/.team/context/project.md` |
| 关键对话原文 | `~/.kiro/.team/context/transcript.md` |
| 任务文件 | `~/.kiro/.team/tasks/T001.md` |
| 结果文件 | `~/.kiro/.team/results/T001.md` |
| 给 worker 的追加指示 | `~/.kiro/.team/inbox/<名称>.md` |
| 看板 | `~/.kiro/.team/board.tsv` |
| worker 的工作目录 | `~/.kiro/.team/worktrees/<名称>` |
| 模板 | `~/.kiro/.team/templates/` |
| 角色提示词 | `~/.kiro/.team/prompts/manager.md`、`worker.md` |
| agent 配置 | `~/.kiro/agents/team-manager.json`、`team-worker.json` |

## 合并与清理(在项目目录执行)

```bash
git log --oneline master..team/dev1     # 看分支提交
git diff master...team/dev1             # 看改动
git merge team/dev1                     # 合并
git worktree remove ~/.kiro/.team/worktrees/dev1
git branch -d team/dev1
```

## 换一个项目

状态目录同一时间只对应一个项目。换项目前:

```bash
team stop                                  # 或 team killall 后关掉 tmux
# 处理完上一个项目的 team/* 分支和 worktree 后
cd ~/.kiro/.team && rm -f board.tsv tasks/* results/* inbox/* context/*
team start --fresh ~/新项目
```

## 常对指挥者说的话

- "先把方案告诉我,我确认后再派发"
- "汇报每个任务的结果和分支"
- "让 dev1 补上……"
- "把这个决定记到项目共识里"
- "合并 team/dev1 到 master"(合并前它会再问你一次)
