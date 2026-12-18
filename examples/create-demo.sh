#!/usr/bin/env bash
# 生成教程用的示例项目: 一个带 bug 的 calc.py。
# 用法: examples/create-demo.sh [目录],默认 ~/team-demo
set -euo pipefail

DIR="${1:-$HOME/team-demo}"
if [ -e "$DIR" ]; then
  echo "目录已存在: $DIR。请换一个目录,或先自行删除它。" >&2
  exit 1
fi

mkdir -p "$DIR"
cd "$DIR"
git init -q

# 故意留下的问题:
#   average 多减了 1
#   clamp 超过上限时返回了下限
#   divide 没有处理除零
cat > calc.py <<'EOF'
def add(a, b):
    return a + b


def divide(a, b):
    return a / b


def average(nums):
    return sum(nums) / (len(nums) - 1)


def clamp(x, low, high):
    if x < low:
        return low
    if x > high:
        return low
    return x
EOF

git add calc.py
git -c user.name="${GIT_AUTHOR_NAME:-demo}" -c user.email="${GIT_AUTHOR_EMAIL:-demo@example.com}" \
  commit -qm "init calc"
echo "示例项目已创建: $DIR"
echo "下一步: team start $DIR"
