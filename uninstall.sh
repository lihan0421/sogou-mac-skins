#!/usr/bin/env bash
# 卸载本仓库导入的搜狗输入法 for Mac 皮肤（移入废纸篓，可恢复）。
# 用法：
#   bash uninstall.sh --dry-run   # 只查看会清理哪些内容，不做改动
#   bash uninstall.sh             # 执行清理并重启搜狗输入法
set -euo pipefail

DRY=0
if [ "${1:-}" = "--dry-run" ]; then DRY=1; fi

/usr/bin/env python3 - "$DRY" <<'PY'
import os
import plistlib
import shutil
import sys
import time
from pathlib import Path

dry = sys.argv[1] == "1"
names = {
    "芙宁娜·水光", "芙宁娜·夜汐", "安娜丝塔夏·霜昼", "安娜丝塔夏·霜冕",
    "爱弥斯·星辉", "爱弥斯·夜航",
    "芙宁娜·水光-搜狗Mac皮肤", "安娜丝塔夏·霜冕-搜狗Mac皮肤",
}


def is_ours(name: str) -> bool:
    return name in names or name.startswith("芙宁娜·") or name.startswith("安娜丝塔夏·") or name.startswith("爱弥斯·")


base = Path.home() / "Library/Application Support/Sogou/InputMethod/SogouPY.users"
trash = Path.home() / ".Trash"
trash.mkdir(exist_ok=True)
changed_any = False

for user_dir in sorted(base.iterdir()) if base.exists() else []:
    if not user_dir.is_dir() or user_dir.name == "MMKV":
        continue

    # 1) Move installed skin folders to Trash (recoverable).
    skins = user_dir / "Skins"
    if skins.is_dir():
        for d in sorted(skins.iterdir()):
            if d.is_dir() and is_ours(d.name):
                target = trash / d.name
                if target.exists():
                    target = trash / f"{d.name}.{int(time.time())}"
                print(("DRY-RUN: " if dry else "") + f"移入废纸篓: {d}")
                if not dry:
                    shutil.move(str(d), str(target))
                changed_any = True

    # 2) Remove entries from skinInfo.plist / skinUsedRecent.plist.
    for fname, list_key, name_key in [
        ("skinInfo.plist", "skinArray", "skin_name"),
        ("skinUsedRecent.plist", None, "skinName"),
    ]:
        p = user_dir / fname
        if not p.exists():
            continue
        try:
            data = plistlib.loads(p.read_bytes())
        except Exception as e:  # noqa: BLE001
            print(f"跳过无法解析的 {p}: {e}")
            continue
        arr = data.get(list_key, []) if list_key else data
        if not isinstance(arr, list):
            continue
        new = [it for it in arr if not (isinstance(it, dict) and is_ours(str(it.get(name_key, ""))))]
        if len(new) != len(arr):
            print(("DRY-RUN: " if dry else "") + f"清理 {fname}: 移除 {len(arr) - len(new)} 条记录")
            changed_any = True
            if not dry:
                if list_key:
                    data[list_key] = new
                else:
                    data = new
                p.write_bytes(plistlib.dumps(data))

    # 3) If the current skin points at one of ours, fall back to the default skin.
    p = user_dir / "UserPreferences.plist"
    if p.exists():
        try:
            data = plistlib.loads(p.read_bytes())
        except Exception:  # noqa: BLE001
            data = None
        if isinstance(data, dict):
            kp = str(data.get("keySkinPath", ""))
            if any(n in kp for n in names) or "芙宁娜·" in kp or "安娜丝塔夏·" in kp or "爱弥斯·" in kp:
                print(("DRY-RUN: " if dry else "") + "重置当前皮肤指向（回退到默认皮肤）")
                changed_any = True
                if not dry:
                    data.pop("keySkinPath", None)
                    data.pop("keySkinEncryptMD5", None)
                    p.write_bytes(plistlib.dumps(data))

if not dry and changed_any:
    os.system('killall SogouInput >/dev/null 2>&1 || true')
    time.sleep(1)
    os.system('open -a "/Library/Input Methods/SogouInput.app" >/dev/null 2>&1 || true')
    print("已重启搜狗输入法；如候选栏外观未变化，请打开「偏好设置 → 外观」手动选中默认皮肤。")
if not changed_any:
    print("没有找到本仓库的已安装皮肤。")
PY
