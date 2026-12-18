# 上手教程

用一个带 bug 的示例项目,走一遍"提需求、派发、并行执行、验收、合并、停止与恢复"的完整流程,大约 10 分钟。

## 0. 准备

已按 [README](../README.md) 安装,并且 `team` 命令可用。

创建示例项目:

```bash
./examples/create-demo.sh            # 生成 ~/team-demo
```

项目里只有一个 `calc.py`,其中故意留了三个问题:`average` 多减了 1,`clamp` 超过上限时返回了下限,`divide` 没有处理除零。

## 1. 启动

```bash
team start --trust-manager ~/team-demo
```

- 进入 tmux,主窗格顶部标着 `manager`,里面是指挥者。
- `--trust-manager` 让指挥者免确认。worker 不免确认,方便你看清它要执行的每条命令。
- 会弹出风险确认,默认选项是 "No, exit"。用方向键选 "Yes, I accept"。

## 2. 提需求

在主窗格输入:

```
这个项目是 ~/team-demo。我要做两件事,请拆成两个并行任务分给两个 worker:
1. 给 calc.py 写 unittest 测试(tests/test_calc.py),运行测试,发现 bug 就修复 calc.py。
2. 写一份 README.md,说明每个函数的用途和用法。
先把方案告诉我,我确认后再派发。
```

指挥者会先回复方案:任务怎么拆、worker 叫什么、验收标准是什么。你可以修改,确认后说"可以,开始"。

## 3. 观察派发

确认后,指挥者会依次执行:

1. `team ctx "..."`:把你确认的决定写进 `context/project.md`。
2. `team task new "..."`:生成 T001、T002,并把背景、相关文件、验收标准填进去。
3. `team spawn dev-test --worktree` 等:右侧出现 worker 窗格,顶部有名字。
4. `team assign dev-test T001` 等:worker 窗格里出现任务指令,开始工作。

可以在另一个终端里查看:

```bash
team status                          # 看板:T001、T002 状态为 doing
cat ~/.kiro/.team/tasks/T001.md      # 指挥者写给 worker 的任务
cat ~/.kiro/.team/context/project.md # 项目共识
```

## 4. 批准 worker 的操作

worker 需要运行命令时,窗格里会出现 `shell requires approval`。点击该窗格,看清命令后按回车批准。选 "Trust, always allow in this session" 后,本次会话内不再询问。

## 5. 验收

worker 完成后:
- 写入 `results/T001.md`,逐条对照验收标准。
- 执行 `team notify T001 done`,主窗格会收到 `[team] dev-test 报告 T001 状态为 done ...`。
- 指挥者自动执行 `team collect T001` 读结果,必要时用 `team peek` 或自己重跑测试复核,然后向你汇报。

想体验返工,可以对指挥者说:

```
T001 的测试没有覆盖除零,让 dev-test 补上。
```

指挥者会用 `team msg` 把意见发给 worker。worker 修改后会再次 notify。

## 6. 合并

```
汇报每个任务改了什么,以及对应的分支。
```

看过汇报后,可以让指挥者合并(它会再确认一次),也可以自己合并:

```bash
cd ~/team-demo
git diff master...team/dev-test
git merge team/dev-test
git merge team/dev-docs
```

## 7. 停止与恢复

```bash
team stop       # 保存所有会话 ID,关闭 tmux
team resume     # 重建窗格,用 --resume-id 恢复各自的上下文
```

恢复后问指挥者"我们刚才做了什么",它应该能说出前面的任务和结论。

## 8. 清理

```bash
team killall                         # 关闭所有 worker
cd ~/team-demo
git worktree remove ~/.kiro/.team/worktrees/dev-test
git worktree remove ~/.kiro/.team/worktrees/dev-docs
git branch -d team/dev-test team/dev-docs
tmux kill-session -t team
```

要在新项目上重新开始,见 [commands.md 的"换一个项目"](commands.md#换一个项目)。

## 下一步

- 把自己的项目约定写进 `context/project.md`,所有 agent 启动时都会加载。
- 增加评审员等角色,见 [configuration.md](configuration.md#自定义角色)。
- 遇到问题见 [troubleshooting.md](troubleshooting.md)。
