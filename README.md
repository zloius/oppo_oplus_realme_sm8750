# 欧加真 SM8750 / MT6991 6.6 风驰内核构建工程（FengchiKernel-Builder）

[![Stars](https://img.shields.io/github/stars/zloius/oppo_oplus_realme_sm8750)](https://github.com/zloius/oppo_oplus_realme_sm8750/stargazers)
[![Forks](https://img.shields.io/github/forks/zloius/oppo_oplus_realme_sm8750)](https://github.com/zloius/oppo_oplus_realme_sm8750/forks)
[![Issues](https://img.shields.io/github/issues/zloius/oppo_oplus_realme_sm8750)](https://github.com/zloius/oppo_oplus_realme_sm8750/issues)
[![Releases](https://img.shields.io/github/v/release/zloius/oppo_oplus_realme_sm8750)](https://github.com/zloius/oppo_oplus_realme_sm8750/releases)

给 OPPO / 一加 / 真我的骁龙 8 Elite（SM8750）和天玑 9400+（MT6991）机型编 6.6 内核。两条路：扔给 GitHub Actions 云端跑，或者在本机跑 shell 脚本。出来就是一个 AnyKernel3 包，直接刷。

## 这东西从哪来的

脚本框架、ccache 缓存方案、以及大部分补丁移植，都出自 [@cctv18](https://github.com/cctv18) 的 [oppo_oplus_realme_sm8750](https://github.com/cctv18/oppo_oplus_realme_sm8750)。这边是在那套东西上继续往下改的：把内核源码基线换到 Google ACK 的 6.6.143、修了几个一直没真正生效的补丁、调了默认开关。

完整的来源清单在下面的鸣谢里，每一项都点了名。这些人的活儿是这个项目能存在的前提，别当成背景板。

## 鸣谢 / Credits

### 脚本与补丁主体

- [@cctv18](https://github.com/cctv18) — 原 `oppo_oplus_realme_sm8750` 脚本作者；[ccache-ECS](https://github.com/cctv18/ccache-ECS) 缓存方案；`susfs4oki`（SUSFS for OKI）；`69_hide_stuff.patch`（Maphides 文件隐藏）；lz4 / zstd 6.6 版补丁重制；AnyKernel3 打包分支维护。

### 内核与调度器

- [@firelzrd](https://github.com/firelzrd) — [ADIOS IO 调度器](https://github.com/firelzrd/adios)、[BORE 调度器](https://github.com/firelzrd/bore-scheduler)，以及风驰内核相关工作。
- [@ferstar](https://github.com/ferstar) — lz4 / zstd 更新补丁原始作者。
- [@Xiaomichael](https://github.com/Xiaomichael) — lz4 / zstd 补丁移植。
- [@WildKernels](https://github.com/WildKernels) — [kernel_patches](https://github.com/WildKernels/kernel_patches)：unicode 零宽字符路径修复、Maphides、ptrace 修复等。
- [@showdo](https://github.com/showdo) — 内核级基带保护模块原作者。
- [@vc-teahouse](https://github.com/vc-teahouse) — [Baseband-guard](https://github.com/vc-teahouse/Baseband-guard) 上游维护。
- [@backslashxx](https://github.com/backslashxx) — [Mountify](https://github.com/backslashxx/mountify)。

### Root 方案

- [@tiann](https://github.com/tiann) — [KernelSU](https://github.com/tiann/KernelSU) 原版。
- [ReSukiSU/ReSukiSU](https://github.com/ReSukiSU/ReSukiSU)
- [SukiSU-Ultra/SukiSU-Ultra](https://github.com/SukiSU-Ultra/SukiSU-Ultra)
- [ShirkNeko/susfs4ksu](https://github.com/ShirkNeko/susfs4ksu)
- [SukiSU-Ultra/SukiSU_patch](https://github.com/SukiSU-Ultra/SukiSU_patch)
- [pershoot/KernelSU-Next](https://github.com/pershoot/KernelSU-Next)
- [Baka-SU/BakaSU](https://github.com/Baka-SU/BakaSU) — 当前默认分支。
- [KernelSU-Next/KPatch-Next](https://github.com/KernelSU-Next/KPatch-Next) — KPM（`kpm_enable`）实现。

### 上游内核与工具链

- [Google AOSP / Android Common Kernel](https://android.googlesource.com/kernel/common) — 6.6.143 基线（`android15-6.6-2026-10_r4`）。
- [@osm0sis](https://github.com/osm0sis) — [AnyKernel3](https://github.com/osm0sis/AnyKernel3) 原作者；打包模板用的是 [@cctv18](https://github.com/cctv18) 维护的 [AnyKernel3](https://github.com/cctv18/AnyKernel3) 分支。
- [Clang / LLVM](https://llvm.org/) — 用 Android 预编译 clang 18。

## 内核源码基线

默认已经不是一加官方那份 6.6.118 了，改成 Google ACK 的 `android15-6.6-2026-10_r4`，也就是 6.6.143，再把欧加厂商的改动叠上去。

这么做的原因很实际：一加官方源码基于 ACK `android15-6.6-2026-01_r22`，那之后 2026 年 Q2、Q3、Q4 三个季度的上游安全补丁一个都没跟上。而厂商自己的改动其实很少——逐字节比对下来，厂商树相对 ACK 基线只有 62 个文件被改过、125 个新增文件，剩下八万多个文件完全一样。所以与其在厂商树上一个个 cherry-pick 上游提交，不如反过来：拿 143 当底，把厂商那 187 个文件盖回去。

| 值 | 源码 | 说明 |
|---|---|---|
| `143`（默认） | Google ACK `android15-6.6-2026-10_r4` = 6.6.143 + 厂商 overlay | 含 2026 Q2~Q4 三个季度的安全补丁（约 5601 个上游提交）。构建时从 `android.googlesource.com` 拉约 238MB 的 tag 归档，再打 `other_patch/oplus_6.6.143_overlay.patch` |
| `118` | 一加官方 OKI `oneplus/sm8750_b_16.0.0_oneplus_13_6.6.118` | 官方源码原样，等同原脚本行为。想保守或者排查问题可以用这个 |

几条关键结论，都是实测出来的，不是推测：

- overlay 覆盖 183 个文件。原本是 187 个，但有 3 个 `fs/f2fs/lz4armv8/*` 被 lz4 补丁搬到了 `lib/lz4/lz4armv8/`，留着会重复创建，所以剔掉了。5 处合并冲突已经全部解完并固化进补丁。
- `android/abi_gki_aarch64*` 在 118 到 143 之间零变动，`KMI_GENERATION=8` 也没动，KMI/ABI 是兼容的。
- vermagic 里只差一个版本号 token。`kernel/module/version.c` 的 `same_magic()` 在有 CRCs 的情况下会跳过第一个 token 再比较，所以 vendor 模块照样能加载。
- 143 已经自带 `CVE-2026-43499`（rtmutex）修复和风驰补丁，选 143 时这一步会自动跳过，不会重复打。
- 143 的 `gki_defconfig` 相比 118 有几处变动：多了 `CONFIG_GKI_TASK_STRUCT_VENDOR_SIZE_MAX=1024`、`CONNECTOR`、`NINTENDO_FF`、`USB_XHCI_PCI_RENESAS`、`ANDROID_WRAPFD`、`SECURITY_SAFESETID`；不再默认开 `CONFIG_TLS`、`CONFIG_SECURITYFS`，`CONFIG_MEMFD_ASHMEM_SHIM` 也被上游换成了 `CONFIG_ANDROID_WRAPFD`。如果哪个 vendor 闭源模块依赖这几个符号，可以在 overlay 里补回来。

编出来的内核长这样：

```
Linux version 6.6.143-android15-8-g29d86c5fc9dd-abogki428889875-4k
KernelSU: BakaSU main, 版本 35286
SUSFS: v2.4.0
```

## 里面有什么

### 内核基线

- 多版本 OKI 内核：6.6.30 / 6.6.50 / 6.6.56 / 6.6.57 / 6.6.66 / 6.6.89 / 6.6.118。同内核版本的非 SM8750 / MT6991 机型也可以试，有些能完全兼容。
- 基线可切到 Google ACK `android15-6.6-2026-10_r4`（6.6.143）叠加厂商 overlay，KMI/ABI 与 `KMI_GENERATION=8` 不变。
- 未做：GKI 模式免清 data 刷入（要移植厂商 f2fs 源码，这件事上游也一直挂着）。

### 调度与 IO

- 风驰 scx 调度器全面移植。有官方风驰内核支持的机型上，行为和原版一致。
- ADIOS IO 调度器（[firelzrd/adios](https://github.com/firelzrd/adios)），默认就开，而且会把所有块设备的默认调度器设成 ADIOS。
- 可选 [BORE 调度器](https://github.com/firelzrd/bore-scheduler) 5.9.6，已适配欧加厂商 6.6.118 / 6.6.143 树。
- BORE 和风驰能共存，运行期天然互斥。`kernel/sched/hmbird.h` 的 `next_active_class()` 在风驰启用时直接跳过 `fair_sched_class`，风驰关掉时反过来跳过 `hmbird_sched_class`，两者不会同时参与选核。风驰默认不激活，要 `set_hmbird_module_loaded(1)` 再往 `/proc/hmbird_sched/scx_enable` 写 1。
- O2 编译优化。

### Root 与隐藏

- KSU 分支可选：BakaSU / SukiSU Ultra / KernelSU Next / 原版 KernelSU / 不带 Root。
- KPM 支持，走 [KPatch-Next](https://github.com/KernelSU-Next/KPatch-Next) 的独立实现，任意 KSU 或面具环境都能用。
- SUSFS v2.4.0。欧加 OKI 树的补丁来自 [@cctv18](https://github.com/cctv18) 的 `susfs4oki`，上游是 [ShirkNeko/susfs4ksu](https://github.com/ShirkNeko/susfs4ksu)。
- SUSFS 6.6.143 适配过。上游补丁里 `fs/proc/task_mmu.c` 的 hunk#6 是针对 6.6 早期无花括号写法的，6.6.143 早就合并了花括号版，这条 hunk 会和紧跟的 hunk#7 撞车然后 reject。仓库里维护的是删掉该 hunk、并修正后续行号的版本，两套基线都是零 fuzz。
- Maphides 文件隐藏，来自 [@WildKernels](https://github.com/WildKernels/kernel_patches) 的 `69_hide_stuff.patch`，无条件编入。
- [Mountify](https://github.com/backslashxx/mountify) 支持。
- 内核级基带保护，已换到上游 [vc-teahouse/Baseband-guard](https://github.com/vc-teahouse/Baseband-guard) 的 main（原来那个 fork 停在 2026-03）。
- unicode 零宽字符分解导致的路径绕过修复（`fs/unicode/utf8-norm.c`）。
- Re:Kernel 支持，配合 Freezer / NoActive 这类软件提升冻结能力。

### 网络

- 可选 BBR / Brutal 及一系列 TCP 拥塞控制算法。
- 网络增强配置，默认开：ipset、iptables 扩展、IPv6 NAT、BPF 流解析器。用 sing-box / 各种代理、防火墙类应用的会需要。

### 容器与虚拟化

- Droidspaces 容器支持，可选 standard / extend 两档。
- 未做：zram 内置化、kexec 内核热切换。

### 构建系统

- GitHub Actions 云端编译和 shell 本地编译两套脚本。
- [ccache-ECS](https://github.com/cctv18/ccache-ECS) 缓存，编译时间能稳在 6 分钟左右。首次会拉公共预置 ccache；超过两周没调用缓存会自动清掉重建。
- 改用 LLVM / Clang 18 编译，把官方源码里不必要的 vendor 源码排除掉，比原来的 Bazel 链路短很多，日志也好看得多。
- lz4 1.10.0 & zstd 1.5.7。原来的 `001-lz4.patch` / `002-zstd.patch` 在 118 和 143 上**都打不上**，一直靠 `|| true` 静默跳过，等于所有已发布的包里实际用的还是厂商自带的 zstd 1.5.2。现在重建成 `001-lz4-6.6.143.patch` / `002-zstd-6.6.143.patch`，两套基线都实测过，构建时还会 `grep` 校验版本宏。
- 补丁失败不再静默。SUSFS / Maphides / lz4 / zstd / config 这些核心补丁失败就直接中断构建；可选补丁失败会打告警。
- `lz4_enable` 和 `lz4kd_enable` 互斥检查。两个都改 zram 的 crypto 层，同时开必然冲突，现在会直接报错退出而不是编出一个坏内核。

## 怎么用

### GitHub Actions

进 Actions 页面选 `fastbuild_6.6.118`，`Run workflow`。17 个参数，直接点 Run 的默认值就是推荐配置。

`type: boolean` 的参数在页面上是个勾选框：勾上 = `true` = 开启，不勾 = `false` = 关闭。其余是下拉选项。

| 参数 | 可选值 | 默认 | 作用 |
|---|---|---|---|
| `kernel_baseline` | `143` / `118` | `143` | 内核源码基线。`143` = Google ACK 6.6.143，`118` = 一加官方 OKI 6.6.118 |
| `ksu_type` | `bakasu` / `sukisu` / `ksunext` / `ksu` / `none` | `bakasu` | KernelSU 分支。`none` = 不带 Root |
| `susfs_enable` | `true` / `false` | `true` | SUSFS 隐藏 |
| `kpm_enable` | `true` / `false` | `false` | 编入 KPM。要有 KPM 模块才用得上 |
| `lz4_enable` | `true` / `false` | `true` | lz4 1.10.0 + zstd 1.5.7 补丁 |
| `lz4kd_enable` | `true` / `false` | `false` | LZ4KD 补丁。和上面那个二选一，同时开会报错退出 |
| `bbr_enable` | `false` / `true` / `default` | `false` | `true` 只编入算法，`default` 编入并把默认拥塞控制改成 BBR |
| `adios_enable` | `true` / `false` | `true` | ADIOS IO 调度器，并设为全局默认 |
| `bore_enable` | `true` / `false` | `false` | BORE 调度器。和风驰可共存，按需开 |
| `unicode_fix` | `true` / `false` | `true` | unicode 零宽字符路径绕过修复 |
| `rekernel_enable` | `true` / `false` | `true` | Re:Kernel。装了 NoActive / Freezer 就留着 |
| `baseband_guard` | `true` / `false` | `true` | 基带保护，阻止对非用户分区的写入 |
| `better_net` | `true` / `false` | `true` | ipset / iptables 扩展 / IPv6 NAT / BPF 流解析 |
| `droidspaces_enable` | `false` / `standard` / `extend` | `false` | Droidspaces 容器。`standard` = 容器 + ntsync，`extend` = 再加 evdi 等测试项 |
| `ccache_update` | `true` / `false` | `false` | 把本次 ccache 覆盖回仓库缓存。改了配置或源码后要开 |
| `ccache_debug` | `true` / `false` | `false` | 额外上传 ccache 调试日志，排错用 |
| `kernel_suffix` | 自定义字符串 | 空 | 内核版本后缀。留空用默认，开头不要加连字符 |

跑完会自动创建 Release 并上传 `AnyKernel3_*.zip`，artifacts 里也留一份。

### 本地编译

```bash
cd local
chmod +x builder_6.6.118.sh
./builder_6.6.118.sh
```

脚本会一项项问过来，全程回车就是用默认值。也可以用环境变量覆盖，比如 `MANIFEST`、`SELF_REPO`、`SELF_BRANCH`、`ACK_TAG`。

## 刷之前看一眼

- 产物是 AnyKernel3 包，只写 boot 分区，不动 dtbo / vendor_boot。
- 包里 `devicecheck=0`，**不校验机型**。刷错机器直接变砖，确认自己的 SoC 和型号再动手。
- 先备份 boot 分区。KernelFlasher 之类的工具都行。
- 第一次建议 `fastboot boot <boot.img>` 先试起来，确认能开机、基带和传感器正常，再持久刷入。
- SUSFS 要配套的管理器，KernelSU 管理器版本得 ≥ 32620（对应 SUSFS v2.4.0）。
- 新版 KSU 管理器（KernelSU Next 除外）需要元模块（metamodule）才能挂载模块，第一次用或者从旧版升上来，先装一个。
- 从 lz4kd 版内核换回非 lz4kd 版之前，先把 zram 模块关掉。

## 免责声明

脚本和构建产物仅供学习研究。刷第三方内核会让设备保修失效，也有变砖、丢数据、基带或传感器异常的风险，后果自负。动手前备份 boot 分区和个人数据，确认设备型号和 SoC 对得上。
