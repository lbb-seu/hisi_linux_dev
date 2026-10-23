#!/bin/bash
set -euo pipefail
out=${1:-/tmp/hisi-selftest}
mkdir -p "$out"
cd /opt/hisi/tests/toolchain
cc=arm-v01c02-linux-musleabi-gcc
cxx=arm-v01c02-linux-musleabi-g++
flags=(-mcpu=cortex-a7 -mfpu=neon-vfpv4 -mfloat-abi=softfp -O2 -Werror)
"$cc" --version >"$out/compiler.txt"
"$cc" "${flags[@]}" hello.c -o "$out/hello-c"
"$cxx" "${flags[@]}" hello.cpp -o "$out/hello-cpp"
"$cc" "${flags[@]}" -I"$HISI_SDK_ROOT/include" mpp.c -L"$HISI_SDK_ROOT/lib" -Wl,-rpath-link,"$HISI_SDK_ROOT/lib" -lss_mpi -lss_mpi_sysmem -lsecurec -lpthread -lm -ldl -o "$out/mpp"
for name in hello-c hello-cpp mpp; do
 readelf -h -A -l -d -W "$out/$name" >"$out/$name.elf.txt"
 grep -q 'Machine:.*ARM' "$out/$name.elf.txt"
 grep -q 'Flags:.*Version5 EABI, soft-float ABI' "$out/$name.elf.txt"
 grep -q 'Tag_CPU_arch: v7' "$out/$name.elf.txt"
 grep -q 'Tag_FP_arch: VFPv4' "$out/$name.elf.txt"
 grep -q 'Requesting program interpreter: /lib/ld-musl-arm.so.1' "$out/$name.elf.txt"
 if grep -qE '\((RPATH|RUNPATH)\)' "$out/$name.elf.txt"; then exit 1; fi
 sha256sum "$out/$name"
done
readelf -Ws "$out/mpp" >"$out/mpp.symbols.txt"
grep -q 'UND.*ss_mpi_sys_init' "$out/mpp.symbols.txt"
grep -q 'Shared library: \[libss_mpi.so\]' "$out/mpp.elf.txt"
grep -q 'Shared library: \[libstdc++.so.6\]' "$out/hello-cpp.elf.txt"
printf 'PASS: ARM C/C++ and real MPP symbol link; static ELF checks only.\n'
