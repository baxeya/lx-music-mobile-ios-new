#!/usr/bin/env bash
# ============================================================
#  add_pbxproj.sh —— 把 LXMusicDownloadManager.m 注册进 Xcode 工程
#  用法：bash add_pbxproj.sh ios/LxMusicMobile.xcodeproj/project.pbxproj
#  幂等：重复执行安全（已注册则跳过）
#  若失败：把 .m 拖进 Xcode 的 LXMusicMobile target 即可
# ============================================================
set -euo pipefail

PBXPROJ="$1"
M_NAME="LXMusicDownloadManager.m"

if [ ! -f "${PBXPROJ:-}" ]; then
  echo "用法: bash add_pbxproj.sh <project.pbxproj 路径>"
  exit 1
fi

if grep -q "$M_NAME" "$PBXPROJ"; then
  echo "已注册过，跳过"
  exit 0
fi

T1=$(openssl rand -hex 12 | tr 'a-f' 'A-F')   # fileRef
T2=$(openssl rand -hex 12 | tr 'a-f' 'A-F')   # group child

# 1. file reference + 挂进 LXMusicMobile 分组（一次插入两行）
awk -v u="$T1" -v c="$T2" -v m="$M_NAME" '
  /LXMusicMobile \*\/ = {/ && !ins {
    print
    print "\t\t" u " /* " m " in Sources */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.c.objc; path = " m "; sourceTree = \"<group>\"; };"
    print "\t\t" c " /* " m " */,"
    ins = 1
    next
  }
  { print }
' "$PBXPROJ" > /tmp/pbx.new && mv /tmp/pbx.new "$PBXPROJ"

# 2. 注册进 Sources build phase（在第一个 PBXSourcesBuildPhase 的 files 数组尾部）
FIRST_SOURCES=0
awk -v u="$T1" '
  /isa = PBXSourcesBuildPhase;/ { first = !first }
  first && /^\t\tfiles = \($/ { ins = 1; print; next }
  ins && /^\t\t\);/ { print "\t\t\t" u " /* LXMusicDownloadManager.m in Sources */,"; ins = 0 }
  { print }
' "$PBXPROJ" > /tmp/pbx.new && mv /tmp/pbx.new "$PBXPROJ"

echo "完成：$M_NAME 已注册（fileRef=$T1 sources=$T1）"
echo "提交前建议跑一次：cd ios && xcodebuild -workspace LXMusicMobile.xcworkspace -list 验证 scheme"