# 更新日志

本文件记录本工程每次功能性变更。发布 Release 时，Release 说明里的「更新内容」一节直接取本文件的最新一段。

格式约定：最新版本放在最上面，每段以 `## ` 开头，段内用无序列表。请不要在段落内再使用 `## ` 开头的行。

## 6.6.143 基线内核（当前）

### 内核基线

- 默认基线由一加官方 OKI 6.6.118 换为 Google ACK `android15-6.6-2026-10_r4`（6.6.143），补齐 2026 Q2~Q4 三个季度的上游安全修复。
- 厂商改动以 overlay 方式叠加（183 个文件），不重排厂商历史；欧加存储、蓝牙、IO 监控、风驰调度器等厂商特性全部保留。
- KMI 世代仍为 8，`android/abi_gki_aarch64*` 符号表与 6.6.118 完全一致，vermagic 只有版本号字段变化，`same_magic()` 在带 CRC 时跳过首段比较，vendor 模块可继续加载。

### 修正

- **BBR 设为默认算法此前从未生效。** `net/ipv4/Kconfig` 的默认算法是 choice，`CONFIG_DEFAULT_TCP_CONG` 只是它的只读回显；往 defconfig 追加该串会被 `olddefconfig` 重算回 cubic。改为选择 `CONFIG_DEFAULT_BBR` / `CONFIG_DEFAULT_CUBIC`，选择 `default` 时才真正切到 BBR。
- **lz4 1.10.0 与 zstd 1.5.7 补丁此前从未打上。** 旧补丁针对更早的内核上下文，在 6.6.118 与 6.6.143 上都无法应用，而构建脚本用 `|| true` 静默忽略，导致发布产物里 zram 一直用的是内核自带的 zstd 1.5.2。现已按 6.6.143 重新生成 `001-lz4-6.6.143.patch` 与 `002-zstd-6.6.143.patch`，并在构建时校验 `LZ4_VERSION_MINOR 10`、`ZSTD_VERSION_RELEASE 7`。
- **lz4 与 lz4kd 可以同时勾选。** 两者都改写 zram 的压缩层，同时启用会产出前后矛盾的镜像。现在两者同时开启会在构建开始前报错终止，本地脚本同样处理。
- **`kernel_suffix` 非空时后缀被替换成空串。** sed 引用了一个不存在的变量，改为读取 `KERNEL_SUFFIX_SAFE`。
- 补丁应用失败的判定由静默通过改为区分处理：SUSFS 主补丁、Maphides、lz4、zstd、config 五处失败即中止构建；其余可选补丁失败打印警告后继续。

### 移除

- 移除 NoMount 内核态补丁与对应开关。NoMount 上游明确说明 GKI 设备用预编译 LKM 即可，编进内核只会常驻占用内存，且每次内核更新都要重编。

### 新增

- SUSFS 主补丁提供 6.6.143 适配版：上游 `task_mmu.c` 的 hunk 6 针对的是无花括号写法，而 6.6.143 早已是花括号版本，由补丁自身的 hunk 7 覆盖，故删去 hunk 6 并修正后续 hunk 行号。
- 新增内核标识伪装参数：`stock_uname_release`、`stock_uname_version`、`stock_uname_compile`。三者改的是 `UTS_RELEASE`、`UTS_VERSION` 与 `KBUILD_BUILD_USER/HOST` 这三个编译期常量，因此 `uname -r`、`uname -v`、`/proc/version`、`/proc/sys/kernel/osrelease` 天然一致，不会出现运行期 hook 那种前后矛盾。
- 清除镜像内可反查来源的残留：`/proc/config.gz` 头部的内核版本行、`CONFIG_KSU_FULL_NAME_FORMAT` 中的作者标记、`/proc/version` 的构建机名、AnyKernel3 的 `kernel.string`。
- 打包文件名与 Release 标题跟随伪装后的版本串，避免包内自述与实际 `uname` 对不上。
- 新增 `CHANGELOG.md`，Release 说明的更新内容一节取自本文件。
- 基带保护改用上游 `vc-teahouse/Baseband-guard` 的 setup 脚本，替代此前停留在 2026-03 的 fork。
- unicode 路径修复补丁（`unicode_bypass_fix_6.1+`）纳入默认开启。
- BORE 调度器补丁可选。与风驰 HMBIRD 在运行期互斥：`next_active_class()` 会在风驰启用时跳过 `fair_sched_class`，反之跳过 `hmbird_sched_class`，两者不会同时参与选核。
- Re-Kernel 支持（需配合 NoActive / Freezer 使用）。
- 网络功能增强开关实际打开 ipset（含 16 种 hash/bitmap 后端）、`NETFILTER_XT_SET`、`XT_MATCH_ADDRTYPE`、`BPF_STREAM_PARSER`、IPv6 NAT 与 masquerade。

### 已知情况

- Re-Kernel 的 netfilter 钩子实际未编入：头文件定义的是 `REKERNEL_NETFILTER`，而源码判断的是 `NETWORK_FILTER`，宏名不匹配，`register_netfilter()` 的调用处于未定义分支内。这不影响其他功能，也不产生每包开销。
- 6.6.143 的 `gki_defconfig` 移除了 `CONFIG_MEMFD_ASHMEM_SHIM` 与 `CONFIG_TLS=m`。前者由 `CONFIG_ANDROID_WRAPFD` 取代，依赖旧 shim 的闭源模块可能加载失败；后者缺失会让走内核 TLS 卸载的应用退回用户态加解密。
- zstd 1.6.0 与 lz4 1.11.1 只有用户态实现，内核侧无对应移植，当前 1.5.7 / 1.10.0 已是内核侧可用的最新。
- BBRv3 依赖 6.6 不存在的 `.skb_marked_lost` 与 `.tso_segs` TCP 回调，需改动 TCP 栈核心，未纳入。

## 6.6.118 基线内核

- 引入 BORE 调度器、unicode 路径修复、NoMount（后续移除）、基带保护上游化。
- 修正本地脚本 `local/builder_6.6.118.sh` 中的内核分支名，原先引用了一个远端不存在的 `sm8750_v_16.0.0_oneplus_13_6.6.118`，实际分支为 `sm8750_b_*`。
- 新增 `.gitattributes`，强制补丁与 shell 脚本使用 LF，避免在 CI 上因 CRLF 导致补丁失配。
