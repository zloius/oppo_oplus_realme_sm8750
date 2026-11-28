# 欧加真 SM8750 / MT6991 6.6 风驰内核构建工程

[![Stars](https://img.shields.io/github/stars/zloius/oppo_oplus_realme_sm8750)](https://github.com/zloius/oppo_oplus_realme_sm8750/stargazers)
[![Forks](https://img.shields.io/github/forks/zloius/oppo_oplus_realme_sm8750)](https://github.com/zloius/oppo_oplus_realme_sm8750/forks)
[![Issues](https://img.shields.io/github/issues/zloius/oppo_oplus_realme_sm8750)](https://github.com/zloius/oppo_oplus_realme_sm8750/issues)
[![Releases](https://img.shields.io/github/v/release/zloius/oppo_oplus_realme_sm8750)](https://github.com/zloius/oppo_oplus_realme_sm8750/releases)

适用于 OPPO / 一加 / 真我 骁龙 8 Elite（SM8750）与天玑 9400+（MT6991）机型的 6.6 内核构建工程。提供 GitHub Actions 云端构建与本地 shell 脚本两套流程，产物为 AnyKernel3 刷写包。

## 内核基线

默认基线为 Google ACK `android15-6.6-2026-10_r4`（6.6.143），在此基础上叠加欧加厂商改动。

一加官方源码基于 ACK `android15-6.6-2026-01_r22`，其后 2026 年 Q2、Q3、Q4 三个季度的上游补丁均未合入。逐文件比对厂商树与 ACK `2026-01_r22` 的结果是：62 个文件被修改、125 个文件为新增，其余 82267 个文件内容完全一致。因此采用反向叠加：以 143 为基线，将厂商改动的 187 个文件覆盖回去，而非在厂商树上逐个 cherry-pick 上游提交。

| 值 | 源码 | 说明 |
|---|---|---|
| `143`（默认） | Google ACK `android15-6.6-2026-10_r4` = 6.6.143 + 厂商 overlay | 含 2026 Q2~Q4 三个季度补丁（约 5601 个上游提交）。构建时从 `android.googlesource.com` 拉取约 238MB 的 tag 归档，再应用 `other_patch/oplus_6.6.143_overlay.patch` |
| `118` | 一加官方 OKI `oneplus/sm8750_b_16.0.0_oneplus_13_6.6.118` | 官方源码原样，等同原脚本行为 |

overlay 实际覆盖 183 个文件。其中 3 个 `fs/f2fs/lz4armv8/*` 因 lz4 补丁将该目录移动至 `lib/lz4/lz4armv8/`，保留会导致文件重复创建，已剔除。合并过程中产生的 5 处冲突已全部解决并固化进补丁。

兼容性依据：

- `android/abi_gki_aarch64*` 在 118 与 143 之间无变动，`KMI_GENERATION=8` 保持一致，KMI/ABI 兼容。
- vermagic 仅版本号字段不同。`kernel/module/version.c` 的 `same_magic()` 在存在 CRCs 时跳过首个字段再作比较，vendor 模块可正常加载。
- 143 已内置 `CVE-2026-43499`（rtmutex）修复与风驰补丁，选择 143 时相应步骤自动跳过。
- 143 的 `gki_defconfig` 相比 118 的变动：新增 `CONFIG_GKI_TASK_STRUCT_VENDOR_SIZE_MAX=1024`、`CONNECTOR`、`NINTENDO_FF`、`USB_XHCI_PCI_RENESAS`、`ANDROID_WRAPFD`、`SECURITY_SAFESETID`；不再默认开启 `CONFIG_TLS`、`CONFIG_SECURITYFS`；`CONFIG_MEMFD_ASHMEM_SHIM` 被上游替换为 `CONFIG_ANDROID_WRAPFD`。若 vendor 闭源模块依赖上述符号，可在 overlay 中补回。

构建产物标识：

```
Linux version 6.6.143-android15-8-g29d86c5fc9dd-abogki428889875-4k
KernelSU: BakaSU main, 35289
SUSFS: v2.4.0
```

## 功能

### 内核基线

- 多版本 OKI 内核：6.6.30 / 6.6.50 / 6.6.56 / 6.6.57 / 6.6.66 / 6.6.89 / 6.6.118。同内核版本的非 SM8750 / MT6991 机型可自行测试。
- 基线可切换至 Google ACK `android15-6.6-2026-10_r4`（6.6.143）叠加厂商 overlay，KMI/ABI 与 `KMI_GENERATION=8` 不变。
- 未实现：GKI 模式免清 data 刷入（需移植厂商 f2fs 源码）。

### 调度与 IO

- 风驰 scx 调度器移植，在支持官方风驰内核的机型上行为与原版一致。
- ADIOS IO 调度器（[firelzrd/adios](https://github.com/firelzrd/adios)），默认启用并设为全局默认调度器。
- 可选 BORE 调度器 5.9.6（[firelzrd/bore-scheduler](https://github.com/firelzrd/bore-scheduler)），已适配欧加厂商 6.6.118 / 6.6.143 树。
- BORE 与风驰可共存，运行期互斥。`kernel/sched/hmbird.h` 的 `next_active_class()` 在风驰启用时跳过 `fair_sched_class`，风驰关闭时跳过 `hmbird_sched_class`，两者不会同时参与选核。风驰默认不激活，需调用 `set_hmbird_module_loaded(1)` 并向 `/proc/hmbird_sched/scx_enable` 写入 1。
- O2 编译优化。

### Root 与隐藏

- KSU 分支可选：BakaSU / SukiSU Ultra / KernelSU Next / 原版 KernelSU / 不带 Root。
- KPM 支持，基于 [KPatch-Next](https://github.com/KernelSU-Next/KPatch-Next) 独立实现，可用于任意 KSU 或面具环境。
- SUSFS v2.4.0。欧加 OKI 树补丁取自 `susfs4oki`，上游为 [ShirkNeko/susfs4ksu](https://github.com/ShirkNeko/susfs4ksu)。
- SUSFS 6.6.143 适配。上游补丁 `fs/proc/task_mmu.c` 的 hunk#6 针对 6.6 早期无花括号写法，6.6.143 已合并花括号版本，该 hunk 与后续 hunk#7 冲突并 reject。仓库内维护的版本删除该 hunk 并修正后续行号，两套基线均零 fuzz 应用。
- Maphides 文件隐藏，取自 [@WildKernels](https://github.com/WildKernels/kernel_patches) 的 `69_hide_stuff.patch`，无条件编入。
- [Mountify](https://github.com/backslashxx/mountify) 支持。
- 内核级基带保护，已切换至上游 [vc-teahouse/Baseband-guard](https://github.com/vc-teahouse/Baseband-guard) 的 main 分支。
- unicode 零宽字符分解导致的路径绕过修复（`fs/unicode/utf8-norm.c`）。
- Re:Kernel 支持，配合 Freezer / NoActive 等软件提升应用冻结能力。

### 网络

- 可选 BBR / Brutal 及一系列 TCP 拥塞控制算法。
- 网络功能增强配置，默认启用：ipset、iptables 扩展、IPv6 NAT、BPF 流解析器。

### 容器与虚拟化

- Droidspaces 容器支持，可选 standard / extend 两档。
- 未实现：zram 内置化、kexec 内核热切换。

### 构建系统

- GitHub Actions 云端编译与 shell 本地编译两套脚本。
- [ccache-ECS](https://github.com/cctv18/ccache-ECS) 缓存，单次编译约 6 分钟。首次构建拉取公共预置 ccache；超过两周未调用则缓存自动清除并重建。
- 使用 LLVM / Clang 18 编译，排除官方源码中不必要的 vendor 源码，编译时间相比原 Bazel 链路显著缩短。
- lz4 1.10.0 & zstd 1.5.7。原 `001-lz4.patch` / `002-zstd.patch` 在 118 与 143 上均无法应用，此前依赖 `|| true` 静默跳过，已发布的产物实际使用的是厂商自带 zstd 1.5.2。现重建为 `001-lz4-6.6.143.patch` / `002-zstd-6.6.143.patch`，两套基线均验证通过，构建时通过 `grep` 校验版本宏。
- 补丁失败不再静默。SUSFS / Maphides / lz4 / zstd / config 等核心补丁失败即中断构建；可选补丁失败输出告警。
- `lz4_enable` 与 `lz4kd_enable` 互斥检查。两者均修改 zram 的 crypto 层，同时开启会直接报错终止，不会产出错误内核。

## 使用

### GitHub Actions

在 Actions 页面选择 `fastbuild_6.6.118`，点击 `Run workflow`。共 20 个参数，默认值即为推荐配置。

`type: boolean` 参数在页面上表现为勾选框：勾选为 `true`（启用），不勾选为 `false`（关闭）。其余为下拉选项。

| 参数 | 可选值 | 默认 | 说明 |
|---|---|---|---|
| `kernel_baseline` | `143` / `118` | `143` | 内核源码基线 |
| `ksu_type` | `bakasu` / `sukisu` / `ksunext` / `ksu` / `none` | `bakasu` | KernelSU 分支，`none` 为不带 Root |
| `susfs_enable` | `true` / `false` | `true` | SUSFS 隐藏 |
| `kpm_enable` | `true` / `false` | `false` | 编入 KPM，需配套 KPM 模块 |
| `lz4_enable` | `true` / `false` | `true` | lz4 1.10.0 + zstd 1.5.7 补丁 |
| `lz4kd_enable` | `true` / `false` | `false` | LZ4KD 补丁，与上一项互斥 |
| `bbr_enable` | `false` / `true` / `default` | `false` | `true` 仅编入算法，`default` 编入并设为默认拥塞控制 |
| `adios_enable` | `true` / `false` | `true` | ADIOS IO 调度器，并设为全局默认 |
| `bore_enable` | `true` / `false` | `false` | BORE 调度器，与风驰共存 |
| `unicode_fix` | `true` / `false` | `true` | unicode 零宽字符路径绕过修复 |
| `rekernel_enable` | `true` / `false` | `true` | Re:Kernel |
| `baseband_guard` | `true` / `false` | `true` | 基带保护，阻止对非用户分区的写入 |
| `better_net` | `true` / `false` | `true` | ipset / iptables 扩展 / IPv6 NAT / BPF 流解析 |
| `droidspaces_enable` | `false` / `standard` / `extend` | `false` | Droidspaces 容器，`standard` 含 ntsync，`extend` 增加测试项 |
| `ccache_update` | `true` / `false` | `false` | 将本次 ccache 覆盖回仓库缓存，修改配置或源码后需启用 |
| `ccache_debug` | `true` / `false` | `false` | 额外上传 ccache 调试日志 |
| `kernel_suffix` | 自定义字符串 | 空 | 内核版本后缀，开头不要加连字符 |
| `stock_uname_release` | 自定义字符串 | 空 | 把 `uname -r` 改成机型原厂值，编进 `UTS_RELEASE` |
| `stock_uname_version` | 自定义字符串 | 空 | 把 `uname -v` 改成机型原厂值，形如 `#1 Wed Jul 22 09:32:35 UTC 2026` |
| `stock_uname_compile` | 自定义字符串 | `build-user@build-host` | 把 `/proc/version` 的编译者改成 AOSP 惯例的 `user@host` |

构建完成后自动创建 Release 并上传 `AnyKernel3_*.zip`，同时在 artifacts 中保留一份。

### 内核标识伪装

内核版本串是编进镜像的，不是运行期 hook，所以 `uname -r`、`uname -v`、`/proc/version` 三处读到的值天然一致，不依赖任何模块在线改写。

- `stock_uname_release` → `UTS_RELEASE`，即 `uname -r` 与 `/proc/version` 里的版本号。填机型原厂值，例如一加 Ace5 Pro (PKR110) 的 `6.6.118-android15-8-g9bc34d5b0c79-abogki53745965-4k`。
- `stock_uname_version` → `KBUILD_BUILD_VERSION` + `KBUILD_BUILD_TIMESTAMP`，由 `init/Makefile` 的 `filechk_uts_version` 拼成 `#N SMP PREEMPT <时间>`，即 `uname -v` 的后半段。
- `stock_uname_compile` → `KBUILD_BUILD_USER` + `KBUILD_BUILD_HOST`，即 `/proc/version` 里括号中的 `user@host`。默认 `build-user@build-host`，这是 AOSP 官方 `kernel/build/_setup_env.sh` 里的标准写法。

除这三项，构建流程还会把 `/proc/config.gz` 里的 `# Linux/arm64 6.6.143 Kernel Configuration` 版本行与 `CONFIG_KSU_FULL_NAME_FORMAT`（原值带 `@cctv18` 后缀）改成与伪装后的版本号一致，避免这两处把真实基线漏出去。

三项留空则保持默认行为（版本号仍为 `KERNEL_NAME` 后缀，编译者仍是 `build-user@build-host`）。伪装只改标识串，不影响 KMI、vermagic 的模块校验部分。

### 本地编译

```bash
cd local
chmod +x builder_6.6.118.sh
./builder_6.6.118.sh
```

脚本以交互方式逐项询问基线、KSU 分支与各补丁开关，全部回车即使用默认值。可通过环境变量覆盖部分行为，如 `MANIFEST`、`SELF_REPO`、`SELF_BRANCH`、`ACK_TAG`。

## 刷入说明

- 产物为 AnyKernel3 包，仅写入 boot 分区，不修改 dtbo / vendor_boot。
- 包内 `devicecheck=0`，不校验机型。刷入不匹配的机型会导致设备无法启动，操作前确认 SoC 与型号。
- 刷入前备份 boot 分区。
- 建议先通过 `fastboot boot <boot.img>` 验证启动、基带与传感器正常后再持久刷入。
- SUSFS 需配套管理器，KernelSU 管理器版本不低于 32620（对应 SUSFS v2.4.0）。
- 新版 KSU 管理器（KernelSU Next 除外）需配合元模块（metamodule）才能挂载模块。
- 从 lz4kd 版本切换至非 lz4kd 版本前，需先关闭 zram 模块。

## 鸣谢

本项目基于 [@cctv18](https://github.com/cctv18) 的 [oppo_oplus_realme_sm8750](https://github.com/cctv18/oppo_oplus_realme_sm8750) 二次开发，脚本框架、ccache-ECS 缓存方案与多数补丁移植均来自该项目。

### 脚本与补丁

- [@cctv18](https://github.com/cctv18) — 原脚本作者；[ccache-ECS](https://github.com/cctv18/ccache-ECS)；`susfs4oki`；`69_hide_stuff.patch`；lz4 / zstd 6.6 版补丁重制；AnyKernel3 打包分支维护。

### 内核与调度器

- [@firelzrd](https://github.com/firelzrd) — [ADIOS](https://github.com/firelzrd/adios)、[BORE](https://github.com/firelzrd/bore-scheduler)、风驰内核相关工作。
- [@ferstar](https://github.com/ferstar) — lz4 / zstd 更新补丁原始作者。
- [@Xiaomichael](https://github.com/Xiaomichael) — lz4 / zstd 补丁移植。
- [@WildKernels](https://github.com/WildKernels) — [kernel_patches](https://github.com/WildKernels/kernel_patches)：unicode 路径修复、Maphides、ptrace 修复。
- [@showdo](https://github.com/showdo) — 内核级基带保护模块原作者。
- [@vc-teahouse](https://github.com/vc-teahouse) — [Baseband-guard](https://github.com/vc-teahouse/Baseband-guard) 上游维护。
- [@backslashxx](https://github.com/backslashxx) — [Mountify](https://github.com/backslashxx/mountify)。

### Root 方案

- [@tiann](https://github.com/tiann) — [KernelSU](https://github.com/tiann/KernelSU)
- [ReSukiSU/ReSukiSU](https://github.com/ReSukiSU/ReSukiSU)
- [SukiSU-Ultra/SukiSU-Ultra](https://github.com/SukiSU-Ultra/SukiSU-Ultra)
- [ShirkNeko/susfs4ksu](https://github.com/ShirkNeko/susfs4ksu)
- [SukiSU-Ultra/SukiSU_patch](https://github.com/SukiSU-Ultra/SukiSU_patch)
- [pershoot/KernelSU-Next](https://github.com/pershoot/KernelSU-Next)
- [Baka-SU/BakaSU](https://github.com/Baka-SU/BakaSU) — 当前默认分支
- [KernelSU-Next/KPatch-Next](https://github.com/KernelSU-Next/KPatch-Next) — KPM 实现

### 上游内核与工具链

- [Google AOSP / Android Common Kernel](https://android.googlesource.com/kernel/common) — 6.6.143 基线（`android15-6.6-2026-10_r4`）
- [@osm0sis](https://github.com/osm0sis) — [AnyKernel3](https://github.com/osm0sis/AnyKernel3) 原作者；打包模板使用 [@cctv18](https://github.com/cctv18) 维护的 [AnyKernel3](https://github.com/cctv18/AnyKernel3) 分支
- [Clang / LLVM](https://llvm.org/) — Android 预编译 clang 18

## 免责声明

本项目提供的脚本与构建产物仅供学习研究使用。刷入第三方内核会导致设备保修失效，并存在无法启动、数据丢失、基带或传感器异常等风险，后果由使用者自行承担。操作前请备份 boot 分区与个人数据，并确认设备型号与 SoC 匹配。
