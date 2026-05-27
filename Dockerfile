FROM ubuntu:22.04

LABEL maintainer="Petalinux 2025.2 Docker"
LABEL description="Docker image for Xilinx PetaLinux 2025.2"

ARG PETALINUX_INSTALLER=petalinux-v2025.2-11160223-installer.run

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        build-essential \
        autoconf \
        automake \
        bison \
        bzip2 \
        chrpath \
        cpio \
        diffstat \
        flex \
        g++ \
        gcc \
        gdb \
        git \
        gzip \
        iputils-ping \
        libncurses5-dev \
        libtool \
        libssl-dev \
        make \
        patch \
        python3 \
        python3-pip \
        python3-pexpect \
        rsync \
        screen \
        sed \
        tar \
        texinfo \
        tftp-hpa \
        unzip \
        wget \
        xz-utils \
        zlib1g-dev \
        locales \
        libglib2.0-dev \
        libfdt-dev \
        libpixman-1-dev \
        kmod \
        u-boot-tools \
        device-tree-compiler \
        libyaml-dev \
        libelf-dev \
        libboost-all-dev \
        uuid-dev \
        liblz4-tool \
        lzop \
        libsdl1.2-dev \
        net-tools \
        openssh-client \
        pkg-config \
        bc \
        ca-certificates \
        xterm \
        less \
        gcc-multilib \
        lsb-release \
        tree \
        libtinfo5 \
        dnsutils \
        vim \
        axel \
        sudo \
        tftpd-hpa \
        nfs-kernel-server \
        bear \
        && rm -rf /var/lib/apt/lists/*

RUN locale-gen en_US.UTF-8
ENV LANG=en_US.UTF-8
ENV LC_ALL=en_US.UTF-8

RUN mkdir -p /opt/pkg
WORKDIR /opt/pkg

COPY ${PETALINUX_INSTALLER} /opt/pkg/

RUN chmod +x "/opt/pkg/${PETALINUX_INSTALLER}" && \
    "/opt/pkg/${PETALINUX_INSTALLER}" -d /opt/pkg/petalinux -y && \
    rm -f "/opt/pkg/${PETALINUX_INSTALLER}"

ENV PETALINUX=/opt/pkg/petalinux
ENV PATH=$PETALINUX/tools/bin:$PATH

RUN useradd -m -s /bin/bash petalinux && \
    echo "petalinux:petalinux" | chpasswd && \
    usermod -aG sudo petalinux && \
    echo "petalinux ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/petalinux

RUN mkdir -p /home/petalinux/projects \
    /home/petalinux/downloads \
    /home/petalinux/sstate-cache \
    /tftpboot && \
    chown -R petalinux:petalinux /home/petalinux && \
    chmod 777 /tftpboot

RUN echo "root:petalinux" | chpasswd

RUN mkdir -p /opt/config

COPY config/tftpd-hpa /opt/config/tftpd-hpa
COPY config/exports /opt/config/exports
COPY config/nfs-common /opt/config/nfs-common
COPY config/nfs-kernel-server /opt/config/nfs-kernel-server

COPY scripts/docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
RUN chmod +x /usr/local/bin/docker-entrypoint.sh

USER petalinux
WORKDIR /home/petalinux

RUN echo "source /opt/pkg/petalinux/settings.sh" >> /home/petalinux/.bashrc

ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]
CMD ["/bin/bash"]
