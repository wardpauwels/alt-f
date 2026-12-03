# Buildroot notes

To build and use the buildroot stuff, do the following:

1. Run `make menuconfig`.
2. Select the packages you wish to compile.
3. Run `make`.
4. Wait while it compiles.
5. Use your shiny new root filesystem. Depending on which sort of root
   filesystem you selected, you may want to loop mount it, chroot into it,
   NFS mount it on your target device, burn it to flash, or whatever is
   appropriate for your target system.

You do not need to be root to build or run buildroot. Have fun!

 -Erik

## Offline build

To do an offline build (not connected to the net), fetch all selected source
by running:

```sh
make source
```

before you disconnect. If your build host is never connected, copy buildroot
and your top-level `.config` to a machine with an internet connection, run
`make source` there, then copy the content of your `dl/` directory to the
build host.

## Building out of tree

Buildroot supports building out of tree, like the Linux kernel. To use it, add
`O=<directory>` to the make command line, for example:

```sh
make O=/tmp/build
```

All the output files are then placed under `/tmp/build`.

## More fine-grained configuration

You can specify a config file for uClibc:

```sh
make UCLIBC_CONFIG_FILE=/my/uClibc.config
```

and a config file for busybox:

```sh
make BUSYBOX_CONFIG_FILE=/my/busybox.config
```

To use a non-standard host compiler (if you do not have `gcc`), make sure the
compiler is in your `PATH` and that the library paths are set up properly, if
your compiler is built dynamically:

```sh
make HOSTCC=gcc-4.3.orig HOSTCXX=gcc-4.3-mine
```

Depending on your configuration, you can use menuconfig for some packages:

```sh
make HOSTCC=gcc-4.3 linux26-menuconfig
make HOSTCC=gcc-4.3 uclibc-menuconfig
make HOSTCC=gcc-4.3 busybox-menuconfig
```

Please feed suggestions, bug reports, insults, and bribes back to the
buildroot mailing list: buildroot@uclibc.org
