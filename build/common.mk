# Architecture independent/common configuration

# Target architecture: ARCH= (e.g. x86_64), defaulting to the build
# host's (uname -m). SRCARCH names its arch/ and build/ directory.
SUPPORTED_ARCH := x86 riscv
ARCH := $(or $(ARCH),$(shell uname -m))
SRCARCH := $(shell echo '$(ARCH)' | \
    sed -e 's/x86.*/x86/' -e 's/amd64/x86/' -e 's/riscv64/riscv/')
ifeq ($(filter $(SRCARCH),$(SUPPORTED_ARCH)),)
$(error Architecture '$(ARCH)' not supported)
endif

ARCH_PATH  := $(ROOT)/arch/$(SRCARCH)
BUILD_PATH := $(ROOT)/build/$(SRCARCH)

ALL_CATEGORIES     := special functional xsa utility in-development

ALL_ENVIRONMENTS   := pv64 pv32pae hvm64 hvm32pae hvm32pse hvm32 riscv64

PV_ENVIRONMENTS    := $(filter pv%,$(ALL_ENVIRONMENTS))
HVM_ENVIRONMENTS   := $(filter hvm%,$(ALL_ENVIRONMENTS))

comma := ,

COMMON_FLAGS := -pipe -nostdinc -fno-pic -I$(ROOT)/include -I$(ARCH_PATH)/include -MMD -MP

# Clang is a cross compiler on its own: when used with a GNU CROSS_COMPILE
# toolchain, give it the matching target.
ifneq ($(and $(CROSS_COMPILE),$(findstring clang,$(CC))),)
COMMON_FLAGS += --target=$(notdir $(CROSS_COMPILE:%-=%))
endif

cc-option = $(shell if [ -z "`echo 'int p=1;' | $(CC) $(1) -c -o /dev/null -x c - 2>&1`" ]; \
			then echo y; else echo n; fi)

ld-option = $(shell if $(LD) -v $(1) >/dev/null 2>&1; then echo y; else echo n; fi)

# Arrange for assembly files to have a proper .note.GNU-stack section added,
# to silence warnings otherwise issued by GNU ld 2.39 and newer.
COMMON_AFLAGS-$(call cc-option,-Wa$(comma)--noexecstack) += -Wa,--noexecstack

# Suppress warnings about LOAD segments with RWX permissions, as what we build
# aren't normal user-mode executables.
LDFLAGS-$(call ld-option,--warn-rwx-segments) += --no-warn-rwx-segments

COMMON_AFLAGS := $(COMMON_FLAGS) $(COMMON_AFLAGS-y)
COMMON_CFLAGS := $(COMMON_FLAGS) $(COMMON_CFLAGS-y)

# Include architecture specific configuration
include $(BUILD_PATH)/arch.mk

COMMON_CFLAGS += -Wall -Wextra -Werror -std=gnu99 -Wstrict-prototypes -O3 -g
COMMON_CFLAGS += -fno-common -fno-asynchronous-unwind-tables -fno-strict-aliasing
COMMON_CFLAGS += -fno-stack-protector -ffreestanding
COMMON_CFLAGS += -Wno-unused-parameter -Winline

obj-perbits :=
obj-perenv  :=

include $(BUILD_PATH)/files.mk

# Set up some common bits and pieces for specified environment
define PERENV_setup

AFLAGS_$($(1)_arch) := $$(COMMON_AFLAGS) $$(COMMON_AFLAGS-$($(1)_arch))
CFLAGS_$($(1)_arch) := $$(COMMON_CFLAGS) $$(COMMON_CFLAGS-$($(1)_arch))

AFLAGS_$(1) := $$(AFLAGS_$($(1)_arch)) $$(COMMON_AFLAGS-$(1)) -DCONFIG_ENV_$(1) -include arch/config.h
CFLAGS_$(1) := $$(CFLAGS_$($(1)_arch)) $$(COMMON_CFLAGS-$(1)) -DCONFIG_ENV_$(1) -include arch/config.h

link-$(1) := $(ARCH_PATH)/link-$(1).lds

LDFLAGS_$(1) := -T $$(link-$(1)) -nostdlib $(LDFLAGS-y)

# Needs to pick up test-provided obj-perenv and obj-perbits
DEPS-$(1) = \
	$$(obj-perbits:%.o=%-$($(1)_arch).o) \
	$$(obj-$(1):%.o=%-$(1).o) $$(obj-perenv:%.o=%-$(1).o)

# Generate .lds with appropriate flags
%/link-$(1).lds: $(ROOT)/common/link.lds.S
	$$(CPP) $$(AFLAGS_$(1)) -P $$< -o $$@

# Generate a per-arch .o from .S
%-$($(1)_arch).o: %.S
	$$(CC) $$(AFLAGS_$($(1)_arch)) -c $$< -o $$@

# Generate a per-arch .o from .c
%-$($(1)_arch).o: %.c
	$$(CC) $$(CFLAGS_$($(1)_arch)) -c $$< -o $$@

# Generate a per-env .o from .S
%-$(1).o: %.S
	$$(CC) $$(AFLAGS_$(1)) -c $$< -o $$@

# Generate a per-env .o from .c
%-$(1).o: %.c
	$$(CC) $$(CFLAGS_$(1)) -c $$< -o $$@

endef

$(foreach env,$(ARCH_ENVS),$(eval $(call PERENV_setup,$(env))))

define move-if-changed
	if ! cmp -s $(1) $(2); then mv -f $(1) $(2); else rm -f $(1); fi
endef
