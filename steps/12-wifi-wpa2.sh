# The BCM4364 (brcmfmac) can't do WPA3/SAE, but NetworkManager saves networks
# that offer both WPA2 and WPA3 as WPA3-only (key-mgmt sae), so they fail with
# "Failed to select authenticated key management type" in wpa_supplicant and
# look like a wrong password. A path unit watches the saved profiles and
# rewrites any sae one as WPA2-PSK the moment it's saved; NetworkManager's
# autoconnect retry then gets on. See files/nm-wpa2-only.
# Undo: sudo systemctl disable --now nm-wpa2-only.path; sudo rm
#   /usr/local/bin/nm-wpa2-only /etc/systemd/system/nm-wpa2-only.{path,service}
DESC="Wi-Fi networks saved as WPA3 switched to WPA2 (BCM4364 has no WPA3)"

source "$ROOT/lib/common.sh"

bin=/usr/local/bin/nm-wpa2-only
units=/etc/systemd/system

sae_profiles() {
  local uuid type
  while IFS=: read -r uuid type; do
    [[ $type == 802-11-wireless ]] || continue
    [[ $(nmcli -g 802-11-wireless-security.key-mgmt connection show "$uuid") == sae ]] && echo "$uuid"
  done < <(nmcli -g UUID,TYPE connection show)
  return 0
}

applies() { is_t2_mac; }

check() {
  cmp -s "$FILES/nm-wpa2-only" "$bin" &&
    cmp -s "$FILES/nm-wpa2-only.service" "$units/nm-wpa2-only.service" &&
    cmp -s "$FILES/nm-wpa2-only.path" "$units/nm-wpa2-only.path" &&
    systemctl is-enabled --quiet nm-wpa2-only.path &&
    systemctl is-active --quiet nm-wpa2-only.path &&
    [[ -z $(sae_profiles) ]]
}

apply() {
  sudo install -Dm755 "$FILES/nm-wpa2-only" "$bin"
  sudo install -Dm644 "$FILES/nm-wpa2-only.service" "$units/nm-wpa2-only.service"
  sudo install -Dm644 "$FILES/nm-wpa2-only.path" "$units/nm-wpa2-only.path"
  sudo systemctl daemon-reload
  sudo systemctl enable --now nm-wpa2-only.path
  sudo "$bin"  # fix profiles already saved
  ok "WPA3 profiles get switched to WPA2 when saved"
}
