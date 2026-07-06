#!/bin/sh
set -eu

REPO_DIR="$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)"
TMP_ROOT="$(mktemp -d)"
trap 'rm -rf "$TMP_ROOT"' EXIT INT TERM

assert_contains() {
  haystack="$1"
  needle="$2"
  printf '%s' "$haystack" | grep -F "$needle" >/dev/null 2>&1 || {
    printf 'assert_contains failed: missing [%s]\n' "$needle" >&2
    exit 1
  }
}

make_fakebin() {
  fakebin="$1"
  mkdir -p "$fakebin"

  cat >"$fakebin/uname" <<'EOF'
#!/bin/sh
if [ "${1:-}" = "-s" ]; then
  printf 'Linux\n'
elif [ "${1:-}" = "-m" ]; then
  printf '%s\n' "${FAKE_UNAME_M:-x86_64}"
else
  printf 'Linux\n'
fi
EOF

  cat >"$fakebin/id" <<'EOF'
#!/bin/sh
if [ "${1:-}" = "-u" ]; then
  printf '0\n'
else
  /usr/bin/id "$@"
fi
EOF

  cat >"$fakebin/systemctl" <<'EOF'
#!/bin/sh
printf 'systemctl %s\n' "$*" >&2
exit 0
EOF

  chmod +x "$fakebin/uname" "$fakebin/id" "$fakebin/systemctl"
}

# 生成一个本地 release 目录，内含匹配当前架构的伪二进制
make_release_dir() {
  release_dir="$1"
  arch="${2:-amd64}"
  mkdir -p "$release_dir"
  printf '#!/bin/sh\nexit 0\n' >"$release_dir/vohive_v9.9.9_linux_$arch"
  chmod +x "$release_dir/vohive_v9.9.9_linux_$arch"
}

run_install_case() {
  shell_name="$1"
  platform="$2"
  shift 2
  case_dir="$TMP_ROOT/install-$shell_name-$platform"
  fakebin="$case_dir/fakebin"
  root_dir="$case_dir/root"
  release_dir="$case_dir/release"
  mkdir -p "$root_dir"
  make_fakebin "$fakebin"
  make_release_dir "$release_dir" amd64

  openwrt_release="$case_dir/openwrt_release"
  procd_path="$case_dir/procd"
  systemd_dir="$case_dir/systemd"
  init_path="$case_dir/init.d/vohive"
  service_path="$case_dir/vohive.service"

  mkdir -p "$(dirname "$init_path")" "$systemd_dir"
  : >"$procd_path"

  if [ "$platform" = "openwrt" ]; then
    printf 'DISTRIB_ID=OpenWrt\n' >"$openwrt_release"
  else
    rm -f "$openwrt_release"
  fi

  if [ "$platform" = "systemd" ]; then
    : >"$systemd_dir/active"
  else
    rm -f "$systemd_dir/active"
  fi

  env \
    PATH="$fakebin:$PATH" \
    VOHIVE_INSTALL_ROOT="$root_dir/opt/vohive" \
    VOHIVE_RELEASE_DIR="$release_dir" \
    VOHIVE_OPENWRT_RELEASE_FILE="$openwrt_release" \
    VOHIVE_PROCD_PATH="$procd_path" \
    VOHIVE_SYSTEMD_RUN_DIR="$systemd_dir/active" \
    VOHIVE_OPENWRT_INIT_PATH="$init_path" \
    VOHIVE_SYSTEMD_SERVICE_PATH="$service_path" \
    "$shell_name" "$REPO_DIR/install.sh" --dry-run "$@" 2>&1
}

run_uninstall_case() {
  shell_name="$1"
  platform="$2"
  shift 2
  case_dir="$TMP_ROOT/uninstall-$shell_name-$platform"
  fakebin="$case_dir/fakebin"
  root_dir="$case_dir/root"
  mkdir -p "$root_dir"
  make_fakebin "$fakebin"

  openwrt_release="$case_dir/openwrt_release"
  procd_path="$case_dir/procd"
  systemd_dir="$case_dir/systemd"
  init_path="$case_dir/init.d/vohive"
  service_path="$case_dir/vohive.service"

  mkdir -p "$(dirname "$init_path")" "$systemd_dir"
  : >"$procd_path"
  : >"$init_path"
  : >"$service_path"

  if [ "$platform" = "openwrt" ]; then
    printf 'DISTRIB_ID=OpenWrt\n' >"$openwrt_release"
  else
    rm -f "$openwrt_release"
  fi

  if [ "$platform" = "systemd" ]; then
    : >"$systemd_dir/active"
  else
    rm -f "$systemd_dir/active"
  fi

  env \
    PATH="$fakebin:$PATH" \
    VOHIVE_INSTALL_ROOT="$root_dir/opt/vohive" \
    VOHIVE_OPENWRT_RELEASE_FILE="$openwrt_release" \
    VOHIVE_PROCD_PATH="$procd_path" \
    VOHIVE_SYSTEMD_RUN_DIR="$systemd_dir/active" \
    VOHIVE_OPENWRT_INIT_PATH="$init_path" \
    VOHIVE_SYSTEMD_SERVICE_PATH="$service_path" \
    "$shell_name" "$REPO_DIR/uninstall.sh" --dry-run "$@" 2>&1
}

install_sh_output="$(run_install_case sh none --no-systemd)"
assert_contains "$install_sh_output" "手动启动命令"

install_systemd_output="$(run_install_case sh systemd)"
assert_contains "$install_systemd_output" "systemctl enable vohive"

install_openwrt_output="$(run_install_case sh openwrt)"
assert_contains "$install_openwrt_output" "init.d/vohive"

install_bash_output="$(run_install_case bash none --no-systemd)"
assert_contains "$install_bash_output" "手动启动命令"

# 缺少必要命令（如 install）时依赖自检应明确报错
depcheck_case="$TMP_ROOT/install-depcheck"
depcheck_release="$depcheck_case/release"
depcheck_bin="$depcheck_case/bin"
make_release_dir "$depcheck_release" amd64
# 构造一个不含 install 的最小 PATH：仅链入自检所需命令（排除 install）
mkdir -p "$depcheck_bin"
for c in uname mktemp id mkdir chmod cp rm sed basename dirname tr cat sh; do
  real="$(command -v "$c" 2>/dev/null || true)"
  [ -n "$real" ] && ln -sf "$real" "$depcheck_bin/$c"
done
depcheck_output="$(env -i \
  PATH="$depcheck_bin" \
  VOHIVE_INSTALL_ROOT="$depcheck_case/opt/vohive" \
  VOHIVE_RELEASE_DIR="$depcheck_release" \
  sh "$REPO_DIR/install.sh" --dry-run --no-systemd 2>&1 || true)"
assert_contains "$depcheck_output" "缺少必要命令"
assert_contains "$depcheck_output" "coreutils-install"

# 缺少匹配架构的本地二进制时应明确报错（不再联网下载）
missing_bin_case="$TMP_ROOT/install-missing"
missing_release="$missing_bin_case/release"
missing_fakebin="$missing_bin_case/fakebin"
mkdir -p "$missing_release"
make_fakebin "$missing_fakebin"
missing_output="$(env \
  PATH="$missing_fakebin:$PATH" \
  VOHIVE_INSTALL_ROOT="$missing_bin_case/opt/vohive" \
  VOHIVE_RELEASE_DIR="$missing_release" \
  sh "$REPO_DIR/install.sh" --dry-run --no-systemd 2>&1 || true)"
assert_contains "$missing_output" "未找到匹配当前架构"

uninstall_systemd_output="$(run_uninstall_case sh systemd --purge)"
assert_contains "$uninstall_systemd_output" "systemctl disable vohive"

uninstall_openwrt_output="$(run_uninstall_case sh openwrt --purge)"
assert_contains "$uninstall_openwrt_output" "init.d/vohive disable"

printf 'ok - installer compatibility smoke tests passed\n'
