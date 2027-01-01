#!/bin/bash

SHARE=$(pwd)/make_rootfs/share
NET="-netdev user,id=eth0,hostfwd=tcp::2222-:22,smb=$SHARE -device virtio-net,netdev=eth0"
NUMA="						\
-numa node,nodeid=0,cpus=0-3,memdev=ram0	\
-numa node,nodeid=1,cpus=4-7,memdev=ram1	\
-object memory-backend-ram,size=4G,id=ram0	\
-object memory-backend-ram,size=4G,id=ram1	\
"
EXTRA="-m 8G -smp 8 $NET"

ARCH=$1
KBUILD=$2

if [ "$(id -u)" -ne 0 ]; then
	exec sudo -- "$0" "$@"
fi

if [ ! $ARCH ]; then
	ARCH=x86_64
fi

if [ ! $KBUILD ]; then
	if [ $ARCH = "x86_64" ]; then
		KBUILD=linux/build/x86_64
	elif [ $ARCH = "arm64" ]; then
		KBUILD=linux/build/arm64
	elif [ $ARCH = "riscv64" ]; then
		KBUILD=linux/build/riscv64
	fi
fi

if [ $ARCH = "x86_64" ]; then
	#qemu-system-x86_64 -hda make_rootfs/out/rootfs.ext4	\
	#	-kernel $KBUILD/arch/x86/boot/bzImage		\
	#	-append "root=/dev/sda rw console=ttyS0"	\
	#	-enable-kvm -nographic $EXTRA

	#qemu-system-x86_64 -cpu host -hda make_rootfs/out/ubuntu.qcow2	\
	#	-kernel $KBUILD/arch/x86/boot/bzImage		\
	#	-append "root=/dev/sda1 rw console=ttyS0"	\
	#	-enable-kvm -nographic $EXTRA

	KV=$(ls -1td $KBUILD/lib/modules/*/ | head -1 | xargs -I{} basename {})
	if [ ! -z "$KV" ]; then
		dracut -f -k $KBUILD/lib/modules/$KV $KBUILD/initramfs.img $KV 2> /dev/null
	fi
	qemu-system-x86_64 -cpu host -hda make_rootfs/out/fedora.qcow2		\
		-kernel $KBUILD/arch/x86/boot/bzImage				\
		-initrd $KBUILD/initramfs.img					\
		-append "root=/dev/mapper/systemVG-LVRoot rw console=ttyS0"	\
		-enable-kvm -nographic $EXTRA
fi

if [ $ARCH = "arm64" ]; then
	if [ -f x.dtb ]; then
		DTB="-dtb x.dtb"
	fi

	qemu-system-aarch64 -M virt -cpu cortex-a57		\
		-hda make_rootfs/out/rootfs.ext4		\
		-kernel $KBUILD/arch/arm64/boot/Image $DTB	\
		-append "root=/dev/vda rw console=ttyAMA0"	\
		-nographic $EXTRA
fi

if [ $ARCH = "riscv64" ]; then
	qemu-system-riscv64 -M virt						\
		-drive file=make_rootfs/out/rootfs.ext4,format=raw,id=hd0 -device virtio-blk-device,drive=hd0	\
		-kernel $KBUILD/arch/riscv/boot/Image				\
		-append "root=/dev/vda rw console=ttyS0"			\
		-nographic $EXTRA
fi
