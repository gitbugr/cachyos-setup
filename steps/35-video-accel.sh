# Intel hardware video acceleration (VA-API), so video plays on the GPU
# instead of the CPU: cooler, quieter fans, longer battery.
#
# CachyOS's chwd installs a driver when it recognises the GPU but never
# checks that it loads. This step installs the right driver, pins it with LIBVA_DRIVER_NAME so libva doesn't
# fall back to the wrong one, and checks with vainfo that it can decode.
#   iHD  (intel-media-driver):  Broadwell (2014) and newer, e.g. the 2018 MBP's
#                               Iris Plus 655 (Coffee Lake)
#   i965 (libva-intel-driver):  older GPUs, used only if iHD can't initialise
# Undo: delete ~/.config/uwsm/env.d/60-video-accel and log in again.
DESC="Intel hardware video acceleration (VA-API)"

source "$ROOT/lib/common.sh"

env_file="$HOME/.config/uwsm/env.d/60-video-accel"

applies() { lspci -nn 2>/dev/null | grep -iE 'vga|3d|display' | grep -q '\[8086:'; }

render_node() {
  local n
  for n in /dev/dri/renderD*; do
    [[ $(cat "/sys/class/drm/${n##*/}/device/vendor" 2>/dev/null) == 0x8086 ]] && { echo "$n"; return; }
  done
  return 1
}

# Succeeds if libva can load driver $1 on the Intel GPU and it offers decoding.
driver_works() {
  local node; node=$(render_node) || return 1
  LIBVA_DRIVER_NAME=$1 vainfo --display drm --device "$node" 2>/dev/null | grep -q 'VAEntrypointVLD'
}

pinned_driver() { sed -n 's/^export LIBVA_DRIVER_NAME=\([A-Za-z0-9]*\)$/\1/p' "$env_file" 2>/dev/null; }

check() {
  local d; d=$(pinned_driver)
  [[ -n $d ]] && command -v vainfo >/dev/null && driver_works "$d"
}

apply() {
  local driver
  pkg_add libva-utils intel-media-driver
  if driver_works iHD; then
    driver=iHD
  else
    warn "iHD driver can't initialise on this GPU; trying the older i965 driver"
    pkg_add libva-intel-driver
    driver_works i965 || die "neither iHD nor i965 works; see: vainfo --display drm"
    driver=i965
  fi

  mkdir -p "$(dirname "$env_file")"
  printf '# Written by cachyos-setup (steps/35-video-accel.sh)\nexport LIBVA_DRIVER_NAME=%s\n' "$driver" >"$env_file"
  ok "VA-API driver: $driver (pinned in $env_file)"

  # mpv decodes in software unless told otherwise.
  if command -v mpv >/dev/null; then
    append_once "$HOME/.config/mpv/mpv.conf" '^\s*hwdec\s*=' '# Hardware video decoding (VA-API), added by cachyos-setup
hwdec=auto-safe' && ok "mpv: hwdec=auto-safe"
  fi

  local profiles
  profiles=$(LIBVA_DRIVER_NAME=$driver vainfo --display drm --device "$(render_node)" 2>/dev/null |
    awk '/VAEntrypointVLD/ {p = $1; sub(/^VAProfile/, "", p); sub(/:$/, "", p); printf "%s ", p}')
  ok "GPU can decode: $profiles"
  warn "log out and back in so every app picks up LIBVA_DRIVER_NAME"
}
