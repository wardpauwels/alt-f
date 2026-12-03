ifeq ($(BR2_PACKAGE_XORG7),y)
include $(sort $(wildcard package/x11r7/*/*.mk))
endif
