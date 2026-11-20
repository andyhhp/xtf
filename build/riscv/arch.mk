# Architecture specific configuration for riscv

# Xen only runs RV64 guests for now.
ARCH_ENVS := riscv64

# Default guest configfile
defcfg-riscv := $(ROOT)/config/default-riscv.cfg.in

# $(env)_guest => defcfg-* selector
riscv64_guest := riscv

# $(env)_arch mapping, only RV64 supported now.
riscv64_arch := rv64

# Flags which must match between C and assembly.
RISCV_FLAGS := -march=rv64imac -mabi=lp64 -mno-relax -msmall-data-limit=0

COMMON_AFLAGS += $(RISCV_FLAGS)
COMMON_CFLAGS += $(RISCV_FLAGS) -mcmodel=medany

# Compilation recipe for riscv64
# riscv64 needs linking normally, then converting to a binary format
define build-riscv64
	$(LD) $$(LDFLAGS_riscv64) $$(DEPS-riscv64) -o $$@.tmp
	$(OBJCOPY) $$@.tmp -O binary $$@
	rm -f $$@.tmp
endef
