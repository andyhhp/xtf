#ifdef LINKER_HEADER

#ifndef __riscv
# error Bad architecture to link with
#endif

#if __riscv_xlen == 32
# error RV32 is not supported yet
#elif __riscv_xlen == 64
OUTPUT_FORMAT("elf64-littleriscv")
#else
# error Bad __riscv_xlen to link with
#endif

OUTPUT_ARCH(riscv)
ENTRY(_image_start)

#endif /* LINKER_HEADER */

#ifdef LINKER_FOOTER

__image_size = _end - _start;

#endif /* LINKER_FOOTER */
