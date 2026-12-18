# 已知问题与排查

## 启动后 kiro 立刻退出,tmux 会话消失

**原因**:带 trust 选项启动时,kiro 会弹出风险确认菜单,默认选项是 "No, exit"。按回车或误发了回车,就会退出。

**处理**:重新 `team start`(或 `team resume`)后,用方向键选 "Yes, I accept"(仅本次)或 "Yes, and don't ask again"(以后不再询问)。如果 `start` 提示有遗留状态,按提示选 `resume` 或加 `--fresh`。

## `team: 窗格 %N 停在选择菜单上,未发送`

**原因**:目标窗格正在等你确认(工具审批或 trust 风险确认)。脚本等了 60 秒仍未处理,为了不误选菜单项,放弃了发送。

**处理**:切到该窗格处理菜单,然后重新执行原来的命令。如果是 worker 的 `notify` 失败,结果文件已经写好,可以直接告诉指挥者去 `team collect`。

## worker 经常停下来等确认

**原因**:worker 把多条命令用 `&&` 串成一条(例如 `python3 x.py && git add . && git commit ...`),整条命令不匹配 `allowedCommands` 里的单条规则。

**处理**,任选其一:
- 在 worker 窗格里批准。选 "Trust, always allow in this session" 可以在本次会话内不再询问 shell。
- 在 `prompts/worker.md` 里要求每条命令单独执行。
- 用 `--trust-workers` 启动,前提是你接受 worker 不经确认执行任意命令。

## 指挥者没有收到 worker 的完成通知

排查顺序:
1. `team status`:看板状态还是 doing,说明 worker 没执行 `notify`;已经变成 done,说明通知发出了,但指挥者窗格当时可能停在菜单上。
2. `team peek <worker>`:看 worker 停在哪里。
3. `ls ~/.kiro/.team/results/`:结果文件写了没有。
4. 结果已写好的话,直接对指挥者说"T001 已完成,请验收"。

## `team resume` 后 worker 不记得之前的内容

可能原因:
- worker 被 `team kill` 关闭过。关闭会删除它的会话记录,不再恢复。
- worker 从没收到过消息,kiro 没有生成可恢复的会话。恢复时会提示"没有保存的会话,已用全新会话启动"。
- worker 没用 `--worktree`,和指挥者共用目录,会话被认错。

检查记录:`ls ~/.kiro/.team/sessions/ && cat ~/.kiro/.team/sessions/*`,再和该目录下的会话对照:`(cd <目录> && kiro-cli chat --list-sessions)`。

## `检测到上次遗留的状态`

**原因**:`start` 发现有保存的会话或 worker 记录,为了不让你意外丢掉上下文,拒绝新开会话。

**处理**:想接着上次的工作,用 `team resume`;想重新开始,用 `team start --fresh <目录>`。`--fresh` 只清除会话和 worker 记录,看板、任务和结果文件仍然保留。

## 窗格里的文字竖着排、一列一个字

**原因**:tmux 窗口太窄。没有终端连接的 tmux 会话默认只有 80x24,拆分多个窗格后每个都很窄。正常 `attach` 后会跟随你的终端尺寸。

**处理**:放大终端窗口,或用 `Ctrl-b` `z` 放大当前窗格。

## worker 窗格显示 dead

**原因**:窗格里的 kiro 已退出(手动 `/quit`、出错等)。

**处理**:`team resume` 会补建所有已丢失的 worker 窗格,并尽量恢复会话。也可以 `team kill <名称>` 后重新 `spawn`。

## `--worktree` 报错

- `项目不是 git 仓库`:先在项目目录运行 `git init` 并提交一次。
- `a branch named 'team/<名称>' already exists`:之前同名 worker 的分支还在。合并或删除旧分支后再试,或者换个名字。
- `'<路径>' already exists`:旧 worktree 目录还在。在项目目录运行 `git worktree remove ~/.kiro/.team/worktrees/<名称>`。

## `install.sh` 校验 agent 配置失败

运行 `kiro-cli agent validate --path ~/.kiro/agents/team-worker.json` 查看具体原因。kiro-cli 版本差异较大时,配置字段可能不兼容,可用 `kiro-cli agent schema` 查看当前版本支持的格式。

## 新开的终端里没有 `team` 命令

- 用 `./install.sh --alias` 安装才会添加别名。
- 已经打开的终端需要先 `source ~/.bashrc`。
- 也可以直接使用完整路径 `~/.kiro/.team/bin/team`。
