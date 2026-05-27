# PetaLinux 2025.2 Docker

用于构建和运行 AMD/Xilinx PetaLinux 2025.2 开发环境的 Docker 工程，集成了 TFTP、NFS，并支持通过 VS Code Dev Containers 进入容器开发。

## 当前工程特性

- 基于 Ubuntu 22.04 构建 PetaLinux 2025.2 开发环境
- 容器默认用户为 `petalinux`，可通过 `sudo` 执行高权限操作
- 集成 TFTP 与 NFS 服务，适合开发板联调
- 默认使用 Docker bridge 网络，便于复用宿主机代理与日常开发网络环境
- `downloads` 与 `sstate-cache` 使用 Docker Volume 持久化，提高 Linux 文件系统下的缓存性能
- `share` 使用宿主机 Bind Mount，便于 Windows / Linux 宿主机与容器交换文件
- 支持通过环境变量向容器透传 `HTTP_PROXY` / `HTTPS_PROXY` / `ALL_PROXY` / `NO_PROXY`
- 支持 VS Code Dev Containers 直接进入容器开发
- 工程支持无缓存裸启动，缓存作为可选加速项单独导入导出

## 工程结构

```text
.
├─ .devcontainer/
├─ .trae/
├─ config/
│  ├─ exports
│  ├─ nfs-common
│  ├─ nfs-kernel-server
│  └─ tftpd-hpa
├─ scripts/
│  ├─ docker-entrypoint.sh
│  ├─ export-cache-volumes.sh
│  ├─ import-cache-archives.sh
│  ├─ init-cache-volumes.sh
│  └─ start-container.sh
├─ Dockerfile
├─ README.md
└─ docker-compose.yml
```

说明：

- `config/`：容器内 TFTP / NFS 相关配置文件
- `scripts/`：启动、缓存导入导出、容器入口脚本
- `docker-compose.yml`：容器与 volume 定义
- `.devcontainer/`：VS Code Dev Container 配置
- `.trae/`：本地 IDE / Agent 辅助配置

## 忽略规则约定

当前工程已将 [.gitignore](file:///C:/Users/xuhah/Documents/MyDocker/Petalinux_2025.2/.gitignore) 与 [.dockerignore](file:///C:/Users/xuhah/Documents/MyDocker/Petalinux_2025.2/.dockerignore) 按以下维度分组维护：

- 缓存
- 导出产物
- 本地环境
- IDE / 编辑器
- 临时文件与操作系统文件

这样做的目的：

- 避免大体积缓存和导出包进入 Git
- 避免它们进入 Docker build context，拖慢构建甚至导致构建失败
- 让忽略规则更容易审查与长期维护

## 快速开始

### 1. 准备安装包

将 PetaLinux 安装包放到工程根目录：

- `petalinux-v2025.2-11160223-installer.run`

该安装包会被 Dockerfile 中的 `COPY ${PETALINUX_INSTALLER} /opt/pkg/` 使用，因此：

- 文件必须位于工程根目录
- 文件名需要与 `docker-compose.yml` 中 `PETALINUX_INSTALLER` 的默认值或你自定义的构建参数一致

### 2. 可选：配置代理环境变量

如果宿主机已经配置了代理，希望容器直接复用，可在启动前设置以下环境变量：

```bash
export HTTP_PROXY=http://host.docker.internal:7890
export HTTPS_PROXY=http://host.docker.internal:7890
export ALL_PROXY=socks5://host.docker.internal:7890
export NO_PROXY=localhost,127.0.0.1
```

说明：

- `docker-compose.yml` 会将这些变量透传到容器内
- 如果不需要代理，可不设置，默认留空
- `host.docker.internal` 在 Docker Desktop 下通常可用；原生 Linux 如不可用，可改为宿主机实际地址

### 3. 构建镜像

```bash
docker compose build
```

### 4. 启动容器

推荐方式：

```bash
chmod +x scripts/start-container.sh
./scripts/start-container.sh
```

该脚本会：

- 自动确保工程根目录存在 `share/`
- 使用当前 `docker-compose.yml` 以 bridge 网络方式启动容器

也可以直接使用 Compose：

```bash
docker compose up -d
```

### 5. 进入容器

```bash
docker exec -it petalinux-2025.2 bash
```

容器默认以 `petalinux` 用户启动，主机名为 `ubuntu22`。

## 网络说明

当前工程采用 Docker 默认 bridge 网络。

## 开发板访问 NFS 与 TFTP

为了让局域网中的开发板通过宿主机访问容器内的 NFS 与 TFTP，当前 `docker-compose.yml` 已显式发布以下端口：

- `69/udp`：TFTP
- `1111/tcp`、`1111/udp`（容器内 `111`）：rpcbind
- `2049/tcp`、`2049/udp`：nfsd
- `4000/tcp`、`4000/udp`：rpc.mountd

对应配置见 [docker-compose.yml](file:///C:/Users/xuhah/Documents/MyDocker/Petalinux_2025.2/docker-compose.yml)。

当前容器内导出的 NFS 共享目录为：

- `/home/petalinux/projects`
- `/tftpboot`

对应导出规则见 [exports](file:///C:/Users/xuhah/Documents/MyDocker/Petalinux_2025.2/config/exports)。

TFTP 服务目录为：

- `/tftpboot`

对应配置见 [tftpd-hpa](file:///C:/Users/xuhah/Documents/MyDocker/Petalinux_2025.2/config/tftpd-hpa)。

开发板访问时应使用：

- **宿主机 IP** 作为 TFTP / NFS 服务器地址
- 而不是容器名，也不是 bridge 网络内的容器地址

示例：

```bash
# TFTP
serverip=<宿主机IP>

# NFS root 或手动挂载
<宿主机IP>:/home/petalinux/projects
<宿主机IP>:/tftpboot
```

说明：

- bridge 网络下，开发板看到的是宿主机发布出来的端口，而不是容器独立 IP
- 宿主机防火墙需要放行上述端口，否则局域网内可能仍无法访问
- 某些开发板或 NFS 客户端若依赖更多固定 RPC 端口，后续可能还需要进一步固定 `statd` / `lockd` 相关端口

## 裸启动与可选缓存

### 裸启动说明

当前工程支持直接启动，即使 `downloads` 与 `sstate-cache` 为空也不会影响容器启动。

也就是说，以下两种模式都成立：

- **裸启动模式**：没有预装缓存，首次构建较慢，但流程完整可用
- **带缓存模式**：提前导入 `downloads` / `sstate-cache` volume，构建更快

因此：

- 缓存是 **可选加速项**
- 不是工程运行的硬依赖
- 非首次开发者可以按需导入，不需要每次都强制携带缓存资产

## 缓存说明

### 当前缓存设计

当前工程中：

- `/home/petalinux/downloads` 使用 Docker Volume：`petalinux-downloads`
- `/home/petalinux/sstate-cache` 使用 Docker Volume：`petalinux-sstate`

对应配置见 [docker-compose.yml](file:///C:/Users/xuhah/Documents/MyDocker/Petalinux_2025.2/docker-compose.yml)。

这意味着：

- `downloads` 与 `sstate-cache` 不再直接依赖宿主机目录绑定挂载
- 它们会在后续构建中持续累积并持久化
- 重建容器不会清空这两个 volume
- 删除容器也不会删除这两个 volume，除非显式执行 `docker compose down -v` 或手动删除 volume

### Volume 持久化行为

只要构建过程中新增文件落在以下路径中，就会被写入对应 Docker Volume 并持久化：

- `/home/petalinux/downloads`
- `/home/petalinux/sstate-cache`

这意味着：

- 后续 Yocto / PetaLinux 新下载的源码包会继续累积在 `downloads` volume 中
- 后续新生成的 sstate 缓存会继续累积在 `sstate-cache` volume 中

## 缓存导入

### 方式一：从宿主机已有目录初始化

适用于你已经在宿主机上有完整目录时，例如：

- `./downloads`
- `./sstate-cache`

脚本位置：

- [init-cache-volumes.sh](file:///C:/Users/xuhah/Documents/MyDocker/Petalinux_2025.2/scripts/init-cache-volumes.sh)

默认行为：

- 从工程根目录下的 `downloads/` 初始化 `petalinux-downloads` volume
- 从工程根目录下的 `sstate-cache/` 初始化 `petalinux-sstate` volume

使用方式：

```bash
chmod +x scripts/init-cache-volumes.sh
./scripts/init-cache-volumes.sh
```

也可以手动指定源目录：

```bash
./scripts/init-cache-volumes.sh /path/to/downloads /path/to/sstate-cache
```

说明：

- 如果 volume 不存在，脚本会自动创建
- 如果源目录不存在，对应项会跳过
- 该脚本适用于 Linux / WSL shell

### 方式二：从导出的 tar.gz 归档恢复

适用于你从同事处拿到了已经导出的缓存归档，例如：

- `downloads-volume-YYYYMMDD_HHMMSS.tar.gz`
- `sstate-cache-volume-YYYYMMDD_HHMMSS.tar.gz`

脚本位置：

- [import-cache-archives.sh](file:///C:/Users/xuhah/Documents/MyDocker/Petalinux_2025.2/scripts/import-cache-archives.sh)

默认行为：

- 从工程根目录下的 `cache-exports/` 中自动寻找最新的 `downloads-volume-*.tar.gz`
- 从工程根目录下的 `cache-exports/` 中自动寻找最新的 `sstate-cache-volume-*.tar.gz`
- 恢复到对应 Docker Volume 中

使用方式：

```bash
chmod +x scripts/import-cache-archives.sh
./scripts/import-cache-archives.sh
```

也可以指定归档目录：

```bash
./scripts/import-cache-archives.sh /path/to/cache-exports
```

还可以通过环境变量手动指定归档文件：

```bash
DOWNLOADS_ARCHIVE=/path/to/downloads-volume.tar.gz \
SSTATE_ARCHIVE=/path/to/sstate-cache-volume.tar.gz \
./scripts/import-cache-archives.sh /path/to/cache-exports
```

说明：

- 如果 volume 不存在，脚本会自动创建
- 如果未找到某个归档，对应项会跳过
- 该脚本适用于 Linux / WSL shell

## 缓存导出

### 适用场景

当你希望将当前已经积累好的缓存导出并分享给同事时，可将 volume 导出为标准 tar.gz 包。

### 导出脚本

脚本位置：

- [export-cache-volumes.sh](file:///C:/Users/xuhah/Documents/MyDocker/Petalinux_2025.2/scripts/export-cache-volumes.sh)

使用方式：

```bash
chmod +x scripts/export-cache-volumes.sh
./scripts/export-cache-volumes.sh
```

默认输出目录：

- 工程根目录下的 `cache-exports/`

导出后会生成类似文件：

- `downloads-volume-YYYYMMDD_HHMMSS.tar.gz`
- `sstate-cache-volume-YYYYMMDD_HHMMSS.tar.gz`

也可以指定输出目录：

```bash
./scripts/export-cache-volumes.sh /path/to/output
```

说明：

- 导出的是 volume 中当前实际内容
- 适合作为团队内部可选缓存资产共享
- 不建议直接复制 Docker 底层 volume 数据目录给同事

## 工程审查结论

当前工程的静态审查结论如下：

- `docker-compose.yml` 已移除 Macvlan 配置，统一使用 bridge 网络
- TFTP 与 NFS 已补充固定端口发布，便于开发板通过宿主机 IP 访问容器服务
- Dockerfile 已调整为先创建用户、再初始化目录，避免 `useradd` 因主目录已存在产生告警
- `.dockerignore` 已排除大体积缓存目录和归档，有助于避免构建上下文过大

当前仍需注意：

- 宿主机防火墙必须放行 TFTP / NFS 相关端口
- 如果开发板 NFS 客户端依赖额外 RPC 锁管理端口，后续可能仍需补充固定端口配置
- `host.docker.internal` 在原生 Linux 中未必可用，代理场景下可能要替换为宿主机实际地址
- 安装包文件名仍必须与 `PETALINUX_INSTALLER` 一致，否则构建会失败

## VS Code Dev Containers

### 前置条件

宿主机建议安装以下 VS Code 扩展：

- Dev Containers
- Docker
- Remote Development
- C/C++
- clangd
- Python
- YAML
- GitLens

当前 Dev Container 配置见 [devcontainer.json](file:///C:/Users/xuhah/Documents/MyDocker/Petalinux_2025.2/.devcontainer/devcontainer.json)。
