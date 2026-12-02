#############################################################
#
# libevent2
#
#############################################################

LIBEVENT2_MAJOR:=2.1
LIBEVENT2_VERSION:=2.1.13
LIBEVENT2_SOURCE:=libevent-$(LIBEVENT2_VERSION)-stable.tar.gz
LIBEVENT2_SITE:=https://github.com/libevent/libevent/releases/download/release-$(LIBEVENT2_VERSION)-stable

LIBEVENT2_LIBTOOL_PATCH = NO
LIBEVENT2_INSTALL_STAGING = YES

LIBEVENT2_CONF_OPT = --disable-static --disable-openssl --disable-thread-support

$(eval $(call AUTOTARGETS,package,libevent2))
