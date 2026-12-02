#############################################################
#
# cifs-utils
# 
############################################################

CIFS_UTILS_VERSION:=6.15
CIFS_UTILS_SOURCE:=cifs-utils-$(CIFS_UTILS_VERSION).tar.bz2
CIFS_UTILS_SITE:=https://download.samba.org/pub/linux-cifs/cifs-utils

# only mount.cifs is shipped. 7.x needs talloc unconditionally; 6.15 has the
# mount.cifs fixes (CVE-2022-27239, CVE-2022-29869)
CIFS_UTILS_CONF_OPT = --disable-cifsupcall --disable-cifscreds --disable-cifsidmap \
	--disable-cifsacl --disable-smbinfo --disable-pythontools --disable-pam \
	--disable-systemd --disable-man --disable-pie
CIFS_UTILS_CONF_ENV = CFLAGS="$(TARGET_CFLAGS) -std=gnu11"

$(eval $(call AUTOTARGETS,package,cifs-utils))

$(CIFS_UTILS_HOOK_POST_INSTALL):
	mv $(TARGET_DIR)/sbin/mount.cifs $(TARGET_DIR)/usr/sbin/mount.cifs
	touch $@
