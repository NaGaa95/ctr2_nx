# Cut the Rope 2 Nintendo Switch wrapper.
.SUFFIXES:
ifeq ($(strip $(DEVKITPRO)),)
$(error "Set DEVKITPRO in your environment. (export DEVKITPRO=/opt/devkitpro)")
endif
TOPDIR ?= $(CURDIR)
# make SWITCH2=1 builds for the Switch 2 (kaiHEN homebrew) with the ounce-devkit's libounce
ifeq ($(SWITCH2),1)
include $(DEVKITPRO)/libounce/switch2_rules
else
include $(DEVKITPRO)/libnx/switch_rules
endif
TARGET      := ctr2_nx
APP_TITLE   := Cut the Rope 2
APP_AUTHOR  := naga
APP_VERSION := 1.0.3
APP_ICON    := $(TOPDIR)/icon.jpg
export APP_TITLE APP_AUTHOR APP_VERSION APP_ICON
BUILD     := build
SOURCES   := source
INCLUDES  := source
ARCH      := -march=armv8-a+crc+crypto -mtune=cortex-a57 -mtp=soft -fPIE
ifeq ($(SWITCH2),1)
TARGET    := $(TARGET)2
BUILD     := build_switch2
ARCH      := $(SWITCH2_CPU) -mtp=soft -fPIE
endif
CFLAGS    := -Wall -Wextra -O2 -DNDEBUG -ffunction-sections $(ARCH) $(DEFINES) $(INCLUDE) -D__SWITCH__
CFLAGS    += -DLOAD_ADDRESS=0xC0000000
CXXFLAGS  := $(CFLAGS) -fno-rtti -fno-exceptions -std=gnu++17
ASFLAGS   := $(ARCH)
LDFLAGS   := -specs=$(LIBNX)/switch.specs $(ARCH) -Wl,--gc-sections
# Publish all EGL presentation paths, including guest import tables.
LDFLAGS += -Wl,--wrap=eglSwapBuffers,--wrap=eglGetProcAddress,--wrap=__libnx_exit

LIBS      := -lSDL2 -lvorbisidec -logg \
	-Wl,--start-group -lavformat -lavcodec -lswscale -lswresample -lavutil -ldav1d -lbz2 -Wl,--end-group \
	-lGLESv2 -lEGL -lglapi -ldrm_nouveau -lz -lnx -lm
LIBDIRS   := $(PORTLIBS) $(LIBNX)
ifeq ($(SWITCH2),1)
# Switch 2: Mesa's Switch 2 SDK (mesa-26.3.1-switch2-horizon-sdk, installed in
# portlibs/switch2 or given as SWITCH2_MESA) and kaiHEN's code mapping (libkaihen).
# The portrait game draws into a framebuffer that is rotated onto the window.
SWITCH2_MESA ?= $(PORTLIBS_SWITCH2)
ifneq ($(MAKECMDGOALS),clean)
ifeq ($(wildcard $(SWITCH2_MESA)/lib/libmesa_egl.a),)
$(error "No Switch 2 Mesa SDK in $(SWITCH2_MESA): install mesa-26.3.1-switch2-horizon-sdk there or set SWITCH2_MESA")
endif
endif
CPPFLAGS  := -I$(SWITCH2_MESA)/include $(CPPFLAGS)
OVERLAY_LIBPATHS := -L$(SWITCH2_MESA)/lib $(OVERLAY_LIBPATHS)
LIBS      := -lkaihen $(LIBS)
LDFLAGS += -Wl,--wrap=hidInitializeKeyboard,--wrap=hidInitializeMouse,--wrap=hidInitializeTouchScreen \
	-Wl,--wrap=__nx_exit,--wrap=glBindFramebuffer
endif
ifneq ($(BUILD),$(notdir $(CURDIR)))
export OUTPUT  := $(CURDIR)/$(TARGET)
export TOPDIR  := $(CURDIR)
export VPATH   := $(foreach dir,$(SOURCES),$(CURDIR)/$(dir))
export DEPSDIR := $(CURDIR)/$(BUILD)
CFILES   := $(foreach dir,$(SOURCES),$(notdir $(wildcard $(dir)/*.c)))
CPPFILES := $(foreach dir,$(SOURCES),$(notdir $(wildcard $(dir)/*.cpp)))
SFILES   := $(foreach dir,$(SOURCES),$(notdir $(wildcard $(dir)/*.s)))
export LD := $(CXX)
export OFILES := $(addsuffix .o,$(SFILES)) $(CPPFILES:.cpp=.o) $(CFILES:.c=.o)
export INCLUDE := $(foreach dir,$(INCLUDES),-I$(CURDIR)/$(dir)) $(foreach dir,$(LIBDIRS),-I$(dir)/include) -I$(PORTLIBS)/include/SDL2 -I$(CURDIR)/$(BUILD)
export LIBPATHS := $(foreach dir,$(LIBDIRS),-L$(dir)/lib)
.PHONY: all clean
all: $(BUILD)
	@$(MAKE) --no-print-directory -C $(BUILD) -f $(CURDIR)/Makefile
$(BUILD):
	@mkdir -p $@
clean:
	@rm -fr $(BUILD) $(TARGET).nro $(TARGET).nacp $(TARGET).elf
else
DEPENDS := $(OFILES:.o=.d)
NROFLAGS := --icon=$(APP_ICON) --nacp=$(OUTPUT).nacp
all: $(OUTPUT).nro
$(OUTPUT).nro: $(OUTPUT).elf $(OUTPUT).nacp
$(OUTPUT).elf: $(OFILES)
-include $(DEPENDS)
endif
