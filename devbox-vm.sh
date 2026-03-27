#!/usr/bin/env bash

sudo qemu-system-x86_64 \
  -accel hvf \
  -m 2G \
  -smp 1 \
  -cpu host \
  -drive file=debian-vm.qcow2,format=qcow2 \
  -nic vmnet-shared \
  -nographic \
  -serial mon:stdio