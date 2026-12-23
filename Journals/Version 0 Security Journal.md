## 0 - Setup
I cannot defend what I cannot list. In real life, we will use an SBOM to track the versions of our software. When a flaw is announced in a tool, the first thing we will look for is the version. If we don't know the version, our product could be vulnerable. 

## 1 - Toolchain
We decide what ends up on the chip and what runs, but we cannot read all the source code of the tools we use. We are trusting it. The build chain is part of the attack surface.

## 2 - CMake and Board Settings
A build that is built for the wrong chip is not correct. Config management is used to say what our program was built for, what it was built from and the versions. Our Cmake is a record. Also, if we can't tell what the program is for, we have no guarantee the code is safe. Knowing the target is the first step of an integrity check.

## 3 - Building
The firmware is readable by anyone who gets the .elf. For an attacker it's a map to the program. In production, we never ship these, or we strip them. Knowing the size of the binary is important, as if it grows, it's suspicious. 

## 4 - Debug Chain and SWD
In production, we will disable or lock debug, as an attacker can take control with a small probe. In aerospace, the debug is controlled and logged. 

## 5 - Flash
An attacker can replace the firmware with the probe, so we need to lock it down. We need to check the firmware matches what we uploaded. 

## 6 - Halting 
I just froze a CPU with no authentication. An attacker can do the same. Debugging is equally a technology to trust. We will also freeze the cpu for investigations or fault analysis. 

## 7 - Moving and Looking Debug
We can read a value with no authentication. We can equally see the control flow by looking at $pc and stepping. It shows the attacker the path the program takes. 

## 8 - Debug and Release Build
A debug build shipped is a leak and helps attackers analyse your code. We need to test the debug build but the release build as well, otherwise we are shipping something we haven't tested. Sometimes optimising takes out code that protects features, so we need to keep that in mind. 

## 9 - Watchpoints and set var
Defenders use watchpoints to detect a value running past its boundaries, for example. Attackers can use `set var` to bypass defenses or read and replace values in memory. The program can't tell who changed a value (Attacker, radiation...). 

## 10 - Github
Github remembers everything we commit even after we delete it. Git never checks the author; anyone can claim to be anyone.