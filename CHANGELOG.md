## 6.6.143

- 源码基线换成 ACK `android15-6.6-2026-10_r4`，补上 2026 年 Q2 至 Q4 三个季度的上游补丁
- 重做 lz4 1.10.0 与 zstd 1.5.7 补丁，旧补丁应用失败被 `|| true` 吞掉，之前发出的包 zram 一直是 1.5.2
- 修 `bbr_enable=default` 不生效
- SUSFS 补丁适配 6.6.143
- 移除 NoMount
- 新增 `uname` 与 `/proc/version` 的标识替换
- 基带保护改用上游

## 6.6.118

- 引入 BORE、unicode 修复、NoMount、基带保护上游化
- 修本地脚本里不存在的分支名
