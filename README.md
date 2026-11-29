# 欧加真 SM8750 / MT6991 6.6 风驰内核构建工程

[![Stars](https://img.shields.io/github/stars/zloius/oppo_oplus_realme_sm8750)](https://github.com/zloius/oppo_oplus_realme_sm8750/stargazers)
[![Releases](https://img.shields.io/github/v/release/zloius/oppo_oplus_realme_sm8750)](https://github.com/zloius/oppo_oplus_realme_sm8750/releases)
[![Issues](https://img.shields.io/github/issues/zloius/oppo_oplus_realme_sm8750)](https://github.com/zloius/oppo_oplus_realme_sm8750/issues)

OPPO / 一加 / 真我 骁龙 8 Elite（SM8750）与天玑 9400+（MT6991）机型的 6.6 内核。GitHub Actions 云端编译，产物为 AnyKernel3 刷写包。

## 基线

默认 Google ACK `android15-6.6-2026-10_r4`（6.6.143），叠加欧加厂商 overlay。一加官方源码停在 `2026-01_r22`，之后三个季度的补丁没有合入。

| 值 | 源码 |
|---|---|
| `143`（默认） | ACK `2026-10_r4` = 6.6.143 + `other_patch/oplus_6.6.143_overlay.patch` |
| `118` | 一加 OKI `sm8750_b_16.0.0_oneplus_13_6.6.118` 原样 |

KMI 世代 8，`android/abi_gki_aarch64` 在 118 与 143 之间无差异，vendor 模块可继续加载。

## 功能

- 风驰 scx 调度器，与官方风驰内核行为一致
- ADIOS IO 调度器，[firelzrd/adios](https://github.com/firelzrd/adios)
- 可选 BORE 5.9.6，[firelzrd/bore-scheduler](https://github.com/firelzrd/bore-scheduler)，与风驰运行期互斥
- MGLRU、uclamp、O2 编译
- KSU 分支：BakaSU / SukiSU Ultra / KernelSU Next / KernelSU / 无
- SUSFS v2.4.0，含 6.6.143 适配，[susfs4oki](https://github.com/cctv18/susfs4oki)
- Maphides 文件隐藏，[@WildKernels](https://github.com/WildKernels/kernel_patches)，无条件编入
- unicode 零宽字符路径绕过修复
- [Mountify](https://github.com/backslashxx/mountify) 支持
- Re:Kernel，配合 NoActive / Freezer
- 基带保护，[vc-teahouse/Baseband-guard](https://github.com/vc-teahouse/Baseband-guard)
- lz4 1.10.0 + zstd 1.5.7，含 ARM64 汇编解压
- ipset（16 种后端）、iptables 扩展、IPv6 NAT、BPF 流解析
- BBR / Brutal 等拥塞控制算法
- Droidspaces 容器，standard / extend 两档
- KPM，基于 [KPatch-Next](https://github.com/KernelSU-Next/KPatch-Next)
- 内核标识可替换为指定版本号与编译信息

未做：GKI 免清 data 刷入、zram 内置化、kexec、BBRv3。

## 使用

Actions 页面选 `fastbuild_6.6.118`，`Run workflow`。默认值即推荐配置。

工作流里的参数类型决定页面控件：`boolean` 是勾选框，勾上为 `true`，不勾为 `false`；`choice` 是下拉框，只能从列出的值里选；`string` 是输入框，填什么就是什么。

| 参数 | 类型 | 可选值 | 默认 | 说明 |
|---|---|---|---|---|
| `kernel_baseline` | choice | `143` / `118` | `143` | 源码基线 |
| `ksu_type` | choice | `bakasu` / `sukisu` / `ksunext` / `ksu` / `none` | `bakasu` | KernelSU 分支，`none` 不带 Root |
| `susfs_enable` | boolean | `true` / `false` | `true` | SUSFS |
| `kpm_enable` | boolean | `true` / `false` | `false` | KPM，需配套模块 |
| `lz4_enable` | boolean | `true` / `false` | `true` | lz4 1.10.0 + zstd 1.5.7 |
| `lz4kd_enable` | boolean | `true` / `false` | `false` | LZ4KD，与上项互斥，需配套 zram.ko |
| `bbr_enable` | choice | `false` / `true` / `default` | `false` | `true` 仅编入算法，`default` 设为默认 |
| `adios_enable` | boolean | `true` / `false` | `true` | ADIOS，并设为全局默认 |
| `bore_enable` | boolean | `true` / `false` | `false` | BORE |
| `unicode_fix` | boolean | `true` / `false` | `true` | unicode 路径修复 |
| `rekernel_enable` | boolean | `true` / `false` | `true` | Re:Kernel |
| `baseband_guard` | boolean | `true` / `false` | `true` | 基带保护 |
| `better_net` | boolean | `true` / `false` | `true` | ipset / iptables / IPv6 NAT |
| `droidspaces_enable` | choice | `false` / `standard` / `extend` | `false` | Droidspaces，`extend` 多编入 evdi |
| `ccache_update` | boolean | `true` / `false` | `false` | 回写 ccache，改配置后需开启 |
| `ccache_debug` | boolean | `true` / `false` | `false` | 上传 ccache 调试日志 |
| `kernel_suffix` | string | 自定义，如 `-custom` | 空 | 追加到内核版本号，空则不加 |
| `stock_uname_release` | string | `uname -r` 的完整值，如 `6.6.118-android15-8-g9bc34d5b0c79-abogki53745965-4k` | 空 | 留空则用真实版本号 |
| `stock_uname_version` | string | `uname -v` 的完整值，如 `#1 Wed Jul 22 09:32:35 UTC 2026` | 空 | 留空则用本次构建时间 |
| `stock_uname_compile` | string | `user@host`，如 `build-user@build-host` | `build-user@build-host` | `/proc/version` 括号里的编译者 |

编译完成后自动建 Release 并上传 zip，artifacts 里另存一份。

本地编译：

```bash
cd local
chmod +x builder_6.6.118.sh
./builder_6.6.118.sh
```

## 刷入

- 只写 boot 分区的 Image，不动 dtbo 与 vendor_boot
- `devicecheck=0`，不校验机型，刷错机型开不了机
- 先备份 boot，可先 `fastboot boot` 试启动
- SUSFS 需管理器版本不低于 32620
- 除 KernelSU Next 外，各分支需配合元模块才能挂模块
- 从 lz4kd 版换回普通版前先关掉 zram

## 鸣谢

基于 [@cctv18](https://github.com/cctv18) 的 [oppo_oplus_realme_sm8750](https://github.com/cctv18/oppo_oplus_realme_sm8750) 二次开发，脚本框架、ccache-ECS 与多数补丁移植来自该项目。

- [@firelzrd](https://github.com/firelzrd) — ADIOS、BORE
- [@ferstar](https://github.com/ferstar) — lz4 / zstd 更新补丁
- [@Xiaomichael](https://github.com/Xiaomichael) — lz4 / zstd 补丁移植
- [@WildKernels](https://github.com/WildKernels) — [kernel_patches](https://github.com/WildKernels/kernel_patches)
- [@showdo](https://github.com/showdo) — 基带保护原作者
- [@vc-teahouse](https://github.com/vc-teahouse) — Baseband-guard
- [@backslashxx](https://github.com/backslashxx) — Mountify
- [@tiann](https://github.com/tiann) — KernelSU
- [@osm0sis](https://github.com/osm0sis) — AnyKernel3，打包模板用 [@cctv18](https://github.com/cctv18/AnyKernel3) 的分支
- [SukiSU-Ultra](https://github.com/SukiSU-Ultra/SukiSU-Ultra)、[ShirkNeko/susfs4ksu](https://github.com/ShirkNeko/susfs4ksu)、[SukiSU_patch](https://github.com/SukiSU-Ultra/SukiSU_patch)、[pershoot/KernelSU-Next](https://github.com/pershoot/KernelSU-Next)、[Baka-SU/BakaSU](https://github.com/Baka-SU/BakaSU)、[KPatch-Next](https://github.com/KernelSU-Next/KPatch-Next)
- [Android Common Kernel](https://android.googlesource.com/kernel/common)、[Clang / LLVM](https://llvm.org/)

## 免责

仅供学习研究。刷第三方内核会失保，存在无法启动、数据丢失、基带异常等风险，后果自负。
