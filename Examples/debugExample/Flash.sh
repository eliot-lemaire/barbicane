#!/bin/bash

# Replace the paths to the probe and chip for openocd commands!

if [ "$1" == "-r" ]; then
    echo "Release Build"
    cmake -G Ninja -S . -B build-release
    ninja -C build-release

    # REPLACE HERE
    openocd -f path/to/cmsis-dap.cfg -f path/to/rp2350.cfg -c "adapter speed 5000" -c "program ./build-release/blink.elf verify reset exit"

elif [ "$1" == "-d" ]; then
    echo "Debug Build"
    cmake -G Ninja -S . -B build-debug -DCMAKE_BUILD_TYPE=Debug
    ninja -C build-debug

    # REPLACE HERE
    openocd -f path/to/cmsis-dap.cfg -f path/to/rp2350.cfg -c "adapter speed 5000" -c "program ./build-debug/blink.elf verify reset exit"

else
    echo "Non valid flag"

fi