IBR-DTN - A modular and lightweight implementation of the bundle protocol.
==========================================================================

[![Build and test](https://github.com/ibrdtn/ibrdtn/actions/workflows/ci.yml/badge.svg)](https://github.com/ibrdtn/ibrdtn/actions/workflows/ci.yml)

This implementation of the bundle protocol RFC5050 is designed for embedded
systems like the RouterBoard 532A or Ubiquiti RouterStation Pro and can be
used as framework for DTN applications.

The module-based architecture with miscellaneous interfaces, makes it possible
to change functionalities like routing or storage of bundle just by inheriting
a specific class.

## Links ##

 * [Installation Instructions and Documentation](https://github.com/ibrdtn/ibrdtn/wiki)

## Development container ##

The development container includes the Linux build, test, and Debian packaging
dependencies available from Debian. To build and test the suite as in CI:

```sh
cd ibrdtn
./autogen.sh
./configure --without-vmime --disable-dtndht --with-openssl --with-curl \
  --with-sqlite --with-compression --with-xml --with-tls
make -j2
make -j2 check
```

The repository's `ibrcommon` and `ibrdtn` libraries are built from source.
The daemon's Debian package also declares `dtndht-dev`, which is not included
in the container; DTNDHT support is optional for source builds and requires a
separately supplied library. Other optional libraries are listed in
[ibrdtn/README](ibrdtn/README).

Alternatively, run `scripts/linux-compile.sh` from the repository root to
build and install the libraries and daemon into `linux-inst`. The script
removes that directory before each build. It uses two parallel jobs by
default; set `JOBS` to change this.

## Preparing a release ##

See the [release guide](docs/release-guide.txt).

## Features ##

 * Bundle Protocol (RFC 5050)
 * Bundle Security Protocol (RFC 6257)
 * Socket based API
 * AgeBlock support and bundle age tracking (draft-irtf-dtnrg-bundle-age-block-01)
 * Scope Control Hop Limit Block support
 * Experimental support for compressed bundle payload
 * Bundle-in-Bundle support
 * IPv6 support
 * Applications: dtnsend, dtnrecv, dtntrigger, dtnping, dtntracepath, dtninbox, dtnoutbox, dtnstream

 Convergence Layer
  * TCP/IP convergence layer (RFC 7242)
  * TLS extension for TCP convergence layer by Stephen Röttger
  * UDP/IP convergence layer - draft-irtf-dtnrg-udp-clayer-00
  * IP neighbor discovery based on draft-irtf-dtnrg-ipnd-01
  * HTTP convergence layer by Robert Heitz (Java Servlet)
  * IEEE 802.15.4 LoWPAN convergence layer by Stefan Schmidt

 Routing Modules
  * Routing with static connections
  * Forward bundles on discovery
  * Epidemic routing with bloomfilter
  * Flooding routing scheme
  * PRoPHET Routing

 Storage Modules
  * Memory-based storage
  * Persistent storage in file-system
  * SQLite Storage
