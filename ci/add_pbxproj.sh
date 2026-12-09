#!/usr/bin/env bash
# 注册 LXMusicDownloadManager.m 进 Xcode 工程（确定性 sed 插入，幂等）
# 用法: bash ci/add_pbxproj.sh ios/LxMusicMobile.xcodeproj/project.pbxproj
PBXPROJ="${1:?用法: add_pbxproj.sh <project.pbxproj 路径>}"
M="LXMusicDownloadManager.m"
FR="5A1B2C3D4E5F60718293A4B5"   # fileRef ID
BF="6A1B2C3D4E5F60718293A4B6"   # buildFile ID

if grep -q "$M" "$PBXPROJ"; then
  echo "已注册过，跳过"
  exit 0
fi

# 1. PBXBuildFile section
sed -i '' "s|13B07FC11A68108700A75B9A /\* main.m in Sources \*/ = {isa = PBXBuildFile; fileRef = 13B07FB71A68108700A75B9A /\* main.m \*/; };|&\n\t\t$BF /* $M in Sources */ = {isa = PBXBuildFile; fileRef = $FR /* $M */; };|" "$PBXPROJ"

# 2. PBXFileReference section
sed -i '' "s|13B07FB71A68108700A75B9A /\* main.m \*/ = {isa = PBXFileReference; fileEncoding = 4; lastKnownFileType = sourcecode.c.objc; name = main.m; path = LxMusicMobile/main.m; sourceTree = \"<group>\"; };|&\n\t\t$FR /* $M */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.c.objc; path = $M; sourceTree = \"<group>\"; };|" "$PBXPROJ"

# 3. LXMusicMobile group children
sed -i '' "s|13B07FB71A68108700A75B9A /\* main.m \*/,|&\n\t\t\t$FR /* $M */,|" "$PBXPROJ"

# 4. PBXSourcesBuildPhase files
sed -i '' "s|13B07FC11A68108700A75B9A /\* main.m in Sources \*/,|&\n\t\t\t$BF /* $M in Sources */,|" "$PBXPROJ"

COUNT=$(grep -c "$M" "$PBXPROJ")
echo "注册完成，出现次数: $COUNT"
if [ "$COUNT" -lt 4 ]; then
  echo "!! 插入不完整（期望 4 处）"
  exit 1
fi