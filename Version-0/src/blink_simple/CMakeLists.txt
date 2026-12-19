cmake_minimum_required(VERSION 3.13)
set(PICO_BOARD pico2)
include(pico_sdk_import.cmake)
project(blink C CXX ASM)
pico_sdk_init()
add_executable(blink
blink_simple.c
)
target_link_libraries(blink pico_stdlib)
pico_add_extra_outputs(blink)

