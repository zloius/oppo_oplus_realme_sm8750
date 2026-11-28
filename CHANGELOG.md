# 更新日志

## 6.6.143 基线

换到 Google ACK `android15-6.6-2026-10_r4`，也就是 6.6.143。官方 OKI 那套停在 `2026-01_r22`，后面 Q2、Q3、Q4 三个季度都没跟。

厂商树跟 `2026-01_r22` 逐文件比过：82267 个文件一模一样，62 个改过，125 个新增。所以在 143 上把厂商那 187 个文件盖回去，比在厂商树上一个个挑上游提交省事。盖的时候 5 处冲突，都解了。

KMI 世代还是 8，`android/abi_gki_aarch64*` 一个符号没动。vermagic 只差版本号那一段，而 `same_magic()` 在带 CRC 的时候会跳过第一段再比，vendor 模块照样加载。

### 修复

BBR 设成默认一直没生效。`net/ipv4/Kconfig` 这块是个 choice，`CONFIG_DEFAULT_TCP_CONG` 只是它的回显字段，往 defconfig 里写那个名字，`olddefconfig` 会按 choice 重算回 cubic。改成选 `CONFIG_DEFAULT_BBR` 才管用。

lz4 1.10.0 和 zstd 1.5.7 的补丁其实从来没打上过。`001-lz4.patch`、`002-zstd.patch` 是照着更早的内核写的，6.6.118 上就 apply 不了，脚本里挂着 `|| true` 所以一直没人发现，发出去的包 zram 用的还是厂商自带的 zstd 1.5.2。按 6.6.143 重做了一份，两套基线都能打，构建时用 grep 卡版本宏。

lz4 和 lz4kd 能同时勾。两个都往 zram 的 crypto 层动，一起开会出一个自相矛盾的镜像。现在都开就在构建前退出，本地脚本一样。

`kernel_suffix` 填了会被替成空串，sed 里引用的变量名根本不存在。改成读 `KERNEL_SUFFIX_SAFE`。

补丁失败以前一律放过去，现在分开了：SUSFS 主补丁、Maphides、lz4、zstd、config 这五个挂了就停，其余可选的挂了打个警告继续。

### 去掉

NoMount 的内核态补丁和开关删了。上游 README 自己写着 GKI 用预编译 LKM 就行，编进内核白占常驻内存，内核一更新还得重编。

### 新增

SUSFS 主补丁做了 143 适配。上游那份 `fs/proc/task_mmu.c` 的 hunk 6 对着的是没花括号的老写法，143 早就是花括号版，再打就 reject，而补丁自己的 hunk 7 本来就是给花括号版的。删掉 hunk 6，后面的行号往前挪，两套基线都能干净打上。

内核标识能改成原厂的样子了：`stock_uname_release`、`stock_uname_version`、`stock_uname_compile`，分别对应 `UTS_RELEASE`、`UTS_VERSION`、`KBUILD_BUILD_USER/HOST`。这三个都是编译期常量，所以 `uname -r`、`uname -v`、`/proc/version`、`/proc/sys/kernel/osrelease` 读出来天然一致，不会像运行期 hook 那样两处对不上。

镜像里另外几处能看出编译来源的也一并处理了：`/proc/config.gz` 头上的版本行、`CONFIG_KSU_FULL_NAME_FORMAT` 里的作者后缀、`/proc/version` 的构建机名、AnyKernel3 的 `kernel.string`。

包名和 Release 标题也跟着伪装串走，不然包外面写着 6.6.143，里面 uname 是 118。

基带保护换成上游 `vc-teahouse/Baseband-guard` 的 setup 脚本，原来那个 fork 停在 2026-03。

unicode 路径修复默认打开。

BORE 做成可选项。跟风驰不冲突，`kernel/sched/hmbird.h` 的 `next_active_class()` 在风驰开着的时候跳过 `fair_sched_class`，关着的时候跳过 `hmbird_sched_class`，跑起来只有一个在选核。

Re-Kernel 加上了，配 NoActive 或 Freezer 用。

网络增强那个开关开的是 ipset（16 种后端全带）、`NETFILTER_XT_SET`、`XT_MATCH_ADDRTYPE`、`BPF_STREAM_PARSER`、IPv6 NAT 和 masquerade。

### 已知的

Re-Kernel 的 netfilter 钩子其实没编进去。头文件定义的是 `REKERNEL_NETFILTER`，`rekernel.c` 里判断的是 `NETWORK_FILTER`，宏名对不上，`register_netfilter()` 那段落在未定义分支里。别的功能不受影响，也不会每包多一次开销。

143 的 `gki_defconfig` 把 `CONFIG_MEMFD_ASHMEM_SHIM` 和 `CONFIG_TLS=m` 拿掉了。前者换成 `CONFIG_ANDROID_WRAPFD`，依赖老 shim 的闭源模块可能起不来；后者没了，走内核 TLS 卸载的应用会退回用户态算。

zstd 1.6.0 和 lz4 1.11.1 只有用户态，内核这边没人移植过，1.5.7 / 1.10.0 已经是能拿到的最高。

BBRv3 要 `.skb_marked_lost` 和 `.tso_segs` 两个 6.6 里没有的 TCP 回调，得动 TCP 栈核心，没做。

## 6.6.118 基线

- 加了 BORE、unicode 修复、NoMount（后来删了）、基带保护换上游
- 本地脚本里的分支名原先写的是 `sm8750_v_16.0.0_oneplus_13_6.6.118`，远端根本没这个分支，实际是 `sm8750_b_*`
- 加了 `.gitattributes`，补丁和 shell 脚本统一 LF，不然在 CI 上会因为 CRLF 打不上
