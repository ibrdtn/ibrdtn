FROM mcr.microsoft.com/devcontainers/cpp:3-debian13

ARG REINSTALL_CMAKE_VERSION_FROM_SOURCE="none"

# Optionally install the cmake for vcpkg
COPY ./reinstall-cmake.sh /tmp/

RUN if [ "${REINSTALL_CMAKE_VERSION_FROM_SOURCE}" != "none" ]; then \
        chmod +x /tmp/reinstall-cmake.sh && /tmp/reinstall-cmake.sh ${REINSTALL_CMAKE_VERSION_FROM_SOURCE}; \
    fi \
    && rm -f /tmp/reinstall-cmake.sh

# [Optional] Uncomment this section to install additional vcpkg ports.
# RUN su vscode -c "${VCPKG_ROOT}/vcpkg install <your-port-name-here>"

# Linux build, test, and Debian packaging dependencies.
RUN apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        build-essential clang autoconf automake libtool libtool-bin pkg-config \
        debhelper autotools-dev cdbs bash-completion \
        libcppunit-dev libssl-dev zlib1g-dev libsqlite3-dev libcurl4-openssl-dev \
        libdaemon-dev libnl-3-dev libnl-cli-3-dev libnl-genl-3-dev \
        libnl-nf-3-dev libnl-route-3-dev libarchive-dev libxml2-dev \
    && rm -rf /var/lib/apt/lists
