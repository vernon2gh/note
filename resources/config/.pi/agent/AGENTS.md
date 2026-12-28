# AGENTS.md

## 代码导航

当分析 Linux 内核源码时，以下任务**必须**使用对应 LSP 工具

| 任务 | 工具 |
|---|---|
| 查找定义 | `lsp_definition` |
| 查找引用、调用关系 | `lsp_references` |
| 查看类型信息 | `lsp_hover` |


如果以上工具均无法使用时，才回退使用其他默认工具。

## 测试环境

如果 workplaces 是 Linux 内核源码，`KERNEL=当前内核源码路径`；
否则默认 `KERNEL=~/workplaces/upstream/linux`。

其他环境变量统一如下：

- KBUILD=$(KERNEL)/build/x86_64
- KIMAGE=$KBUILD/arch/x86/boot/bzImage
- ROOTFS=~/workplaces/upstream/make_rootfs

所有源码都保存到 $ROOTFS/share/app_and_module 目录（对应 Guest 机器的
$HOME/share/app_and_module)，目录结构如下：

demo/           一个子目录代表一个功能类
├── Makefile    编译 app.c, mod.c
├── xxx.patch   （可选）内核补丁
├── mod.c       （可选）内核模块
├── app.c       用户空间最核心源码
├── test.sh     shell 命令
└── log/        日志文件

如果是修复内核 Bug 或者性能优化问题，必须使用内核补丁实现；
如果是测试某一个内核功能，优先使用内核模块实现。
用户空间，优先使用开源命令测试（如：build kernel, fio, redis, MongoDB YCSB等），
仅无法验证时才写 app.c 实现最核心源码进行测试。

### 配置

make O=$KBUILD defconfig x.config

### 编译

make O=$KBUILD -j$(nproc)

### 测试

qemu-system-x86_64 -cpu host -m 8G -smp 8 -enable-kvm -nographic                \
                   -netdev user,id=eth0,hostfwd=tcp::2222-:22,smb=$ROOTFS/share \
                   -device virtio-net,netdev=eth0                               \
                   -hda $ROOTFS/out/ubuntu.qcow2 -kernel $KIMAGE                \
                   -append "root=/dev/sda1 rw console=ttyS0" &

ssh root@localhost -p 2222
