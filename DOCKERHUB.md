# VoHive

面向高通 4G/5G 模组场景的一体化测试平台：短信收发、多卡管理、eSIM/eUICC 管理、Telegram/飞书/QQ Bot、VoWiFi 模拟外呼。

- **GitHub 仓库**：https://github.com/Orson-Yan/Vohive-155
- **支持架构**：`linux/amd64` · `linux/arm64` · `linux/arm/v7`（多架构镜像，`docker pull` 自动匹配）

> ⚠️ 本软件仅供个人内部测试，严禁商业使用，严禁用于任何非法或违规场景。使用即表示同意此声明。

---

## 快速开始

### docker run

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

### docker compose

```yaml
services:
  vohive:
    image: orsoman/vohive:latest
    container_name: vohive
    restart: unless-stopped
    network_mode: host
    privileged: true
    volumes:
      - ./config:/app/config
      - ./data:/app/data
      - ./logs:/app/logs
      - /dev:/dev
    environment:
      - TZ=Asia/Shanghai
```

```sh
docker compose up -d
```

---

## 设备直通（USB 模组 / 网卡）

VoHive 需要直接接管模组设备，compose/run 已配置好：

| 用途 | 配置 |
| --- | --- |
| 模组拨号接口 / USB 网卡（`usb0`、`eth1` 等） | `network_mode: host` |
| 控制口 `ttyUSB*` / `cdc-wdm*`（含热插拔） | `privileged` + `-v /dev:/dev` |

> 挂载整个 `/dev` 而非单个 `--device`，是因为模组热插拔后设备号会变；配合程序内置的 udev 监听，插拔可被自动识别。

---

## 访问后台

浏览器打开 `http://<设备IP>:7575`，默认账号密码 `admin / admin`。

首次启动若未挂载配置，会在 `/app/config/config.yaml` 自动生成最小配置；持久化数据在挂载的 `./config`、`./data`、`./logs`。

---

## 标签说明

| 标签 | 含义 |
| --- | --- |
| `latest` | 最新构建（main 分支） |
| `x.y.z`（如 `1.5.5`） | 对应版本发布 |
| `sha-xxxxxxx` | 特定提交 |

镜像由 GitHub Actions 自动多架构构建并推送。完整文档见 [GitHub 仓库](https://github.com/Orson-Yan/Vohive-155)。
