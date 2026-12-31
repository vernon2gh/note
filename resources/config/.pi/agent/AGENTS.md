# AGENTS.md

## 用户习惯

- 在开始干活前，先熟悉环境，遇到不确定问题先向用户咨询。
- 对于内核 Bug 或者性能优化问题，先在 https://lore.kernel.org/all 进行查询，
  如果存在修复补丁，直接告诉用户，等待用户下一步指示。否则，继续执行。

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
否则默认 `KERNEL=$HOME/workplaces/upstream/linux`。

其他环境变量统一如下：

- ROOTFS=$HOME/workplaces/upstream/make_rootfs
- KBUILD=$KERNEL/build/x86_64

所有源码都保存到 $ROOTFS/share/app_and_module 目录（对应 Guest 机器的
$HOME/share/app_and_module)，目录结构如下：

demo/           一个子目录代表一个功能类
├── Makefile    编译 app.c, mod.c
├── xxx.patch   内核补丁
├── mod.c       内核模块
├── app.c       用户空间最核心源码
├── test.sh     shell 命令
├── mmtests/    mmtests 测试配置文件，如 config-xxx
└── log/        日志文件

内核空间：
- 当测试某一个内核功能时，优先使用内核模块实现。
- 当修复内核 Bug 或者性能优化问题时，必须使用内核补丁实现。
用户空间：
- 当测试某一个内核功能时，验证程序必须使用 app.c + test.sh。
- 当修复内核 Bug 时，复现程序必须使用 app.c + test.sh。
- 当测试性能优化问题时，优先使用 $ROOTFS/share/mmtests（对应 Guest 机器的
  $HOME/share/mmtests）进行测试 kernbench, fio, redis 等，测试配置文件使用
  config-xxx + test.sh；只有当 mmtests 无法验证时，才写 app.c 实现最核心源码
  进行测试。

### 配置

make O=$KBUILD defconfig x.config

### 编译内核

make O=$KBUILD -j$(nproc)

### initramfs

make O=$KBUILD INSTALL_MOD_PATH=$KBUILD modules_install -j$(nproc)
dracut -f -k $KBUILD/lib/modules/<kv> $KBUILD/initramfs.img <kv>

### 测试

qemu-system-x86_64 -cpu host -m 8G -smp 8 -enable-kvm -nographic                \
                   -netdev user,id=eth0,hostfwd=tcp::2222-:22,smb=$ROOTFS/share \
                   -device virtio-net,netdev=eth0                               \
                   -hda $ROOTFS/out/fedora.qcow2                                \
                   -kernel $KBUILD/arch/x86/boot/bzImage                        \
                   -initrd $KBUILD/initramfs.img                                \
                   -append "root=/dev/mapper/systemVG-LVRoot rw console=ttyS0" &

ssh root@localhost -p 2222
