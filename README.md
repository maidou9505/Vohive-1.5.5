# VoHive Release

[![Docker Image Version](https://img.shields.io/docker/v/orsoman/vohive?sort=semver&logo=docker)](https://hub.docker.com/r/orsoman/vohive)
[![Docker Pulls](https://img.shields.io/docker/pulls/orsoman/vohive?logo=docker)](https://hub.docker.com/r/orsoman/vohive)
[![Docker Image Size](https://img.shields.io/docker/image-size/orsoman/vohive/latest?logo=docker)](https://hub.docker.com/r/orsoman/vohive)

本地分发仓库：二进制发布资产（见 `release/`）、安装脚本和运维文档。安装脚本直接使用仓库内二进制，无需联网下载。

# 项目源码
https://github.com/iniwex5/vohive

## 免责声明

> [!WARNING]
> **重要提示：本软件（VoHive）仅供个人内部测试使用，严禁商业使用，以及严禁将本软件用于任何非法或违规场景。**
> 
> 使用者因违反当地法律法规、非法使用本软件造成的一切法律责任及后果，由使用者自行承担，软件原作者不承担任何责任。使用本软件即表示您同意本免责声明。

## 功能介绍

VoHive 是面向高通 4G/5G 模组场景的一体化测试平台，核心能力包括：

- 网页/Bot收发短信
- 多卡统一管理
- 实体 ESIM/eUICC 管理（加卡，切卡，删卡）
- TelegramBot / 飞书Bot / QQBot
- 在条件满足时启用 VoWiFi测试
- 通过 `/vocall` 发起 VoWiFi 模拟外呼测试

## 一、适用环境

### 硬件

推荐：

- 移远 EC20CE 系4G模块
- 移远 EM500Q 5G模块
- 高通 410 WIFI板子(得debian/openwrt,需要有折腾能力)
- 以及各类高通4G USB模组
- 可以小黄鱼几十块买到

要求：

- 设备具备 SIM 卡槽
- 或搭配带SIM卡槽的USB底板

### 系统

建议使用 Linux：

- Debian / Ubuntu
- 树莓派
- NAS

## 二、ModemManager 共存说明

VoHive 在 QMI 模式下会优先通过 `qmi-proxy` 打开控制口，可与系统 `ModemManager` 共用 QMI 通道。

注意：  
同时运行两个管理方时，不建议让两边同时管理拨号、APN 或数据连接。

## 三、可选：把模组切到更合适的 USBNET 模式

如果你确认模组当前模式不对，可以执行：

```bash
sudo apt update
sudo apt install -y socat

echo 'AT+QCFG="usbnet",0;+CFUN=1,1' | sudo socat - /dev/ttyUSB2,crnl
```

说明：

- `AT+QCFG="usbnet",0`：切到常见的 QMI 模式
- `AT+CFUN=1,1`：重启模组
- `/dev/ttyUSB2` 只是示例，实际 AT 口请按你的设备调整

## 四、安装部署

### 1. 获取本仓库

```sh
git clone https://github.com/maidou9505/Vohive-1.5.5.git
cd Vohive-155
```

> 若无法使用 git，也可在仓库页面 `Code → Download ZIP` 下载后解压，进入解压目录。

### 2. 运行安装脚本

Linux / OpenWrt：

```sh
sudo sh install.sh
```

脚本会自动识别当前架构（amd64 / arm64 / armv7），从 `release/` 目录选取对应二进制安装，并注册 systemd 或 OpenWrt procd 服务。

指定二进制文件（可选，默认自动匹配）：

```sh
sudo sh install.sh --local ./release/vohive_v1.5.5-10-gf9eb85d_linux_amd64
```

仅安装二进制（跳过自动服务注册）：

```sh
sudo sh install.sh --no-systemd
```

预览将执行的操作（不实际改动系统）：

```sh
sh install.sh --dry-run
```

卸载：

```sh
sudo sh uninstall.sh
```

### 3. 访问后台

安装完成后用浏览器打开 `http://<设备IP>:7575`（安装脚本结束时也会打印可用的访问链接）。默认 Web 账号密码：`admin / admin`。


## 默认安装目录（便携部署）

- 二进制：`/opt/vohive/bin/vohive`
- 配置：`/opt/vohive/config/config.yaml`
- 数据：`/opt/vohive/data`
- 日志目录：`/opt/vohive/logs`


## 五、Docker 部署（可选）

镜像已发布到 Docker Hub：**`orsoman/vohive`**，支持 `amd64 / arm64 / armv7`，由 GitHub Actions 自动多架构构建。适合已装好 Docker 的系统（如 iStoreOS）。

### 方式一：直接使用发布镜像（推荐）

```sh
docker run -d --name vohive \
  --network host --privileged \
  -v /dev:/dev \
  -v "$PWD/config:/app/config" \
  -v "$PWD/data:/app/data" \
  -v "$PWD/logs:/app/logs" \
  --restart unless-stopped \
  orsoman/vohive:latest
```

或使用仓库内的 `docker-compose.yml`（已配好网络与设备直通）：

```sh
git clone https://github.com/Orson-Yan/Vohive-155.git
cd Vohive-155
docker compose up -d
```

`docker-compose.yml` 默认开启 `network_mode: host`、`privileged` 和 `/dev` 直通，因此模组的网络接口与 `ttyUSB*` / `cdc-wdm*` 控制口对容器可见，并支持热插拔。

### 方式二：本地构建

不想用发布镜像、或改动了内容时，在仓库目录执行：

```sh
docker build -t orsoman/vohive:latest .
docker compose up -d
```

构建时按当前架构自动从 `release/` 选取对应的静态二进制。

### 访问后台

浏览器打开 `http://<设备IP>:7575`，默认账号密码 `admin / admin`。配置持久化在 `./config`，数据在 `./data`。

## 六、机器人常用命令

- `/list`：查看设备列表
- `/sms 设备ID`：查看最近短信
- `/send 设备ID 号码 内容`：发送短信
- `/rotate 设备ID`：切换 IP
- `/esim 设备ID`：查看 eSIM profile
- `/switch 设备ID 序号或 ICCID`：切换 eSIM profile
- `/vocall 设备ID 号码`：发起 VoWiFi 模拟呼叫

## 七、补充说明

- VoWiFi 不是只要有网就一定能用，还取决于运营商、号码状态和网络环境要求
- 本程序已禁止国内运营商卡发起VoWifi，请遵纪守法。

### 程序截图

![image](https://cdn.nodeimage.com/i/rnGhjMfPlMatrdxQMPogawI3d5OGc1Fu.png)

![image](https://cdn.nodeimage.com/i/GGAj5ua1dK4vZihroXV0pUmT7COonPnQ.png)

![image](https://cdn.nodeimage.com/i/hX90MLQqjmgkaPkZt4Pz4uCM1lHmDBx4.png)

![image](https://cdn.nodeimage.com/i/jbbwBuP1Zu9iPpfZrSsXzftGo0et5i4F.png)

![image](https://cdn.nodeimage.com/i/P7BpZu8fF98622Q3VCZlafg4aBHVM8Qu.png)

![image](https://cdn.nodeimage.com/i/X5Ps5w9AHo1Qas6DDsnxYnbrfYcVhAfV.png)
