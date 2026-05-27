#!/bin/bash
set -e

mkdir -p /home/petalinux/projects /home/petalinux/downloads /home/petalinux/sstate-cache /tftpboot

sudo chown -R petalinux:petalinux /home/petalinux /tftpboot

sudo cp /opt/config/tftpd-hpa /etc/default/tftpd-hpa
sudo cp /opt/config/exports /etc/exports
sudo cp /opt/config/nfs-common /etc/default/nfs-common
sudo cp /opt/config/nfs-kernel-server /etc/default/nfs-kernel-server

sudo rpcbind
sudo exportfs -r
sudo service nfs-kernel-server start
sudo service tftpd-hpa start

echo "[petalinux] 项目目录: /home/petalinux/projects"
echo "[petalinux] 下载缓存: ${DL_DIR:-/home/petalinux/downloads}"
echo "[petalinux] SSTATE 缓存: ${SSTATE_DIR:-/home/petalinux/sstate-cache}"

if [ -z "$(ls -A /home/petalinux/downloads 2>/dev/null)" ]; then
    echo "[petalinux] 提示: downloads volume 当前为空，这不会影响容器启动。后续构建会自动向该 volume 累积下载缓存。"
fi

if [ -z "$(ls -A /home/petalinux/sstate-cache 2>/dev/null)" ]; then
    echo "[petalinux] 提示: sstate-cache volume 当前为空，这不会影响容器启动。后续构建会自动向该 volume 累积 sstate 缓存。"
fi

echo "[petalinux] 如需预装缓存，可使用 scripts/init-cache-volumes.sh 从宿主机目录初始化 volume。"
echo "[petalinux] TFTP 服务地址: 宿主机IP:69/udp -> /tftpboot"
echo "[petalinux] NFS 共享地址: 宿主机IP:/home/petalinux/projects, 宿主机IP:/tftpboot"
echo "[petalinux] NFS 固定端口: rpcbind 宿主机1111->容器111, nfsd 2049, mountd 4000"

if [ "$#" -eq 0 ]; then
    set -- /bin/bash
fi

if [ "$1" = "/bin/bash" ] || [ "$1" = "bash" ]; then
    exec bash -lc "source /opt/pkg/petalinux/settings.sh && cd /home/petalinux/projects && exec ${*}"
fi

exec "$@"
