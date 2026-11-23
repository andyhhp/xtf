#include <xtf/asm_macros.h>

#include <arch/image.h>
#include <arch/page.h>

        .section ".text.head", "ax", %progbits

/*
 * Linux RISC-V Image header (Documentation/arch/riscv/boot-image-header.rst),
 * which Xen requires to load a domain kernel.
 */
GLOBAL(_image_start)
        .option push
        .option norvc                   /* code0 must be a 4-byte insn */
        j       entry                   /* code0 */
        .option pop
        .word   0                       /* code1 */
        .balign 8
        .dword  0                       /* text_offset */
        .dword  __image_size            /* image_size */
        .dword  0                       /* flags */
        .word   RISCV_HEADER_VERSION
        .word   0                       /* reserved 1 */
        .dword  0                       /* reserved 2 */
        .ascii RISCV_IMAGE_MAGIC
        .ascii RISCV_IMAGE_MAGIC2
        .word   0                       /* reserved 3 */

entry:
        /* Zeroing .bss section */
        lla t0, __start_bss
        lla t1, __end_user_bss
1:      sd zero, (t0)
        addi t0, t0, 8
        bltu t0, t1, 1b

        /* sp = &boot_stack[PAGE_SIZE] */
        lla      sp, boot_stack + PAGE_SIZE

        call    test_main

1:      wfi
        j       1b

/*
 * Local variables:
 * tab-width: 8
 * indent-tabs-mode: nil
 * End:
 */
