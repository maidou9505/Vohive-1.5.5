# VoHive 容器镜像（使用 release/ 内的静态二进制，多架构通用）
# 支持 amd64 / arm64 / armv7：构建时按当前架构自动选取对应二进制。
FROM alpine:3.20

# 静态二进制本身不依赖 libc；ca-certificates 供 Bot 走 HTTPS，tzdata 供 TZ 生效
RUN apk add --no-cache ca-certificates tzdata

WORKDIR /app

COPY release/ /tmp/release/
COPY docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh

RUN set -eux; \
    case "$(uname -m)" in \
      x86_64)       a=amd64 ;; \
      aarch64)      a=arm64 ;; \
      armv7l|armv7) a=armv7 ;; \
      *) echo "unsupported arch: $(uname -m)" >&2; exit 1 ;; \
    esac; \
    cp /tmp/release/vohive_*_linux_"${a}" /app/vohive; \
    chmod +x /app/vohive /usr/local/bin/docker-entrypoint.sh; \
    rm -rf /tmp/release

EXPOSE 7575
ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]
