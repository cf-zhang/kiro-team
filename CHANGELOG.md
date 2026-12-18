# 版本记录

## 未发布

- 修复: `spawn` 后立即 `assign` 或 `msg` 时,文本在 kiro 启动完成前发出而被丢弃,worker 只开了窗口不干活。`send` 现在先等窗格出现 `/quit to exit` 界面再发送,最多等 120 秒,超时给出警告后仍尝试发送。

## 0.1.0 (2026-12-17)

首个版本。

- `bin/team` 控制脚本:`init`、`start`、`resume`、`save`、`stop`、`spawn`、`task new`、`assign`、`msg`、`notify`、`status`、`peek`、`collect`、`ctx`、`kill`、`killall`。
- 指挥者与 worker 两个 kiro agent 配置及提示词,通过文件信箱通信。
- 三层上下文:项目共识 `project.md`、任务文件、原始对话记录。
- worker 可使用独立 git worktree 和 `team/<名称>` 分支。
- `--trust-manager`、`--trust-workers`、`--trust-all`:按角色开启 `--trust-all-tools`,设置会保存。
- 会话恢复:记录每个角色的 kiro 会话 ID,`resume` 时用 `--resume-id` 恢复。
- 发送消息前检测窗格是否停在选择菜单上,避免误选。
- 团队会话默认开启鼠标模式并显示窗格标题。
- `install.sh` 安装脚本,`examples/create-demo.sh` 示例项目。

已在 tmux 3.4、kiro-cli 2.30.0 上验证:派发、执行、通知、验收的完整流程,以及停止后恢复指挥者和 worker 的上下文。
