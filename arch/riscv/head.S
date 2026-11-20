#include <xtf/asm_macros.h>

#include <arch/page.h>

        .section ".text.head", "ax", %progbits

GLOBAL(_image_start)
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
