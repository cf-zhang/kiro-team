#!/usr/bin/env bash
# 安装 kiro-team: 把脚本、提示词、模板复制到 $TEAM_HOME,把 agent 配置复制到 kiro 的全局 agent 目录。
# 只安装代码和配置,不会动已有的运行时状态(看板、任务、结果、会话记录、worktree)。
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TEAM_HOME="${TEAM_HOME:-$HOME/.kiro/.team}"
AGENTS_DIR="${KIRO_AGENTS_DIR:-$HOME/.kiro/agents}"
ADD_ALIAS=0
STAMP="$(date +%Y%m%d%H%M%S)"

usage() {
  cat <<EOF
用法: ./install.sh [--alias] [--help]
  --alias   在 ~/.bashrc(以及存在的 ~/.zshrc)中加入 alias team=...(已存在则跳过)

环境变量:
  TEAM_HOME         安装位置,默认 ~/.kiro/.team
  KIRO_AGENTS_DIR   agent 配置目录,默认 ~/.kiro/agents
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --alias) ADD_ALIAS=1 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "未知参数: $1" >&2; usage; exit 1 ;;
  esac
  shift
done

case "$TEAM_HOME" in
  /*) ;;
  *) echo "TEAM_HOME 必须是绝对路径: $TEAM_HOME" >&2; exit 1 ;;
esac
case "$TEAM_HOME" in
  *'#'*|*'&'*|*'\'*) echo "TEAM_HOME 不能包含 # & \\ 字符: $TEAM_HOME" >&2; exit 1 ;;
esac

echo "== 检查依赖"
missing=0
for c in tmux git python3 kiro-cli; do
  if command -v "$c" >/dev/null 2>&1; then echo "  ok  $c"; else echo "  缺少 $c"; missing=1; fi
done
[ "$missing" = 0 ] || echo "  警告: 缺少的依赖需要先安装,否则 team 无法正常运行"

# install_file <源文件> <目标文件> [可执行]
# 替换占位符后写入目标;目标已存在且内容不同时先备份。
install_file() {
  local src="$1" dst="$2" exe="${3:-}" tmp
  tmp="$(mktemp)"
  sed "s#__TEAM_HOME__#$TEAM_HOME#g" "$src" > "$tmp"
  mkdir -p "$(dirname "$dst")"
  if [ -f "$dst" ]; then
    if cmp -s "$tmp" "$dst"; then rm -f "$tmp"; echo "  未变  $dst"; return; fi
    cp -p "$dst" "$dst.bak.$STAMP"
    echo "  更新  $dst (旧文件备份为 $(basename "$dst").bak.$STAMP)"
  else
    echo "  新建  $dst"
  fi
  mv "$tmp" "$dst"
  if [ -n "$exe" ]; then chmod 755 "$dst"; else chmod 644 "$dst"; fi
}

echo "== 安装到 $TEAM_HOME"
install_file "$REPO_DIR/bin/team" "$TEAM_HOME/bin/team" exe
for f in "$REPO_DIR"/prompts/*.md;   do install_file "$f" "$TEAM_HOME/prompts/$(basename "$f")"; done
for f in "$REPO_DIR"/templates/*.md; do install_file "$f" "$TEAM_HOME/templates/$(basename "$f")"; done
install_file "$REPO_DIR/docs/commands.md" "$TEAM_HOME/CHEATSHEET.md"
mkdir -p "$TEAM_HOME"/{context,tasks,results,inbox,workers,worktrees,sessions,baseline}

echo "== 安装 agent 配置到 $AGENTS_DIR"
for f in "$REPO_DIR"/agents/*.json; do install_file "$f" "$AGENTS_DIR/$(basename "$f")"; done

if command -v kiro-cli >/dev/null 2>&1; then
  echo "== 校验 agent 配置"
  for f in "$AGENTS_DIR"/team-manager.json "$AGENTS_DIR"/team-worker.json; do
    if kiro-cli agent validate --path "$f" >/dev/null 2>&1; then echo "  ok  $f"; else echo "  失败 $f (运行 kiro-cli agent validate --path $f 查看原因)"; fi
  done
fi

if [ "$ADD_ALIAS" = 1 ]; then
  echo "== 添加别名"
  line="alias team=\"$TEAM_HOME/bin/team\""
  for rc in "$HOME/.bashrc" "$HOME/.zshrc"; do
    [ -f "$rc" ] || continue
    if grep -q '^alias team=' "$rc"; then
      echo "  跳过  $rc (已有 team 别名)"
    else
      cp -p "$rc" "$rc.bak.team-$STAMP"
      printf '\n# kiro agent team\n%s\n' "$line" >> "$rc"
      echo "  已加  $rc (备份为 $(basename "$rc").bak.team-$STAMP)"
    fi
  done
  echo "  已打开的终端需运行 source ~/.bashrc 才能使用别名"
fi

echo
echo "安装完成。开始使用:"
echo "  $TEAM_HOME/bin/team start ~/你的项目"
echo "命令速查: $TEAM_HOME/CHEATSHEET.md"
