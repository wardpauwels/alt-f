#############################################################
#
# expat
#
############################################################

EXPAT_VERSION = 2.11.0
EXPAT_SOURCE = expat-$(EXPAT_VERSION).tar.xz
EXPAT_SITE = https://github.com/libexpat/libexpat/releases/download/R_$(subst .,_,$(EXPAT_VERSION))

EXPAT_LIBTOOL_PATCH = NO
EXPAT_INSTALL_STAGING = YES
EXPAT_INSTALL_TARGET = YES

EXPAT_CONF_OPT = --enable-shared --without-xmlwf --without-examples --without-tests --without-docbook
EXPAT_HOST_CONF_OPT = --without-xmlwf --without-examples --without-tests --without-docbook
EXPAT_DEPENDENCIES = uclibc host-pkgconfig

$(eval $(call AUTOTARGETS,package,expat))

$(eval $(call AUTOTARGETS_HOST,package,expat))
