#############################################################
#
# wsdd2
#
#############################################################

# github.com/Netgear/wsdd2 is gone; this is the last upstream commit
# (b676d8ac, 2023-12-21) as mirrored by OpenWrt, identical to the forks.
WSDD2_VERSION = 2023-12-21-b676d8ac
WSDD2_SOURCE = wsdd2-$(WSDD2_VERSION).tar.xz
WSDD2_SITE = https://sources.openwrt.org
WSDD2_SHA256 = ac817f63605508779ebebf612fcb7d594ff87d3050b788f240d1fea9fdbaa3a0

WSDD2_DEPENDENCIES = uclibc

WSDD2_MAKE_ENV := CC="$(TARGET_CC) $(TARGET_CFLAGS)" STRIP="$(TARGET_STRIP)"
#WSDD2_INSTALL_TARGET_OPT := DESTDIR=$(TARGET_DIR) install

$(eval $(call AUTOTARGETS,package,wsdd2))

$(WSDD2_TARGET_SOURCE):
	$(call DOWNLOAD,$(WSDD2_SITE),$(WSDD2_SOURCE))
	echo "$(WSDD2_SHA256)  $(DL_DIR)/$(WSDD2_SOURCE)" | sha256sum -c -
	mkdir -p $(@D)
	touch $@

$(WSDD2_TARGET_CONFIGURE):
	touch $@

$(WSDD2_HOOK_POST_CONFIGURE):
	if ! test -f $(STAGING_DIR)/usr/include/err.h; then \
	(echo '#include <errno.h>'; \
	echo '#define err(exitcode, format, args...) \
		errx(exitcode, format ": %s", ## args, strerror(errno))'; \
	echo '#define errx(exitcode, format, args...) \
		{ warnx(format, ## args); exit(exitcode); }'; \
	echo '#define warn(format, args...) \
		warnx(format ": %s", ## args, strerror(errno))'; \
	echo '#define warnx(format, args...) \
		fprintf(stderr, format "\n", ## args)'; \
	) > $(WSDD2_DIR)/err.h; \
	$(SED) 's/<err.h>/"err.h"/' $(WSDD2_DIR)/wsdd.h; \
	fi
	touch $@

$(WSDD2_TARGET_INSTALL_TARGET):
	(cd $(WSDD2_DIR); $(INSTALL) wsdd2 $(TARGET_DIR)/usr/sbin)
	touch $@
