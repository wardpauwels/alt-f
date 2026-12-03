# Build host of the Alt-F firmware: Debian 10 "buster", because the host tools
# of buildroot 2019.02.8 don't compile with current compilers (README.BUILD.md).
FROM debian:buster-slim

# buster is no longer on the regular mirrors, and its Release files have expired
RUN printf '%s\n' \
	'deb http://archive.debian.org/debian buster main' \
	'deb http://archive.debian.org/debian-security buster/updates main' \
	> /etc/apt/sources.list && \
	apt-get -o Acquire::Check-Valid-Until=false update && \
	DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
	autoconf automake bc bison build-essential bzip2 ca-certificates cpio curl \
	file flex gawk gettext git intltool kmod libacl1-dev libelf-dev \
	libgmp-dev libmpc-dev libncurses5-dev libssl-dev libtool lzop mtd-utils \
	patch perl pkg-config python python3 python3-dev python3-distutils rsync \
	squashfs-tools sudo texinfo u-boot-tools unzip wget xz-utils zlib1g-dev

# build as a normal user (the caller's uid, so it owns the mounted tree)
ARG UID=1000
RUN useradd -m -o -u ${UID} builder && \
	echo 'builder ALL=(ALL) NOPASSWD: ALL' > /etc/sudoers.d/builder

ENV LANG=C LC_ALL=C
USER builder
WORKDIR /work
