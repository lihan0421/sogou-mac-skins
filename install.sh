#!/usr/bin/env bash
# 一键导入「搜狗输入法 for Mac」皮肤（.mssf）。
# 用法：
#   bash install.sh                 # 导入全部 6 套（最后一套「爱弥斯·夜航」会成为当前皮肤）
#   bash install.sh 爱弥斯·夜航      # 只导入指定皮肤（可传多个名称）
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
APP="/Library/Input Methods/SogouInput.app"
PREF="$APP/Contents/SogouPreference.app"

if [ ! -d "$APP" ] || [ ! -d "$PREF" ]; then
  echo "未检测到搜狗输入法 for Mac（$APP）。请先安装官方版本。" >&2
  exit 1
fi

DEFAULT_ORDER=("芙宁娜·水光" "芙宁娜·夜汐" "安娜丝塔夏·霜昼" "安娜丝塔夏·霜冕" "爱弥斯·星辉" "爱弥斯·夜航")
files=()

if [ "$#" -gt 0 ]; then
  for n in "$@"; do
    f="$ROOT/skins/$n.mssf"
    if [ ! -f "$f" ]; then
      echo "找不到皮肤：skins/$n.mssf" >&2
      echo "可用皮肤：" >&2
      for k in "${DEFAULT_ORDER[@]}"; do echo "  - $k" >&2; done
      exit 1
    fi
    files+=("$f")
  done
else
  for n in "${DEFAULT_ORDER[@]}"; do
    f="$ROOT/skins/$n.mssf"
    [ -f "$f" ] && files+=("$f")
  done
fi

if [ "${#files[@]}" -eq 0 ]; then
  echo "skins/ 下没有可导入的 .mssf 文件。" >&2
  exit 1
fi

echo "即将导入 ${#files[@]} 套皮肤："
for f in "${files[@]}"; do echo "  · $(basename "$f")"; done

for f in "${files[@]}"; do
  echo "→ 导入 $(basename "$f") …"
  open -a "$PREF" "$f"
  sleep 3
done

echo
echo "完成。打开「菜单栏搜狗图标 → 偏好设置 → 外观」即可查看与切换；最后导入的一套为当前皮肤。"
echo "提示：候选排列建议选「单行横排」；自定义皮肤在「卷轴模式」下可能出现排版异常。"
