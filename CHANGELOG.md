# 更新日志

## 6.6.143

基线换到 Google ACK `android15-6.6-2026-10_r4`。一加官方 OKI 对应 ACK `2026-01_r22`，此后 2026 年 Q2、Q3、Q4 三个季度的补丁没有合入。

厂商树与 `2026-01_r22` 逐文件比对：82267 个文件相同，62 个被修改，125 个是新增。以 143 为基线把这 187 个文件覆盖回去，合并时出现 5 处冲突，均已处理。

KMI 世代仍为 8，`android/abi_gki_aarch64` 系列符号表在 118 与 143 之间没有差异。vermagic 只差版本号一段，`same_magic()` 在带 CRC 时跳过第一段再比较，vendor 模块可以继续加载。

### 修复

BBR 设为默认算法此前没有生效。`net/ipv4/Kconfig` 中的默认算法是一个 choice，`CONFIG_DEFAULT_TCP_CONG` 只保存该 choice 的结果，往 defconfig 里写这个变量会被 `olddefconfig` 重新算回 cubic。改为选择 `CONFIG_DEFAULT_BBR` 或 `CONFIG_DEFAULT_CUBIC`。

lz4 1.10.0 与 zstd 1.5.7 的补丁没有真正应用过。`001-lz4.patch` 与 `002-zstd.patch` 按更早的内核上下文生成，在 6.6.118 上就无法应用，脚本用 `|| true` 忽略了失败，此前发布的包里 zram 使用的是内核自带的 zstd 1.5.2。现按 6.6.143 重新生成 `001-lz4-6.6.143.patch` 与 `002-zstd-6.6.143.patch`，两套基线都能应用，构建时用 grep 检查版本宏。

`lz4_enable` 与 `lz4kd_enable` 可以同时启用。二者都修改 zram 的压缩层，同时生效会产出不一致的镜像，现在两者同时开启会在构建前退出。

`kernel_suffix` 非空时后缀被替换为空串，sed 中引用的变量名不存在。改为读取 `KERNEL_SUFFIX_SAFE`。

补丁失败先前一律忽略。现在分两类处理，SUSFS 主补丁、Maphides、lz4、zstd、config 五处失败即中止构建，其余可选补丁失败时输出警告并继续。

### 移除

NoMount 的内核态补丁与开关。上游 README 说明 GKI 设备使用预编译 LKM 即可，编入内核会占用常驻内存，内核更新后需要重新编译。

### 新增

SUSFS 主补丁增加了 6.6.143 适配。上游版本中 `fs/proc/task_mmu.c` 的 hunk 6 针对无花括号的写法，6.6.143 已经是花括号版本，该 hunk 会 reject，而补丁自身的 hunk 7 就是给花括号版本写的。删去 hunk 6 并修正后续 hunk 的行号后，两套基线都能应用。

新增 `stock_uname_release`、`stock_uname_version`、`stock_uname_compile` 三个参数，分别对应 `UTS_RELEASE`、`UTS_VERSION`、`KBUILD_BUILD_USER` 与 `KBUILD_BUILD_HOST`。这三项是编译期常量，`uname -r`、`uname -v`、`/proc/version`、`/proc/sys/kernel/osrelease` 读到的值一致，不依赖运行期 hook。

镜像中另外几处可以看出编译来源，一并处理：`/proc/config.gz` 头部的版本行、`CONFIG_KSU_FULL_NAME_FORMAT` 中的作者后缀、`/proc/version` 中的构建机名、AnyKernel3 的 `kernel.string`。

Release 标题与包名使用伪装后的版本串。

基带保护改用上游 `vc-teahouse/Baseband-guard` 的 setup 脚本，原先使用的 fork 停在 2026 年 3 月。

unicode 路径修复默认开启。

BORE 调度器作为可选项。与风驰不冲突，`kernel/sched/hmbird.h` 的 `next_active_class()` 在风驰启用时跳过 `fair_sched_class`，风驰关闭时跳过 `hmbird_sched_class`，同一时刻只有一个调度类参与选核。

Re-Kernel 支持，配合 NoActive 或 Freezer 使用。

网络增强开关打开 ipset（16 种后端）、`NETFILTER_XT_SET`、`XT_MATCH_ADDRTYPE`、`BPF_STREAM_PARSER`、IPv6 NAT 与 masquerade。

### 已知

Re-Kernel 的 netfilter 钩子没有编入。头文件定义 `REKERNEL_NETFILTER`，`rekernel.c` 判断的是 `NETWORK_FILTER`，宏名不一致，`register_netfilter()` 位于未定义分支内。其他功能不受影响。

6.6.143 的 `gki_defconfig` 移除了 `CONFIG_MEMFD_ASHMEM_SHIM` 与 `CONFIG_TLS`。前者由 `CONFIG_ANDROID_WRAPFD` 取代，依赖旧 shim 的闭源模块可能无法加载；后者缺失时，使用内核 TLS 卸载的应用退回用户态加解密。

zstd 1.6.0 与 lz4 1.11.1 只有用户态实现，内核侧没有对应移植，当前使用 1.5.7 与 1.10.0。

BBRv3 依赖 `.skb_marked_lost` 与 `.tso_segs` 两个 6.6 中不存在的 TCP 回调，需要修改 TCP 栈核心，未做。

## 6.6.118

- BORE 调度器、unicode 修复、NoMount（后续移除）、基带保护改用上游
- 本地脚本中的分支名由 `sm8750_v_16.0.0_oneplus_13_6.6.118` 改为远端实际存在的 `sm8750_b_*`
- 新增 `.gitattributes`，补丁与 shell 脚本统一使用 LF
