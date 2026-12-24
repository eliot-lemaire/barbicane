#!/bin/bash

set -e

dir="$PWD"
echo "$dir"

if [ "$1" == "-r" ]; then
    echo "Release Build"
    cmake -G Ninja -S "$dir" -B "$dir/build-release"
    ninja -C build-release

    elf=$(find "$dir/build-release" -maxdepth 1 -name "*.elf")

    openocd -f interface/cmsis-dap.cfg -f target/rp2350.cfg -c "adapter speed 5000" -c "program "$elf" verify reset exit"

    echo "Flashed : $elf"

elif [ "$1" == "-d" ]; then
    echo "Debug Build"
    cmake -G Ninja -S "$dir" -B "$dir/build-debug" -DCMAKE_BUILD_TYPE=Debug
    ninja -C build-debug

    elf=$(find "$dir/build-debug" -maxdepth 1 -name "*.elf")

    openocd -f interface/cmsis-dap.cfg -f target/rp2350.cfg -c "adapter speed 5000" -c "program "$elf" verify reset exit"

    echo "Flashed : $elf"

else
    echo "Non valid flag"
    echo "Reminder : -d for debug build or -r for release build."
    exit 1

fi