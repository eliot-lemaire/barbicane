#!/bin/bash
set -e

ninja -C /home/eliot/Projects/PicoSpaceSim/blink_simple/build

openocd -f /home/eliot/dev/openocd/tcl/interface/cmsis-dap.cfg -f /home/eliot/dev/openocd/tcl/target/rp2350.cfg -c "adapter speed 5000" -c "program /home/eliot/Projects/PicoSpaceSim/blink_simple/build/blink.elf verify reset exit"
