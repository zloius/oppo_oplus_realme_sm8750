# 欧加真 SM8750 / MT6991 6.6 风驰内核构建工程（FengchiKernel-Builder）

[![Stars](https://img.shields.io/github/stars/zloius/oppo_oplus_realme_sm8750)](https://github.com/zloius/oppo_oplus_realme_sm8750/stargazers)
[![Forks](https://img.shields.io/github/forks/zloius/oppo_oplus_realme_sm8750)](https://github.com/zloius/oppo_oplus_realme_sm8750/forks)
[![Issues](https://img.shields.io/github/issues/zloius/oppo_oplus_realme_sm8750)](https://github.com/zloius/oppo_oplus_realme_sm8750/issues)
[![Releases](https://img.shields.io/github/v/release/zloius/oppo_oplus_realme_sm8750)](https://github.com/zloius/oppo_oplus_realme_sm8750/releases)

面向 OPPO / 一加 / 真我 骁龙 8 Elite（SM8750）与天玑 9400+（MT6991）机型的 6.6 内核自动化编译工程：GitHub Actions 云端构建 + 本地 shell 脚本两条路径，输出可直接刷入的 AnyKernel3 包。

仓库地址：[zloius/oppo_oplus_realme_sm8750](https://github.com/zloius/oppo_oplus_realme_sm8750)。工程名 FengchiKernel-Builder 指这套构建工程本身，不改变仓库 slug。

## 鸣谢 / Credits

本项目是在 @cctv18 的 [oppo_oplus_realme_sm8750](https://github.com/cctv18/oppo_oplus_realme_sm8750) 基础上二次开发的，原项目的脚本框架、ccache-ECS 缓存方案与绝大多数补丁移植工作均由其完成。

### 原脚本作者与主要来源

- [@cctv18](https://github.com/cctv18) — 原 `oppo_oplus_realme_sm8750` 脚本作者；[ccache-ECS](https://github.com/cctv18/ccache-ECS) 缓存方案；`susfs4oki`（SUSFS for OKI）；`69_hide_stuff.patch`（Maphides 文件隐藏）；lz4 / zstd 6.6 版补丁重制；AnyKernel3 打包分支维护。

### 内核与调度器

- [@firelzrd](https://github.com/firelzrd) — [ADIOS IO 调度器](https://github.com/firelzrd/adios)、[BORE 调度器](https://github.com/firelzrd/bore-scheduler)，以及风驰内核相关工作。
- [@ferstar](https://github.com/ferstar) — lz4 / zstd 更新补丁原始作者。
- [@Xiaomichael](https://github.com/Xiaomichael) — lz4 / zstd 补丁移植。
- [@WildKernels](https://github.com/WildKernels) — [kernel_patches](https://github.com/WildKernels/kernel_patches)：unicode 零宽字符路径修复、Maphides、ptrace 修复等。
- [@showdo](https://github.com/showdo) — 内核级基带保护模块原作者。
- [@vc-teahouse](https://github.com/vc-teahouse) — [Baseband-guard](https://github.com/vc-teahouse/Baseband-guard) 上游维护。
- [@ZQZCC](https://github.com/ZQZCC) — [NoMount](https://github.com/ZQZCC/NoMount)。
- [@backslashxx](https://github.com/backslashxx) — [Mountify](https://github.com/backslashxx/mountify)。

### Root 方案

- [@tiann](https://github.com/tiann) — [KernelSU](https://github.com/tiann/KernelSU) 原版。
- [ReSukiSU/ReSukiSU](https://github.com/ReSukiSU/ReSukiSU)
- [SukiSU-Ultra/SukiSU-Ultra](https://github.com/SukiSU-Ultra/SukiSU-Ultra)
- [ShirkNeko/susfs4ksu](https://github.com/ShirkNeko/susfs4ksu)
- [SukiSU-Ultra/SukiSU_patch](https://github.com/SukiSU-Ultra/SukiSU_patch)
- [pershoot/KernelSU-Next](https://github.com/pershoot/KernelSU-Next)
- [Baka-SU/BakaSU](https://github.com/Baka-SU/BakaSU) — 当前默认分支。
- [KernelSU-Next/KPatch-Next](https://github.com/KernelSU-Next/KPatch-Next) — KPM（kpm_enable）实现。

### 上游内核与工具链

- [Google AOSP / Android Common Kernel](https://android.googlesource.com/kernel/common) — 6.6.143 基线（`android15-6.6-2026-10_r4`）。
- [@osm0sis](https://github.com/osm0sis) — [AnyKernel3](https://github.com/osm0sis/AnyKernel3) 原作者；本项目打包模板使用 [@cctv18](https://github.com/cctv18) 维护的 [AnyKernel3](https://github.com/cctv18/AnyKernel3) 分支。
- [Clang / LLVM](https://llvm.org/) — 使用 Android 预编译 clang 18 编译。

## 内核源码基线选择

`fastbuild_6.6.118.yml` 与 `local/builder_6.6.118.sh` 提供 `kernel_baseline` / `KERNEL_BASELINE` 开关：

| 值 | 源码 | 说明 |
|---|---|---|
| `143`（默认） | Google ACK `android15-6.6-2026-10_r4` = 6.6.143 + 厂商 overlay | 含 2026 Q2~Q4 三个季度安全补丁（约 5601 个上游提交）。构建时从 `android.googlesource.com` 拉取约 238MB 的 tag 归档，再应用 `other_patch/oplus_6.6.143_overlay.patch` 叠加欧加厂商改动（183 个文件） |
| `118` | 一加官方 OKI `oneplus/sm8750_b_16.0.0_oneplus_13_6.6.118` | 官方源码原样，行为等同上游原脚本 |

两条基线的差异（均为实机与构建实测结论）：

- 厂商树相对 ACK 基线的实际改动是 62 个修改文件 + 125 个新增文件，其余约 82267 个文件逐字节相同，因此 overlay 只需叠加 187 个文件；冲突 5 处已全部解决并固化进补丁。其中 3 个 `fs/f2fs/lz4armv8/*` 因 lz4 补丁把该目录搬到 `lib/lz4/lz4armv8/`，已从 overlay 中剔除，最终为 183 个文件。
- `android/abi_gki_aarch64*` 在 118 到 143 之间零变动，`KMI_GENERATION=8` 不变，KMI/ABI 兼容。
- `kernel/module/version.c` 的 `same_magic()` 在有 CRCs 时跳过版本号 token，所以 vermagic 里只差 `6.6.118` / `6.6.143` 不会阻止 vendor 模块加载。
- 143 已内置 `CVE-2026-43499`（rtmutex）修复与风驰补丁，选 143 时这两个补丁自动跳过。
- 143 的 `gki_defconfig` 相比 118：新增 `CONFIG_GKI_TASK_STRUCT_VENDOR_SIZE_MAX=1024`、`CONNECTOR`、`NINTENDO_FF`、`USB_XHCI_PCI_RENESAS`、`ANDROID_WRAPFD`、`SECURITY_SAFESETID`；不再默认开启 `CONFIG_TLS`、`CONFIG_SECURITYFS`，并移除 `CONFIG_MEMFD_ASHMEM_SHIM`（上游改用 `CONFIG_ANDROID_WRAPFD`）。若某些 vendor 模块依赖这些符号，可在 overlay 中补回。

实测构建产物标识：

```
Linux version 6.6.143-android15-8-g29d86c5fc9dd-abogki428889875-4k
KernelSU: BakaSU main, 版本 35286
SUSFS: v2.4.0
```

## 功能清单

### 内核基线

- [x] 多版本 OKI 内核：6.6.30 / 6.6.50 / 6.6.56 / 6.6.57 / 6.6.66 / 6.6.89 / 6.6.118（同内核版本的非 SM8750 / MT6991 机型可自行测试，部分机型可完全兼容）
- [x] 基线可选升级到 Google ACK `android15-6.6-2026-10_r4`（6.6.143），叠加厂商 overlay，KMI/ABI 与 `KMI_GENERATION=8` 保持不变
- [x] 143 基线内置的 `CVE-2026-43499`（rtmutex）修复与风驰补丁自动跳过，避免重复应用
- [ ] GKI 模式免清 data 刷入（移植厂商 f2fs 源码）

### 调度与 IO

- [x] 风驰 scx 调度器全面移植，在有官方风驰内核支持的机型上提供完整原版调度行为
- [x] 可选 [BORE 调度器](https://github.com/firelzrd/bore-scheduler) 5.9.6（已适配欧加厂商 6.6.118 / 6.6.143 树）
- [x] 风驰 HMBIRD 与 BORE 可共存且运行期互斥：`kernel/sched/hmbird.h` 的 `next_active_class()` 在风驰启用时跳过 `fair_sched_class`，反之跳过 `hmbird_sched_class`，两者不会同时参与选核。风驰默认不激活，需 `set_hmbird_module_loaded(1)` 并向 `/proc/hmbird_sched/scx_enable` 写入 1
- [x] [ADIOS IO 调度器](https://github.com/firelzrd/adios)移植
- [x] O2 编译优化

### Root 与隐藏

- [x] KSU 多分支可选：BakaSU / SukiSU Ultra / KernelSU Next / 原版 KernelSU / 无内置 KSU
- [x] KPM 支持（[KPatch-Next](https://github.com/KernelSU-Next/KPatch-Next) 独立实现，可用于任意 KSU / 面具环境）
- [x] SUSFS v2.4.0（欧加 OKI 树补丁来自 [@cctv18](https://github.com/cctv18) 的 `susfs4oki`，上游为 [ShirkNeko/susfs4ksu](https://github.com/ShirkNeko/susfs4ksu)）
- [x] SUSFS 6.6.143 适配：上游补丁 `fs/proc/task_mmu.c` 的 hunk#6 针对 6.6 早期无花括号写法，6.6.143 已合并花括号版，该 hunk 会与 hunk#7 重复并 reject；仓库内维护删去该 hunk 并修正后续行号的版本，两套基线均零 fuzz 应用
- [x] Maphides 文件隐藏（`69_hide_stuff.patch`，来自 [@WildKernels](https://github.com/WildKernels/kernel_patches)）
- [x] 可选编入 [NoMount](https://github.com/ZQZCC/NoMount) 内核态文件隐藏（也可改用其官方预编译 LKM）
- [x] [Mountify](https://github.com/backslashxx/mountify) 支持
- [x] 内核级基带保护，已升级到上游 [vc-teahouse/Baseband-guard](https://github.com/vc-teahouse/Baseband-guard) main（替代早期 fork）
- [x] unicode 零宽字符分解导致的路径绕过修复（`fs/unicode/utf8-norm.c`）
- [x] Re:Kernel 支持，配合 Freezer / NoActive 等软件降低功耗

### 网络

- [x] 可选 BBR / Brutal 及一系列 TCP 拥塞控制算法
- [x] 网络功能增强配置（为 ipset 及需要 iptables 等高级网络功能的内核支持的程序提供支持）
- [ ] Nethunter 网卡监听模式支持

### 容器与虚拟化

- [x] Droidspaces 容器支持（比传统 Docker / LXC 更轻量的完整 Linux 环境容器实现，可选 standard / extend 两档）
- [ ] zram 内置化（免外置 `zram.ko` 挂载）
- [ ] kexec 内核热切换支持

### 构建系统

- [x] GitHub Actions 在线编译与 shell 本地编译双版本脚本
- [x] [ccache-ECS](https://github.com/cctv18/ccache-ECS) 缓存，编译时间稳定在约 6 分钟（首次会拉取公共预置 ccache；距上次调用约两周后缓存自动清除并重建）
- [x] 改用 LLVM / Clang 18 编译，排除官方源码中不必要的 vendor 源码参与，相比原 Bazel 链路大幅缩短编译时间并提升稳定性，日志更易排错
- [x] lz4 1.10.0 & zstd 1.5.7：原 `001-lz4.patch` / `002-zstd.patch` 在 118 与 143 上都无法应用（曾被 `|| true` 静默跳过，实际从未生效），现重建为 `001-lz4-6.6.143.patch` / `002-zstd-6.6.143.patch`，两套基线实测可打，并在构建中 `grep` 校验版本宏（`LZ4_VERSION_MINOR 10`、`ZSTD_VERSION_RELEASE 7`）
- [x] 补丁失败不再静默：SUSFS / Maphides / lz4 / zstd / config 等核心补丁失败即中断构建，可选补丁失败打印告警

## 使用方式

### GitHub Actions 云端构建

进入仓库 Actions 页面，选择 `fastbuild_6.6.118` 工作流，`Run workflow` 手动触发。共 18 个输入参数。

标为 `true` / `false` 的参数在页面上是一个勾选框：**勾上等于 `true`（开启），不勾等于 `false`（关闭）**。下表「默认」列是直接点 Run 不动的结果。

| 参数 | 可选值 | 默认 | 作用 |
|---|---|---|---|
| `kernel_baseline` | `143` / `118` | `143` | 内核源码基线。`143` = Google ACK 6.6.143，`118` = 一加官方 OKI 6.6.118 |
| `ksu_type` | `bakasu` / `sukisu` / `ksunext` / `ksu` / `none` | `bakasu` | KernelSU 分支。`none` = 不带 Root |
| `susfs_enable` | `true` / `false` | `true` | SUSFS 隐藏。关掉则不带 SUSFS 相关功能 |
| `kpm_enable` | `true` / `false` | `false` | 编入 KPM（KPatch-Next 实现）。需要 KPM 模块才开 |
| `lz4_enable` | `true` / `false` | `true` | 应用 lz4 1.10.0 + zstd 1.5.7 补丁 |
| `lz4kd_enable` | `true` / `false` | `false` | LZ4KD 补丁。与 `lz4_enable` 二选一，别同时开 |
| `bbr_enable` | `false` / `true` / `default` | `false` | `true` 只编入 BBR 算法，`default` 编入并把默认拥塞控制改成 BBR |
| `adios_enable` | `true` / `false` | `true` | ADIOS IO 调度器，并把所有块设备默认调度器设为 ADIOS |
| `bore_enable` | `true` / `false` | `false` | BORE 调度器。与风驰可共存（运行期互斥），按需开启 |
| `unicode_fix` | `true` / `false` | `true` | unicode 零宽字符路径绕过修复 |
| `nomount_enable` | `true` / `false` | `false` | NoMount 文件隐藏编入内核（GKI 也可用它的预编译 LKM，不必编入） |
| `rekernel_enable` | `true` / `false` | `false` | Re:Kernel，配合 Freezer / NoActive 提升冻结能力 |
| `baseband_guard` | `true` / `false` | `true` | 基带保护，阻止对非用户分区的写入（防格机） |
| `better_net` | `true` / `false` | `false` | ipset / iptables 扩展 / IPv6 NAT / BPF 流解析等网络增强 |
| `droidspaces_enable` | `false` / `standard` / `extend` | `false` | Droidspaces 容器。`standard` = 容器 + ntsync，`extend` = 再加 evdi 等测试项 |
| `ccache_update` | `true` / `false` | `false` | 把本次 ccache 覆盖回仓库缓存。改了配置或源码后要开 |
| `ccache_debug` | `true` / `false` | `false` | 额外上传 ccache 调试日志，排错用 |
| `kernel_suffix` | 自定义字符串 | 空 | 内核版本后缀。留空用默认，开头不要加连字符 |

构建完成后，工作流会自动创建 Release 并上传 `AnyKernel3_*.zip`，同时在工作流 artifacts 中保留一份。

### 本地编译

```bash
cd local
chmod +x builder_6.6.118.sh
./builder_6.6.118.sh
```

脚本以交互方式逐个询问基线、KSU 分支、各补丁开关，全部回车即使用默认值（143 / BakaSU / SUSFS 开 / 基带保护开 / lz4 开 / ADIOS 开）。可用环境变量覆盖部分行为，例如 `MANIFEST`、`SELF_REPO`、`SELF_BRANCH`、`ACK_TAG`。

## 刷入须知

- 产物是 AnyKernel3 zip，只写 boot 分区，不动 dtbo / vendor_boot 等其他分区。
- 包内 `devicecheck=0`，即不校验机型。刷错机型会直接变砖，请确认自己的 SoC 与机型再刷。
- 刷入前务必备份 boot 分区（可用 KernelFlasher 等工具），保留可回滚的原厂镜像。
- 首次建议先用 `fastboot boot <boot.img>` 试启动，确认能正常开机、基带与传感器正常后再持久刷入。
- SUSFS 需要配套管理器：KernelSU 管理器版本需 ≥ 32620（SUSFS v2.4.0 对应版本）。
- 新版 KSU 管理器（KernelSU Next 除外）需要配合元模块（metamodule）才能正常挂载模块，首次使用或从旧版升级时请先装一个元模块。
- 从 lz4kd 版内核换刷非 lz4kd 版之前，先关闭 zram 模块，避免开机异常。

## 免责声明

本项目提供的脚本与构建产物仅供学习研究使用。刷入第三方内核会使设备保修失效，并存在变砖、数据丢失、基带或传感器异常等风险，后果由使用者自行承担。请在操作前自行备份 boot 分区与个人数据，并确认设备型号与 SoC 匹配。
