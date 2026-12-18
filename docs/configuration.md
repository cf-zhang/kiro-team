# 配置

## 环境变量

| 变量 | 默认值 | 作用 |
|---|---|---|
| `TEAM_HOME` | `~/.kiro/.team` | 安装位置和状态目录。`install.sh` 也读取它,修改后需重新安装,提示词和 agent 配置里的路径才会一致 |
| `TEAM_SESSION` | `team` | tmux 会话名 |
| `TEAM_KIRO_CMD` | `kiro-cli chat` | 启动 agent 的命令,可加参数,例如 `kiro-cli chat --model <ID>` |
| `TEAM_NO_ATTACH` | 未设置 | 设置后 `start` 和 `resume` 不连接 tmux,用于脚本测试 |
| `TEAM_WORKER` | 由 `spawn` 设置 | worker 窗格里的 worker 名称,`notify` 用它标明发送者,不需要手动设置 |
| `KIRO_AGENTS_DIR` | `~/.kiro/agents` | 仅 `install.sh` 使用,agent 配置的安装位置 |

想在不影响正在使用的团队的前提下做测试,可以同时换掉状态目录和会话名:

```bash
TEAM_HOME=/tmp/team-test TEAM_SESSION=team-test team start ~/某项目
```

注意:agent 提示词里写的是安装时的 `TEAM_HOME`,临时换目录只适合测试脚本本身。

## agent 配置

格式见 kiro 文档的 Agent Configuration。两个配置的要点:

**team-manager**
- 工具:`read`、`write`、`shell`、`grep`、`glob`、`code`。
- 自动放行:只读工具;`write` 仅限 `TEAM_HOME` 下;`shell` 仅限 `team` 命令和 `git status/diff/log/branch`,以及 kiro 判定为只读的命令。
- `resources`:`context/project.md`。

**team-worker**
- 工具同上。
- 自动放行:只读工具;`write` 限当前工作目录和 `results/`,但排除 `.env`、`.env.*`、`secrets/`、`.git/`;`shell` 限 `team notify`、`git status/diff/log/add/commit`,以及只读命令。
- `resources`:`context/project.md`。

不在放行范围内的操作会在对应窗格里弹出确认菜单,由你批准。

改完配置后可用 `kiro-cli agent validate --path <文件>` 校验。kiro 会自动检测配置变化,运行中的会话无需重启。

## 权限与 trust

| 启动方式 | 指挥者 | worker | 适用场景 |
|---|---|---|---|
| `team start` | 按 agent 配置放行 | 按 agent 配置放行 | 刚开始用,想看清每一步 |
| `--trust-manager` | 全部免确认 | 按配置放行 | 指挥者只在 `TEAM_HOME` 和 git 只读命令范围内活动,风险较低 |
| `--trust-workers` | 按配置放行 | 全部免确认 | worker 需要频繁运行测试、构建 |
| `--trust-all` | 全部免确认 | 全部免确认 | 一次性或沙箱环境 |

需要知道的:
- `--trust-all-tools` 意味着可以不经确认执行任意命令。worktree 只隔离了 git 分支,不是沙箱,worker 仍能访问整台机器。
- kiro 每次以 trust 模式启动都会弹出风险确认,选 "Yes, and don't ask again" 可以永久关闭这个提示。
- 合并、推送、删除分支等操作,提示词要求指挥者先问你,但这是提示词约束,不是权限限制。

## 自定义角色

需要评审员、文档员等不同角色时,复制 worker 配置并修改提示词:

```bash
cp ~/.kiro/agents/team-worker.json ~/.kiro/agents/team-reviewer.json
cp ~/.kiro/.team/prompts/worker.md ~/.kiro/.team/prompts/reviewer.md
# 修改 team-reviewer.json 的 name、description、prompt(指向 reviewer.md)
# 在 reviewer.md 里写评审职责,保留"工作流程"中关于结果文件和 notify 的部分
```

启动:`team spawn rev1 --agent team-reviewer`。同时在 `prompts/manager.md` 里告诉指挥者有这个角色、什么时候用。

自定义角色只存在于你本机的安装目录里。想纳入仓库,就把文件放进仓库的 `agents/` 和 `prompts/`,路径写成 `__TEAM_HOME__`,然后重新运行 `install.sh`。

## 修改提示词和模板

- `prompts/manager.md`:指挥者的工作流程和规则,例如同时存在的 worker 数量上限(默认 4)、返工轮数(默认 3)。
- `prompts/worker.md`:worker 的工作流程和禁止事项。
- `templates/task.md`:任务文件的结构。增删章节后,指挥者会照新结构填写。
- `templates/result.md`:结果文件的结构。
- `templates/project.md`:新项目的 `project.md` 初始结构,只在 `context/project.md` 不存在时使用。

建议在仓库里修改,再运行 `install.sh` 同步。如果直接改了安装目录里的文件,下次运行 `install.sh` 时它们会被仓库版本覆盖,旧版本备份为 `*.bak.<时间>`。
