## 0 - Setup

Installed required software.
SBOM - Software Bill of Materials

| Role           | Program                  | Version                                                              |
| -------------- | ------------------------ | -------------------------------------------------------------------- |
| Cross-compiler | arm-none-eabi-gcc        | gcc version 16.2.0 (Arch Repository)                                 |
| Cross-debugger | arm-none-eabi-gdb        | GNU gdb (GDB) 17.2                                                   |
| CMake          | cmake                    | cmake version 4.4.5                                                  |
| Build runner   | ninja                    | 1.13.2                                                               |
| OpenOCD        | openocd (pi fork)        | Open On-Chip Debugger 0.12.0+dev-00004-gacff23ffd (2026-07-27-22:52) |
| picotool       | picotool                 | picotool v2.3.1 (Linux, GNU-16.2.1, Release)                         |
| git            | git                      | git version 2.56.1                                                   |
| picoSDK        | PICO_SDK_VERSION_MAJOR 2 | 2.3.1                                                                |

Hardware:
Raspberry Pi Pico 2 H paired with the Debug Probe. 

## 1 - Toolchain

Current toolchain.

| Item        | Role                                                                                                                                            | IN                             | OUT                                              |
| ----------- | ----------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------ | ------------------------------------------------ |
| Compiler    | Turns text into machine code with gaps for the memory to be filled in.                                                                          | .c                             | .o (object)                                      |
| Linker      | Fills in the memory gaps by looking at the pico's linker script (.ld file on your computer) and deciding where things go.                         | .o + linkerscript              | .elf                                             |
| binutils    | A collection of tools for handling compiled code                                                                                                | .elf                           | .asm                                             |
| CMake       | Makes compiler instructions for the specifics of the code and chip so that we don't have to do it by hand. Makes build files.                    | .CMake file with the specifics | build files for ninja or make                    |
| make/ninja  | Runs the compiler and linker in the right order and only rebuilds what changed. Ninja is faster and more modern.                                | .c and the build files         | a compiled program .elf                          |
| Pico SDK    | Prewritten functions to work with the pico.                                                                                                     | nothing                        | functions we can use                             |
| picotool    | Talks to the Pico over USB                                                                                                                      | .elf                           | flashed file                                     |
| openOCD     | Bridges gdb and the debug probe.                                                                                                                | gdb commands                   | SWD commands sent via the probe.                 |
| gdb         | The debugger you type into. Uses .elf to see the memory in human form                                                                           | .elf                           | a human readable output                          |
| Debug Probe | A USB-to-SWD adapter. It translates OpenOCD’s commands into SWD signals to the Pico’s debug port, which can read/write memory and halt the CPU. | OpenOCD’s commands over USB    | SWD signals to the chip, results back to OpenOCD 

## 2 - CMake and Board Settings

Studying the basic CMake layout.

```
cmake_minimum_required(VERSION 3.13)

set(PICO_BOARD pico2)

include(pico_sdk_import.cmake) # Finds the SDK and setup toolchain

project(blink C CXX ASM)

pico_sdk_init()

add_executable(blink
    blink.c
)

target_link_libraries(blink pico_stdlib)

pico_add_extra_outputs(blink) # Converts build into other formats.
```

## 3 - Building

Files in dir : `blink_simple.c  CMakeLists.txt  pico_sdk_import.cmake`.
Used `cmake -G Ninja -S . -B build` to init the config with the ninja generator: -G (generator), -S (source directory), -B (build directory).
I built it by going into the build dir and using `ninja`.

1) `cmake -G Ninja -S . -B build` for config
2) `ninja` in build folder to compile.

Different outputs and usage:

| File type     | Use Case                                                                        |
| ------------- | ------------------------------------------------------------------------------- |
| blink.bin     | Raw machine code. Goes into the flash and is read by the cpu.                   |
| blink.dis     | Disassembly, human readable form of the program                                |
| blink.elf     | Machine code with the debug info. function names, lines, var types...           |
| blink.uf2     | Binary with the place it should go in the flash, so that we can drag and drop.  |
| blink.elf.map | A map of the program with function names, sizes and locations.                  |
We can use the size command to see how the storage is distributed.
```
[eliot@archlinux build]$ size blink.elf
   text	   data	    bss	    dec	    hex	filename
  17616	      0	    780	  18396	   47dc	blink.elf
```

I opened `blink.elf.map` and found the `main` function is stored at `0x100001e0`.

## 4 - Debug Chain and SWD

We use 2 programs : gdb (running on terminal 1 acting as the client), and OpenOCD (running on terminal 2 acting as the server). They communicate over TCP on localhost. We use port D on the debug probe to debug. 

gdb : Reads the .elf to find the address of a function, for example. Then, if we want to set a breakpoint, it will craft a generic command for setting a breakpoint at the address for our architecture. 

OpenOCD : Takes the generic command and turns it into an SWD command made for our chip.

Probe : Just wiggles the wires to command the debug unit over SWD. 

Unit : A separate block from the CPU cores in the chip, so it can command the CPU.
So the debugger still works even if the CPU cores have crashed, because it doesn't run the program and it has a different path to the cores and the memory.
If the main chip's clock stops, the debug unit wont work either. 

## 5 - Flash

Either flash by dragging the `.uf2` file to the chip.
Or using a command with the debug probe. 

To flash over the debug probe, it needs info. We need to tell it which debug probe we are using and the chip we will be flashing.

`/home/eliot/dev/openocd/tcl/interface/cmsis-dap.cfg` - probe
`/home/eliot/dev/openocd/tcl/target/rp2350.cfg`  - chip

Full command :
`openocd -f /home/eliot/dev/openocd/tcl/interface/cmsis-dap.cfg -f /home/eliot/dev/openocd/tcl/target/rp2350.cfg -c "adapter speed 5000" -c "program blink.elf verify reset exit"` 

We need to set the speed to 5Mhz. It will then verify the flash, reset, and exit so it starts fresh.

Important info in output after flashing:

| thing we are looking for                                                                        | result in the openOCD output                                                                                                                                             |
| ----------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| OpenOCD version                                                                                 | Open On-Chip Debugger 0.12.0+dev-00004-gacff23ffd (2026-07-27-22:52)                                                                                                     |
| probe line (VID is the usb vendor ID and serial is the serial number of the probe).             | Info : Using CMSIS-DAPv2 interface with VID:PID=0x2e8a:0x000c, serial=E665485457326B26                                                                                   |
| transport line (DPIDR id that the debug probe sends back. Shows that it's connected to the chip) | Info : CMSIS-DAP: SWD supported<br>Info : CMSIS-DAP: Interface Initialised (SWD)                                                        Info : SWD DPIDR 0x4c013477 DPv3 |
| target line                                                                                     | Info : RP2350 rev 2                                                                                                                                                      |
| nb breakpoints & watchpoints - (8 breakpoints and 4 watchpoints per core).                     | Info : rp2350.cm0 target has 8 breakpoints, 4 watchpoints<br>Info : rp2350.cm1 target has 8 breakpoints, 4 watchpoints                                                   |
| port gdb would use                                                                              | Info : Listening on port 3333 for gdb connections                                                                                                                        |

## 6 - Halting

Terminal 1 : `arm-none-eabi-gdb blink.elf` to start gdb
Terminal 2: `openocd -f /home/eliot/dev/openocd/tcl/interface/cmsis-dap.cfg -f /home/eliot/dev/openocd/tcl/target/rp2350.cfg -c "adapter speed 5000"` to start OpenOCD.

All in gdb terminal 1:

| Command                                 | Info                               |
| --------------------------------------- | ---------------------------------- |
| `target extended-remote localhost:3333` | Connect to OpenOCD                 |
| `monitor reset halt`                    | Restart the program to start fresh |
| `break main`                            | Set a breakpoint at main func      |
| `continue`                              | Halts at breakpoint                |
| `info breakpoint`                       | Returns info of breakpoints        |

## 7 - Moving and Looking Debug

To look through the program I first built in debug mode (next chapter) so that nothing is optimised. 

We can use `next` to go line by line. Ex:
```
1        pico_led_init();
(gdb) next
33            pico_set_led(true);
(gdb) next
34            sleep_ms(LED_DELAY_MS);
(gdb) next
35            pico_set_led(false);
(gdb) next
36            sleep_ms(LED_DELAY_MS);
```
The line we see is the one it will run next. 

`step` will go into the function. Ex:
```
value=value@entry=true)
    at /home/eliot/pico-sdk/src/rp2_common/hardware_gpio/include/hardware/gpio.h:1182
1182	    gpioc_bit_out_put(gpio, value);
```
We are in the function at line 1181.

To escape we use `finish` a few times until we are in the main program.

I added a variable, number, that adds each loop. 
```
(gdb) print number
$3 = 149
```

Using /x, we can see it in hex
```
(gdb) print/x number
$4 = 0x95
```

Using /d, we can see it in decimal
```
(gdb) print/d number
$5 = 149
```

We will use `print &number` to see its address
```
(gdb) print &number
$6 = (int *) 0x200007b4 <number>
```

I did `info registers pc sp` to see inside the pc and sp registers.
```
(gdb) info registers pc sp
pc             0x10000b14          0x10000b14 <sleep_until+92>
sp             0x20081fc0          0x20081fc0
```

We can also see where the register is stored
```
(gdb) info symbol $pc
main + 38 in section .text
```

We use the examine memory command to read raw memory .
```
(gdb) x/1xw 0x200007b4
0x200007b4 <number>:	0x0000002e
(gdb) x/1dw 0x200007b4
0x200007b4 <number>:	46
```
x/ is just the prefix, then 1 is the amount of bytes we want to see, then x or d is the output type, like hex or decimal, and w is how we want to see it, in bytes or words.

```
(gdb) print $pc
$6 = (void (*)()) 0x10000202 <main+6>
```
We got A ($ is to say that it's a register, not a variable).
```
(gdb) print $pc
$7 = (void (*)()) 0x1000020a <main+14>
```
After doing next once we got B.

So we can see it jumped by 8 bytes
```
(gdb) print 0x1000020a - 0x10000202
$8 = 8
```

We will look at the next 5 instructions in MEMORY. The CPU can jump, so this isn't always what the CPU would do.
```
(gdb) x/5i $pc
=> 0x1000021c <main+32>:	ldr	r0, [r4, #0]
   0x1000021e <main+34>:	bl	0x10000b5c <sleep_ms>
   0x10000222 <main+38>:	b.n	0x10000202 <main+6>
   0x10000224 <main+40>:	lsls	r4, r6, #30
   0x10000226 <main+42>:	movs	r0, #0
```

We can see that the pc has got its next instruction and it's at the top of the thing we just did
```
(gdb) print $pc
$15 = (void (*)()) 0x1000021c <main+32>
```

## 8 - Debug and Release Build


| Type    | Command                                                       |
| ------- | ------------------------------------------------------------- |
| Release | `cmake -G Ninja -S . -B build`                                |
| Debug   | `cmake -G Ninja -S . -B build-debug -DCMAKE_BUILD_TYPE=Debug` |
Size of the release .elf
```
   text	   data	    bss	    dec	    hex	filename
  17660	      0	    780	  10808	   2a38	blink.elf
```

Size of the debug .elf
```
   text	   data	    bss	    dec	    hex	filename
  26296	      0	    776	  27072	   69c0	blink.elf
```

The debug file is bigger because we keep the code as it is writen, the release build has a small amount of optimisation, so it's smaller.


## 9 - Watchpoints and set var

I added a `counter` global var and incremented it by 1 each blink.
```
(gdb) print counter
$2 = 0
```

I set a watchpoint on the counter variable and it's hardware.
```
(gdb) watch counter
Hardware watchpoint 2: counter
```
We continued.
```
(gdb) continue
Continuing.

Thread 1 "rp2350.cm0" hit Hardware watchpoint 2: counter

Old value = 0
New value = 1
0x1000029a in main () at /home/eliot/Projects/PicoSpaceSim/debugExample/blink.c:27
27	        int delay = compute_delay(LED_DELAY_MS, loop_count);
```
We stopped on the line after the line that was written. This is expected as it's hardware, and it can only detect the change after the change took place.

We can view the watchpoints with:
```
(gdb) info breakpoints
Num     Type           Disp Enb Address    What
1       breakpoint     keep y   0x1000026a in main 
                                           at /home/eliot/Projects/PicoSpaceSim/debugExample/blink.c:16
	breakpoint already hit 1 time
2       hw watchpoint  keep y              counter
	breakpoint already hit 3 times
```

We can delete a watchpoint with `delete 2` for example.

When halted, we can change the value of a var with `set var counter = 100` 

Now we have 100

```
(gdb) x/1dw &counter
0x200008ec <counter>:	100
```

I tested `set var LED_DELAY_MS = <new value>`. It's defined before compiling, at preprocessing so it will fail.   
```
(gdb) set var LED_DELAY_MS = 1000
❌️ No symbol "LED_DELAY_MS" in current context.
```

prinitng doesn't work as expected.
```
(gdb) print LED_DELAY_MS
❌️ No symbol "LED_DELAY_MS" in current context.
```

I made the program so when a variable `armed` is == 0 the led will blink, but when it's a non-zero value, it will stop blinking. I changed the variable and it started flashing, so we will keep this in mind for the cybersecurity side.

## Git cheatsheet

Your Files --add--> Staging area --commit--> Repo


Git status outputs

| Return Message                        | Meaning                                        |
| ------------------------------------- | ---------------------------------------------- |
| Untracked files                       | Git doesn't know about this file.              |
| Changes to be committed                | Picked for the next commit                     |
| Changes not staged for commit         | File git knows has changed since your last add |
| Nothing to commit, working tree clean | Nothing changed                                |

Commands

| Command                 | Info                                                                 |
| ----------------------- | -------------------------------------------------------------------- |
| `git init`              | Turns folder into repo with a hidden .git folder                     |
| `git status / -u`       | Shows status of files in repo or full paths                          |
| `git add <file>`        | Adds to staging area                                                 |
| `git commit -m " ... "` | Commits staging area                                                 |
| `git log`               | Lists commits                                                        |
| `git diff / --staged`   | Changes from your files and staging area or staging area and commit. |

For `.gitignore`, we add `build*/` for any folders that start with build. 

## Important Ideas to Remember

All in the debug build so that we can move easier. 

### 1 - `.map` 

I first set a breakpoint on main in the debug build in /src/debugExample . I then found the address of main in the output :
```
(gdb) break main
Breakpoint 1 at 0x100001f8: file /home/eliot/Projects/PicoSpaceSim/debugExample/blink.c, line 15.
```
We see that the main function starts at line 15, which is correct in the blink.c. To verify the address i opened `blink.elf.map` and found the address :
```
 .text.main     0x100001f8       0x58 CMakeFiles/blink.dir/blink.c.o
                0x100001f8                main
```

### 2 - Running Around
I will `next` twice and `step` into a function then `finish` out. I should land on the line 17 then `step` inside to `finish` and end on line 20 because `loop_count` and `unused_total` start at the same address.

### 3 - Reading pc and sp
I have read both registers:

```
(gdb) print $pc
$1 = (void (*)()) 0x10000234 <main+60>
(gdb) print $sp
$2 = (void *) 0x20081ff0
```
We use `$` for reading registers. 
Here `pc` is the program counter so the address of the next instruction. Corresponds to line 23.
Here `sp` is the stack pointer so the address of the top of the stack. So pc is in flash and sp is in ram.

Table reminding the address ranges - **Made by claude**

| Address range                         | What's there                                    |
| ------------------------------------- | ----------------------------------------------- |
| `0x00000000` – `0x00007FFF`           | **Boot ROM**: startup code built into the chip  |
| `0x10000000` – `0x103FFFFF`           | **Flash** (4 MB): the program                   |
| `0x20000000` – `0x20081FFF`           | **RAM** (520 KB): variables and stack           |
| `0x40000000` and `0x50000000` regions | **Peripherals**: timers, UART, pin setup, etc.  |
| `0xD0000000` region                   | **SIO**: fast GPIO control                      |
| `0xE0000000` region                   | **CPU core controls**, including debug features |
