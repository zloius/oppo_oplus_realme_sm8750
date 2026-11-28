#!/bin/bash
set -e

# ===== 获取脚本目录 =====
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

# ===== 设置自定义参数 =====
echo "===== 欧加真SM8750通用6.6.118 A15 OKI内核本地编译脚本 By Coolapk@cctv18 ====="
echo ">>> 读取用户配置..."
MANIFEST=${MANIFEST:-oppo+oplus+realme}
# 本 fork 的仓库地址（用于拉取 fork 里新增的补丁）；可用 SELF_REPO 环境变量覆盖
SELF_REPO=${SELF_REPO:-cctv18/oppo_oplus_realme_sm8750}
SELF_BRANCH=${SELF_BRANCH:-main}
read -p "请输入自定义内核后缀（默认：android15-8-g29d86c5fc9dd-abogki428889875-4k）: " CUSTOM_SUFFIX
read -p "伪装 uname -r（原厂完整版本号，如 6.6.118-android15-8-g9bc34d5b0c79-abogki53745965-4k，留空不改）：" SPOOF_RELEASE
read -p "伪装 uname -v（原厂完整串，如 #1 Wed Jul 22 09:32:35 UTC 2026，留空不改）：" SPOOF_VERSION
read -p "伪装编译者（/proc/version 括号里的 user@host，如 build@localhost，留空不改）：" SPOOF_COMPILE
SPOOF_RELEASE=${SPOOF_RELEASE:-}
SPOOF_VERSION=${SPOOF_VERSION:-}
SPOOF_COMPILE=${SPOOF_COMPILE:-}
CUSTOM_SUFFIX=${CUSTOM_SUFFIX:-android15-8-g29d86c5fc9dd-abogki428889875-4k}
read -p "内核源码基线(143=Google ACK android15-6.6-2026-10_r4/6.6.143 含2026 Q2~Q4安全补丁, 118=一加官方OKI 6.6.118原样，默认：143): " KERNEL_BASELINE
KERNEL_BASELINE=${KERNEL_BASELINE:-143}
ACK_TAG=${ACK_TAG:-android15-6.6-2026-10_r4}
read -p "是否启用susfs？(y/n，默认：y): " APPLY_SUSFS
APPLY_SUSFS=${APPLY_SUSFS:-y}
read -p "是否启用 KPM？(y-启用 KpatchNext独立kpm实现, n-关闭kpm，默认：n): " USE_PATCH_LINUX
USE_PATCH_LINUX=${USE_PATCH_LINUX:-n}
read -p "KSU分支版本(r=BakaSU, y=SukiSU Ultra, n=KernelSU Next, k=KSU, l=lkm模式(无内置KSU), 默认：r): " KSU_BRANCH
KSU_BRANCH=${KSU_BRANCH:-r}
read -p "是否应用 lz4 1.10.0 & zstd 1.5.7 补丁？(y/n，默认：y): " APPLY_LZ4
APPLY_LZ4=${APPLY_LZ4:-y}
read -p "是否应用 lz4kd 补丁？(y/n，默认：n；与 lz4 1.10.0+zstd 1.5.7 补丁二选一): " APPLY_LZ4KD
APPLY_LZ4KD=${APPLY_LZ4KD:-n}
if [[ "$APPLY_LZ4" == [yY] && "$APPLY_LZ4KD" == [yY] ]]; then
  echo ">>> 错误: lz4 与 lz4kd 补丁不能同时应用（两者都修改 zram 的 crypto 层，必然冲突）。" >&2
  echo ">>> 请二选一后重新运行。" >&2
  exit 1
fi
read -p "是否启用网络功能增强优化配置？(y/n，默认：y；需要 ipset 或高级防火墙功能就开): " APPLY_BETTERNET
APPLY_BETTERNET=${APPLY_BETTERNET:-y}
read -p "是否添加 BBR 等一系列拥塞控制算法？(y添加/n禁用/d默认，默认：n): " APPLY_BBR
APPLY_BBR=${APPLY_BBR:-n}
read -p "是否添加 Droidspaces 容器支持？(n禁用/s标准/e扩展，默认：n): " APPLY_DROIDSPACES
APPLY_DROIDSPACES=${APPLY_DROIDSPACES:-n}
read -p "是否启用ADIOS调度器？(y/n，默认：y): " APPLY_ADIOS
APPLY_ADIOS=${APPLY_ADIOS:-y}
read -p "是否启用Re-Kernel？(y/n，默认：y；配合 NoActive / Freezer 使用): " APPLY_REKERNEL
APPLY_REKERNEL=${APPLY_REKERNEL:-y}
read -p "是否启用内核级基带保护？(y/n，默认：y): " APPLY_BBG
APPLY_BBG=${APPLY_BBG:-y}
read -p "是否启用BORE调度器？(y/n，默认：n；与风驰HMBIRD可共存, 运行期互斥): " APPLY_BORE
APPLY_BORE=${APPLY_BORE:-n}
read -p "是否应用unicode路径修复？(y/n，默认：y): " APPLY_UNICODE_FIX
APPLY_UNICODE_FIX=${APPLY_UNICODE_FIX:-y}

if [[ "$KSU_BRANCH" == "y" || "$KSU_BRANCH" == "Y" ]]; then
  KSU_TYPE="SukiSU Ultra"
elif [[ "$KSU_BRANCH" == "r" || "$KSU_BRANCH" == "R" ]]; then
  KSU_TYPE="BakaSU"
elif [[ "$KSU_BRANCH" == "n" || "$KSU_BRANCH" == "N" ]]; then
  KSU_TYPE="KernelSU Next"
elif [[ "$KSU_BRANCH" == "k" || "$KSU_BRANCH" == "K" ]]; then
  KSU_TYPE="KernelSU"
else
  KSU_TYPE="no KSU"
fi

echo
echo "===== 配置信息 ====="
echo "适用机型: $MANIFEST"
echo "自定义内核后缀: -$CUSTOM_SUFFIX"
echo "KSU分支版本: $KSU_TYPE"
echo "启用susfs: $APPLY_SUSFS"
echo "启用 KPM: $USE_PATCH_LINUX"
echo "应用 lz4&zstd 补丁: $APPLY_LZ4"
echo "应用 lz4kd 补丁: $APPLY_LZ4KD"
echo "应用网络功能增强优化配置: $APPLY_BETTERNET"
echo "应用 BBR 等算法: $APPLY_BBR"
echo "应用 Droidspaces 容器支持: $APPLY_DROIDSPACES"
echo "启用ADIOS调度器: $APPLY_ADIOS"
echo "启用Re-Kernel: $APPLY_REKERNEL"
echo "启用内核级基带保护: $APPLY_BBG"
echo "内核源码基线: $KERNEL_BASELINE"
echo "启用BORE调度器: $APPLY_BORE"
echo "应用unicode路径修复: $APPLY_UNICODE_FIX"
echo "===================="
echo

# ===== 创建工作目录 =====
WORKDIR="$SCRIPT_DIR"
cd "$WORKDIR"

# ===== 安装构建依赖 =====
echo ">>> 安装构建依赖..."
# Function to run a command with sudo if not already root
SU() {
    if [ "$(id -u)" -eq 0 ]; then
        "$@"
    else
        sudo "$@"
    fi
}

SU apt-mark hold firefox && apt-mark hold libc-bin && apt-mark hold man-db
SU rm -rf /var/lib/man-db/auto-update
SU apt-get update
SU apt-get install --no-install-recommends -y curl bison flex clang binutils dwarves git lld pahole zip perl make gcc python3 python-is-python3 bc libssl-dev libelf-dev cpio xz-utils tar unzip
SU rm -rf ./llvm.sh && wget https://apt.llvm.org/llvm.sh && chmod +x llvm.sh
SU ./llvm.sh 18 all

# ===== 初始化仓库 =====
echo ">>> 初始化仓库（基线: $KERNEL_BASELINE）..."
rm -rf kernel_workspace
mkdir kernel_workspace
cd kernel_workspace
if [[ "$KERNEL_BASELINE" == "143" ]]; then
  # ACK 官方 tag 归档，解出即完整 6.6.143 树
  wget -q "https://android.googlesource.com/kernel/common/+archive/refs/tags/$ACK_TAG.tar.gz" -O common.tar.gz
  mkdir -p common
  tar -xzf common.tar.gz -C common
  rm -f common.tar.gz
  wget -q "https://github.com/$SELF_REPO/raw/refs/heads/$SELF_BRANCH/other_patch/oplus_6.6.143_overlay.patch" -O overlay.patch
  ( cd common && patch -p1 -F 3 --no-backup-if-mismatch < ../overlay.patch )
  rm -f overlay.patch
  echo ">>> ACK $ACK_TAG 基线 + 厂商 overlay 就绪"
else
  git clone --depth=1 https://github.com/cctv18/android_kernel_common_oneplus_sm8750 -b oneplus/sm8750_b_16.0.0_oneplus_13_6.6.118 common
  echo ">>> 一加官方 OKI 6.6.118 基线就绪"
fi
echo ">>> 内核 sublevel: $(sed -n 's/^SUBLEVEL = //p' common/Makefile)"
echo ">>> 初始化仓库完成"

# ===== 清除 abi 文件、去除 -dirty 后缀 =====
echo ">>> 正在清除 ABI 文件及去除 dirty 后缀..."
rm common/android/abi_gki_protected_exports_* || true

for f in common/scripts/setlocalversion; do
  sed -i 's/ -dirty//g' "$f"
  sed -i '$i res=$(echo "$res" | sed '\''s/-dirty//g'\'')' "$f"
done

# ===== 替换版本后缀 / 伪装 uname =====
if [[ -n "$SPOOF_RELEASE" ]]; then
  echo ">>> 伪装 uname -r: $SPOOF_RELEASE"
  grep -v 'KERNELVERSION}${file_localversion}' ./common/scripts/setlocalversion > /tmp/sv.new
  printf 'echo "%s"\n' "$SPOOF_RELEASE" >> /tmp/sv.new
  cp /tmp/sv.new ./common/scripts/setlocalversion
  chmod +x ./common/scripts/setlocalversion
  sudo sed -i 's|^CONFIG_LOCALVERSION=.*|CONFIG_LOCALVERSION=""|' ./common/arch/arm64/configs/gki_defconfig
  sudo rm -f ./common/localversion ./common/localversion-* 2>/dev/null || true
else
  echo ">>> 替换内核版本后缀..."
  for f in ./common/scripts/setlocalversion; do
    sed -i "\$s|echo \"\\\$res\"|echo \"-${CUSTOM_SUFFIX}\"|" "$f"
  done
  sudo sed -i 's/^CONFIG_LOCALVERSION=.*/CONFIG_LOCALVERSION="-'${CUSTOM_SUFFIX}'"/' ./common/arch/arm64/configs/gki_defconfig
fi
sed -i 's/${scm_version}//' ./common/scripts/setlocalversion
grep -q '^CONFIG_LOCALVERSION_AUTO=' ./common/arch/arm64/configs/gki_defconfig \
  && sudo sed -i 's|^CONFIG_LOCALVERSION_AUTO=.*|CONFIG_LOCALVERSION_AUTO=n|' ./common/arch/arm64/configs/gki_defconfig \
  || echo "CONFIG_LOCALVERSION_AUTO=n" >> ./common/arch/arm64/configs/gki_defconfig

if [[ -n "$SPOOF_VERSION" ]]; then
  SPOOF_BV="$(echo "$SPOOF_VERSION" | sed -n 's/^#\([0-9]\+\) .*/\1/p')"
  SPOOF_BT="$(echo "$SPOOF_VERSION" | sed -n 's/^#[0-9]\+ //p')"
  if [[ -z "$SPOOF_BV" || -z "$SPOOF_BT" ]]; then
    echo "错误: 伪装 uname -v 应形如 '#1 Wed Jul 22 09:32:35 UTC 2026'"
    exit 1
  fi
  echo ">>> 伪装 uname -v: #$SPOOF_BV $SPOOF_BT"
  export KBUILD_BUILD_VERSION="$SPOOF_BV"
  export KBUILD_BUILD_TIMESTAMP="$SPOOF_BT"
fi
if [[ -n "$SPOOF_COMPILE" ]]; then
  if [[ "$SPOOF_COMPILE" != *@* ]]; then
    echo "错误: 伪装编译者应形如 'user@host'"
    exit 1
  fi
  echo ">>> 伪装编译者: $SPOOF_COMPILE"
  export KBUILD_BUILD_USER="${SPOOF_COMPILE%%@*}"
  export KBUILD_BUILD_HOST="${SPOOF_COMPILE##*@}"
fi
if [[ -z "$SPOOF_COMPILE" ]]; then
  export KBUILD_BUILD_USER="build-user"
  export KBUILD_BUILD_HOST="build-host"
fi
# /proc/config.gz 的版本行与 KSU 名称串也改成与原机一致
if [[ -n "$SPOOF_RELEASE" ]]; then
  export FAKE_KVER="$(echo "$SPOOF_RELEASE" | grep -oE '^[0-9]+\.[0-9]+\.[0-9]+')"
fi
export FAKE_FULL_NAME="%TAG_NAME%-%COMMIT_SHA%"

# ===== 拉取 KSU 并设置版本号 =====
if [[ $KSU_BRANCH == [yYrR] ]]; then
  echo ">>> 拉取 BakaSU 并设置版本（由于SukiSU长期未维护无法正常编译，且BakaSU兼容sukisu管理器，故SukiSU源码仓库已重定向为bakasu）..."
  curl -LSs "https://raw.githubusercontent.com/Baka-SU/BakaSU/main/kernel/setup.sh" | bash -s main
  echo 'CONFIG_KSU_FULL_NAME_FORMAT="%TAG_NAME%-%COMMIT_SHA%"' >> ./common/arch/arm64/configs/gki_defconfig
elif [[ "$KSU_BRANCH" == "n" || "$KSU_BRANCH" == "N" ]]; then
  echo ">>> 拉取 KernelSU Next 并设置版本..."
  curl -LSs "https://raw.githubusercontent.com/pershoot/KernelSU-Next/refs/heads/dev-susfs/kernel/setup.sh" | bash -s dev-susfs
  cd KernelSU-Next
  rm -rf .git
  KSU_VERSION=$(expr $(curl -sI "https://api.github.com/repos/pershoot/KernelSU-Next/commits?sha=dev&per_page=1" | grep -i "link:" | sed -n 's/.*page=\([0-9]*\)>; rel="last".*/\1/p') "+" 30000)
  sed -i "s/KSU_VERSION_FALLBACK := 1/KSU_VERSION_FALLBACK := $KSU_VERSION/g" kernel/Kbuild
  KSU_GIT_TAG=$(curl -sL "https://api.github.com/repos/KernelSU-Next/KernelSU-Next/tags" | grep -o '"name": *"[^"]*"' | head -n 1 | sed 's/"name": "//;s/"//')
  sed -i "s/KSU_VERSION_TAG_FALLBACK := v0.0.1/KSU_VERSION_TAG_FALLBACK := $KSU_GIT_TAG/g" kernel/Kbuild
  #为KernelSU Next添加WildKSU管理器支持
  cd ../common/drivers/kernelsu
  wget https://github.com/cctv18/oppo_oplus_realme_sm8650/raw/refs/heads/main/other_patch/apk_sign.patch
  patch -p2 -N -F 3 < apk_sign.patch || true
elif [[ "$KSU_BRANCH" == "k" || "$KSU_BRANCH" == "K" ]]; then
  echo "正在配置原版 KernelSU (tiann/KernelSU)..."
  curl -LSs "https://raw.githubusercontent.com/tiann/KernelSU/refs/heads/main/kernel/setup.sh" | bash -s main
  cd ./KernelSU
  KSU_VERSION=$(expr $(curl -sI "https://api.github.com/repos/tiann/KernelSU/commits?sha=main&per_page=1" | grep -i "link:" | sed -n 's/.*page=\([0-9]*\)>; rel="last".*/\1/p') "+" 30000)
  sed -i "s/DKSU_VERSION=16/DKSU_VERSION=${KSU_VERSION}/" kernel/Kbuild
else
  echo "已选择无内置KernelSU模式，跳过配置..."
fi

# ===== 克隆补丁仓库&应用 SUSFS 补丁 =====
cd "$WORKDIR/kernel_workspace"
echo ">>> 应用 SUSFS&hook 补丁..."
if [[ "$APPLY_SUSFS" == [yY] ]]; then
  echo ">>> 克隆补丁仓库..."
  git clone --depth=1 https://github.com/cctv18/susfs4oki.git susfs4ksu -b oki-android15-6.6
  # 上游 50_add_susfs 的 fs/proc/task_mmu.c hunk#6 针对的是 6.6 早期“无花括号”写法，
  # 6.6.143 已合并花括号版，该 hunk 会与紧随其后的 hunk#7 重复。改用本仓库维护的适配版
  # （仅删去这条被上游取代的 hunk 并修正后续行号），已在两套基线上验证零 fuzz 应用。
  wget https://github.com/$SELF_REPO/raw/refs/heads/$SELF_BRANCH/other_patch/69_hide_stuff.patch -O ./common/69_hide_stuff.patch
  wget https://github.com/$SELF_REPO/raw/refs/heads/$SELF_BRANCH/other_patch/50_add_susfs_in_gki-android15-6.6.patch -O ./common/50_add_susfs_in_gki-android15-6.6.patch
  cp ./susfs4ksu/kernel_patches/fs/* ./common/fs/
  cp ./susfs4ksu/kernel_patches/include/linux/* ./common/include/linux/
  cd ./common
  # 补丁已在 6.6.118 与 6.6.143+overlay 两套基线上预验证，失败即中断
  patch -p1 -F 3 < 50_add_susfs_in_gki-android15-6.6.patch
  patch -p1 -N -F 3 < 69_hide_stuff.patch
else
  echo ">>> 未开启susfs，跳过susfs补丁配置..."
fi
cd "$WORKDIR/kernel_workspace"
if [[ "$KSU_BRANCH" == [kK] && "$APPLY_SUSFS" == [yY] ]]; then
  cp ./susfs4ksu/kernel_patches/KernelSU/10_enable_susfs_for_ksu.patch ./KernelSU/
  cd ./KernelSU
  patch -p1 -F 3 < 10_enable_susfs_for_ksu.patch || true
fi
cd "$WORKDIR/kernel_workspace"

# ===== 应用 LZ4 & ZSTD 补丁 =====
if [[ "$APPLY_LZ4" == "y" || "$APPLY_LZ4" == "Y" ]]; then
  echo ">>> 正在添加lz4 1.10.0 & zstd 1.5.7补丁..."
  git clone --depth=1 -b $SELF_BRANCH https://github.com/$SELF_REPO.git
  cd "$WORKDIR/kernel_workspace/common"
  # 补丁已在 6.6.118 与 6.6.143+overlay 两套基线上预验证，失败即中断
  patch -p1 -F 3 --no-backup-if-mismatch < ../oppo_oplus_realme_sm8750/zram_patch/001-lz4-6.6.143.patch
  patch -p1 -F 3 --no-backup-if-mismatch < ../oppo_oplus_realme_sm8750/zram_patch/002-zstd-6.6.143.patch
  grep -q 'LZ4_VERSION_MINOR 10' lib/lz4/lz4.h || { echo "错误: lz4 版本校验失败"; exit 1; }
  grep -q 'ZSTD_VERSION_RELEASE  7' include/linux/zstd_lib.h || { echo "错误: zstd 版本校验失败"; exit 1; }
  cd "$WORKDIR/kernel_workspace"
else
  echo ">>> 跳过 LZ4&ZSTD 补丁..."
  cd "$WORKDIR/kernel_workspace"
fi

# ===== 应用 LZ4KD 补丁 =====
if [[ "$APPLY_LZ4KD" == "y" || "$APPLY_LZ4KD" == "Y" ]]; then
  echo ">>> 应用 LZ4KD 补丁..."
  if [ ! -d "SukiSU_patch" ]; then
    git clone --depth=1 https://github.com/ShirkNeko/SukiSU_patch.git
  fi
  cp -r ./SukiSU_patch/other/zram/lz4k/include/linux/* ./common/include/linux/
  cp -r ./SukiSU_patch/other/zram/lz4k/lib/* ./common/lib
  cp -r ./SukiSU_patch/other/zram/lz4k/crypto/* ./common/crypto
  cp ./SukiSU_patch/other/zram/zram_patch/6.6/lz4kd.patch ./common/
  cd "$WORKDIR/kernel_workspace/common"
  patch -p1 -F 3 < lz4kd.patch || echo ">>> 警告: lz4kd 补丁未应用(与当前内核版本不兼容), 已跳过"
  cd "$WORKDIR/kernel_workspace"
else
  echo ">>> 跳过 LZ4KD 补丁..."
  cd "$WORKDIR/kernel_workspace"
fi

# ===== 应用 BORE 调度器补丁 =====
if [[ "$APPLY_BORE" == [yY] ]]; then
  echo ">>> 应用 BORE 调度器补丁..."
  cd "$WORKDIR/kernel_workspace/common"
  wget -q https://github.com/$SELF_REPO/raw/refs/heads/$SELF_BRANCH/other_patch/bore-scheduler-6.6.118.patch -O /tmp/bore.patch
  patch -p1 -F 3 < /tmp/bore.patch
  cd "$WORKDIR/kernel_workspace"
else
  echo ">>> 跳过 BORE 调度器补丁..."
fi

# ===== 应用 unicode 路径修复补丁 =====
if [[ "$APPLY_UNICODE_FIX" == [yY] ]]; then
  echo ">>> 应用 unicode 路径修复补丁..."
  cd "$WORKDIR/kernel_workspace/common"
  wget -q https://github.com/$SELF_REPO/raw/refs/heads/$SELF_BRANCH/other_patch/unicode_bypass_fix_6.1+.patch -O /tmp/unicode_fix.patch
  patch -p1 -F 3 < /tmp/unicode_fix.patch
  cd "$WORKDIR/kernel_workspace"
else
  echo ">>> 跳过 unicode 路径修复补丁..."
fi

# ===== 添加 defconfig 配置项 =====
echo ">>> 添加 defconfig 配置项..."
DEFCONFIG_FILE=./common/arch/arm64/configs/gki_defconfig

# 写入通用 SUSFS/KSU 配置
echo "CONFIG_KSU=y" >> "$DEFCONFIG_FILE"
if [[ "$APPLY_SUSFS" == [yY] ]]; then
  echo "CONFIG_KSU_SUSFS=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_KSU_SUSFS_HAS_MAGIC_MOUNT=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_KSU_SUSFS_SUS_PATH=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_KSU_SUSFS_SUS_MOUNT=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_KSU_SUSFS_AUTO_ADD_SUS_KSU_DEFAULT_MOUNT=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_KSU_SUSFS_AUTO_ADD_SUS_BIND_MOUNT=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_KSU_SUSFS_SUS_KSTAT=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_KSU_SUSFS_TRY_UMOUNT=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_KSU_SUSFS_AUTO_ADD_TRY_UMOUNT_FOR_BIND_MOUNT=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_KSU_SUSFS_SPOOF_UNAME=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_KSU_SUSFS_ENABLE_LOG=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_KSU_SUSFS_HIDE_KSU_SUSFS_SYMBOLS=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_KSU_SUSFS_SPOOF_CMDLINE_OR_BOOTCONFIG=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_KSU_SUSFS_OPEN_REDIRECT=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_KSU_SUSFS_SUS_MAP=y" >> "$DEFCONFIG_FILE"
else
  echo "CONFIG_KSU_SUSFS=n" >> "$DEFCONFIG_FILE"
fi
#添加对 Mountify (backslashxx/mountify) 模块的支持
echo "CONFIG_TMPFS_XATTR=y" >> "$DEFCONFIG_FILE"
echo "CONFIG_TMPFS_POSIX_ACL=y" >> "$DEFCONFIG_FILE"

# 开启O2编译优化配置
echo "CONFIG_CC_OPTIMIZE_FOR_PERFORMANCE=y" >> "$DEFCONFIG_FILE"
#跳过将uapi标准头安装到 usr/include 目录的不必要操作，节省编译时间
echo "CONFIG_HEADERS_INSTALL=n" >> "$DEFCONFIG_FILE"

# 应用 CVE_2026_43499 修复补丁
cd common
if [[ "$KERNEL_BASELINE" == "118" ]]; then
  wget https://github.com/$SELF_REPO/raw/refs/heads/$SELF_BRANCH/other_patch/cve-2026-43499-rtmutex-6.6.patch
  patch -p1 -F 3 < cve-2026-43499-rtmutex-6.6.patch
else
  echo ">>> 基线 $KERNEL_BASELINE 已包含 CVE-2026-43499(rtmutex) 修复，跳过"
fi
cd ..

# 仅在启用了 LZ4KD 补丁时添加相关算法支持
if [[ "$APPLY_LZ4KD" == "y" || "$APPLY_LZ4KD" == "Y" ]]; then
  cat >> "$DEFCONFIG_FILE" <<EOF
CONFIG_ZSMALLOC=y
CONFIG_CRYPTO_LZ4HC=y
CONFIG_CRYPTO_LZ4K=y
CONFIG_CRYPTO_LZ4KD=y
CONFIG_CRYPTO_842=y
EOF

fi

# ===== 启用网络功能增强优化配置 =====
if [[ "$APPLY_BETTERNET" == "y" || "$APPLY_BETTERNET" == "Y" ]]; then
  echo ">>> 正在启用网络功能增强优化配置..."
  echo "CONFIG_BPF_STREAM_PARSER=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_NETFILTER_XT_MATCH_ADDRTYPE=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_NETFILTER_XT_SET=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_IP_SET=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_IP_SET_MAX=65534" >> "$DEFCONFIG_FILE"
  echo "CONFIG_IP_SET_BITMAP_IP=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_IP_SET_BITMAP_IPMAC=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_IP_SET_BITMAP_PORT=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_IP_SET_HASH_IP=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_IP_SET_HASH_IPMARK=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_IP_SET_HASH_IPPORT=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_IP_SET_HASH_IPPORTIP=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_IP_SET_HASH_IPPORTNET=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_IP_SET_HASH_IPMAC=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_IP_SET_HASH_MAC=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_IP_SET_HASH_NETPORTNET=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_IP_SET_HASH_NET=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_IP_SET_HASH_NETNET=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_IP_SET_HASH_NETPORT=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_IP_SET_HASH_NETIFACE=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_IP_SET_LIST_SET=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_IP6_NF_NAT=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_IP6_NF_TARGET_MASQUERADE=y" >> "$DEFCONFIG_FILE"
  #由于部分机型的vintf兼容性检测规则，在开启CONFIG_IP6_NF_NAT后开机会出现"您的设备内部出现了问题。请联系您的设备制造商了解详情。"的提示，故添加一个配置修复补丁，在编译内核时隐藏CONFIG_IP6_NF_NAT=y但不影响对应功能编译
  cd common
  wget https://github.com/$SELF_REPO/raw/refs/heads/$SELF_BRANCH/other_patch/config.patch
  patch -p1 -F 3 < config.patch || true
  cd ..
fi

# ===== 添加 BBR 等一系列拥塞控制算法 =====
if [[ "$APPLY_BBR" == "y" || "$APPLY_BBR" == "Y" || "$APPLY_BBR" == "d" || "$APPLY_BBR" == "D" ]]; then
  echo ">>> 正在添加 BBR 等一系列拥塞控制算法..."
  echo "CONFIG_TCP_CONG_ADVANCED=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_TCP_CONG_BBR=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_TCP_CONG_CUBIC=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_TCP_CONG_VEGAS=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_TCP_CONG_NV=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_TCP_CONG_WESTWOOD=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_TCP_CONG_HTCP=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_TCP_CONG_BRUTAL=y" >> "$DEFCONFIG_FILE"
  # 默认算法在 net/ipv4/Kconfig 里是 choice, DEFAULT_TCP_CONG 只是只读的回显项。
  # 直接写 CONFIG_DEFAULT_TCP_CONG=bbr 会被 olddefconfig 按 choice 重算回 cubic，
  # 必须选中对应的 DEFAULT_* 选项才会生效。
  if [[ "$APPLY_BBR" == "d" || "$APPLY_BBR" == "D" ]]; then
    echo "CONFIG_DEFAULT_BBR=y" >> "$DEFCONFIG_FILE"
  else
    echo "CONFIG_DEFAULT_CUBIC=y" >> "$DEFCONFIG_FILE"
  fi
fi

# ===== 启用 Droidspaces 容器支持 =====
if [[ "$APPLY_DROIDSPACES" == [sSeE] ]]; then
  echo ">>> 正在添加 Droidspaces 容器支持..."
  # 开启 Droidspaces 容器所需内核支持
  echo "CONFIG_PID_NS=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_IPC_NS=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_USER_NS=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_SYSVIPC=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_DEVTMPFS=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_NAMESPACES=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_POSIX_MQUEUE=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_NETFILTER_XT_MATCH_ADDRTYPE=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_NETFILTER_XT_TARGET_LOG=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_NETFILTER_XT_MATCH_RECENT=y" >> "$DEFCONFIG_FILE"
  # 开启 NTSync
  echo "CONFIG_NTSYNC=y" >> "$DEFCONFIG_FILE"
  cd common
  # 应用 Droidspaces 容器必须补丁
  wget https://github.com/$SELF_REPO/raw/refs/heads/$SELF_BRANCH/droidspaces_patch/fix_sysvipc_kabi_6_7_8.patch
  patch -p1 -F 3 < fix_sysvipc_kabi_6_7_8.patch || true
  # 修补 oplus_bsp_midas 行为，避免开机崩溃
  wget https://github.com/$SELF_REPO/raw/refs/heads/$SELF_BRANCH/droidspaces_patch/fix_oplus_bsp_midas.patch
  patch -p1 -F 3 < fix_oplus_bsp_midas.patch || true
  # 应用 NTSync 补丁
  wget https://github.com/$SELF_REPO/raw/refs/heads/$SELF_BRANCH/droidspaces_patch/ntsync_base.patch
  wget https://github.com/$SELF_REPO/raw/refs/heads/$SELF_BRANCH/droidspaces_patch/ntsync_compat_android15-6.6.patch
  patch -p1 -F 3 < ntsync_base.patch || true
  patch -p1 -F 3 < ntsync_compat_android15-6.6.patch || true
  cd ..
  if [[ "$APPLY_DROIDSPACES" == [eE] ]]; then
    echo "正在启用容器环境扩展支持..."
    # 开启虚拟 HCI 设备支持
    echo "CONFIG_BT_HCIVHCI=y" >> "$DEFCONFIG_FILE"
    # 开启 systemd-coredump 支持
    echo "CONFIG_STATIC_USERMODEHELPER=n" >> "$DEFCONFIG_FILE"
    # 添加 Lindroid EVDI DRM 驱动
    echo "CONFIG_DRM_LINDROID_EVDI=y" >> "$DEFCONFIG_FILE"
    cd common
    wget https://github.com/$SELF_REPO/raw/refs/heads/$SELF_BRANCH/droidspaces_patch/evdi_drm.patch
    patch -p1 -F 3 < evdi_drm.patch || true
    cd ..
  fi
fi

# ===== 启用ADIOS调度器 =====
if [[ "$APPLY_ADIOS" == "y" || "$APPLY_ADIOS" == "Y" ]]; then
  echo ">>> 正在启用ADIOS调度器..."
  echo "CONFIG_MQ_IOSCHED_ADIOS=y" >> "$DEFCONFIG_FILE"
  echo "CONFIG_MQ_IOSCHED_DEFAULT_ADIOS=y" >> "$DEFCONFIG_FILE"
fi

# ===== 启用Re-Kernel =====
if [[ "$APPLY_REKERNEL" == "y" || "$APPLY_REKERNEL" == "Y" ]]; then
  echo ">>> 正在启用Re-Kernel..."
  echo "CONFIG_REKERNEL=y" >> "$DEFCONFIG_FILE"
fi

# ===== 启用内核级基带保护 =====
if [[ "$APPLY_BBG" == "y" || "$APPLY_BBG" == "Y" ]]; then
  echo ">>> 正在启用内核级基带保护..."
  echo "CONFIG_BBG=y" >> "$DEFCONFIG_FILE"
  cd ./common
  git clone --depth=1 -b $SELF_BRANCH https://github.com/$SELF_REPO.git bbg_src
  bash ./bbg_src/other_patch/baseband_guard_setup.sh
  rm -rf ./bbg_src
  sed -i '/^config LSM$/,/^help$/{ /^[[:space:]]*default/ { /baseband_guard/! s/selinux/selinux,baseband_guard/ } }' security/Kconfig
  cd ..
fi

# ===== 启用 BORE / unicode 对应配置项 =====
if [[ "$APPLY_BORE" == [yY] ]]; then
  echo "CONFIG_SCHED_BORE=y" >> "$DEFCONFIG_FILE"
fi

# ===== 禁用 defconfig 检查 =====
echo ">>> 禁用 defconfig 检查..."
sed -i 's/check_defconfig//' ./common/build.config.gki

# ===== 编译内核 =====
echo ">>> 开始编译内核..."
cd common
export FAKE_KVER="${FAKE_KVER:-}"
export FAKE_FULL_NAME="${FAKE_FULL_NAME:-}"
make -j$(nproc --all) LLVM=-18 ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- CROSS_COMPILE_ARM32=arm-linux-gnuabeihf- CC=clang LD=ld.lld HOSTCC=clang HOSTLD=ld.lld O=out KCFLAGS+=-O2 KCFLAGS+=-Wno-error gki_defconfig all
echo ">>> 内核编译成功！"

# ===== 选择使用 patch_linux (KPM补丁)=====
OUT_DIR="$WORKDIR/kernel_workspace/common/out/arch/arm64/boot"
if [[ "$USE_PATCH_LINUX" == [yY] ]]; then
  echo ">>> 使用 kptools-linux 工具处理输出..."
  cd "$OUT_DIR"
  wget https://github.com/KernelSU-Next/KPatch-Next/releases/latest/download/kptools-linux
  wget https://github.com/KernelSU-Next/KPatch-Next/releases/latest/download/kpimg-linux
  chmod +x ./kptools-linux
  ./kptools-linux -p -i ./Image -k ./kpimg-linux -o ./oImage
  rm -f Image
  mv oImage Image
  echo ">>> 已成功打上KP-N补丁!"
fi

# ===== 克隆并打包 AnyKernel3 =====
cd "$WORKDIR/kernel_workspace"
echo ">>> 克隆 AnyKernel3 项目..."
git clone https://github.com/cctv18/AnyKernel3 --depth=1

echo ">>> 清理 AnyKernel3 Git 信息..."
rm -rf ./AnyKernel3/.git

echo ">>> 拷贝内核镜像到 AnyKernel3 目录..."
cp "$OUT_DIR/Image" ./AnyKernel3/

echo ">>> 进入 AnyKernel3 目录并打包 zip..."
cd "$WORKDIR/kernel_workspace/AnyKernel3"

# ===== 如果启用 lz4kd，则下载 zram.zip 并放入当前目录 =====
if [[ "$APPLY_LZ4KD" == "y" || "$APPLY_LZ4KD" == "Y" ]]; then
  wget https://raw.githubusercontent.com/$SELF_REPO/refs/heads/$SELF_BRANCH/zram.zip
fi

if [[ "$USE_PATCH_LINUX" == [yY] ]]; then
  wget https://github.com/cctv18/KPatch-Next/releases/latest/download/kpn.zip
fi

# ===== 生成 ZIP 文件名 =====
ZIP_NAME="Anykernel3-${MANIFEST}"

if [[ "$APPLY_SUSFS" == "y" || "$APPLY_SUSFS" == "Y" ]]; then
  ZIP_NAME="${ZIP_NAME}-susfs"
fi
if [[ "$APPLY_LZ4KD" == "y" || "$APPLY_LZ4KD" == "Y" ]]; then
  ZIP_NAME="${ZIP_NAME}-lz4kd"
fi
if [[ "$APPLY_LZ4" == "y" || "$APPLY_LZ4" == "Y" ]]; then
  ZIP_NAME="${ZIP_NAME}-lz4-zstd"
fi
if [[ "$USE_PATCH_LINUX" == [yY] ]]; then
  ZIP_NAME="${ZIP_NAME}-kpm"
fi
if [[ "$APPLY_BBR" == "y" || "$APPLY_BBR" == "Y" ]]; then
  ZIP_NAME="${ZIP_NAME}-bbr"
fi
if [[ "$APPLY_DROIDSPACES" == [sSeE] ]]; then
  ZIP_NAME="${ZIP_NAME}-dss"
fi
if [[ "$APPLY_ADIOS" == "y" || "$APPLY_ADIOS" == "Y" ]]; then
  ZIP_NAME="${ZIP_NAME}-adios"
fi
if [[ "$APPLY_REKERNEL" == "y" || "$APPLY_REKERNEL" == "Y" ]]; then
  ZIP_NAME="${ZIP_NAME}-rek"
fi
if [[ "$APPLY_BBG" == "y" || "$APPLY_BBG" == "Y" ]]; then
  ZIP_NAME="${ZIP_NAME}-bbg"
fi

ZIP_NAME="${ZIP_NAME}-v$(date +%Y%m%d).zip"

# ===== 打包 ZIP 文件，包括 zram.zip（如果存在） =====
echo ">>> 打包文件: $ZIP_NAME"
zip -r "../$ZIP_NAME" ./*

ZIP_PATH="$(realpath "../$ZIP_NAME")"
echo ">>> 打包完成 文件所在目录: $ZIP_PATH"
