#!/usr/bin/env bash

sudo qemu-system-x86_64 \
  -accel hvf \
  -m 256 \
  -smp 1 \
  -cpu host \
  -drive file=debian-vm.qcow2,format=qcow2 \
  -nic vmnet-bridged,ifname=en0,model=e1000 \
  -nographic \
  -serial mon:stdio