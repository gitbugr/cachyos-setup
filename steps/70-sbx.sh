# Docker Sandboxes (sbx). Docker only packages it for Ubuntu; on Arch the AUR
# docker-sbx-bin repackages Docker's official release from
# github.com/docker/sbx-releases with a pinned checksum. Needs KVM.
DESC="Docker and Docker Sandboxes, sbx (DOCKER_SANDBOXES=yes)"

source "$ROOT/lib/common.sh"

applies() { is_on "$DOCKER_SANDBOXES"; }   # DOCKER_SANDBOXES=yes in setup.conf

check() {
  have_pkgs docker docker-sbx-bin &&
    systemctl is-enabled --quiet docker.socket &&
    id -nG "$USER" | tr ' ' '\n' | grep -qx docker
}

apply() {
  [[ -r /dev/kvm && -w /dev/kvm ]] ||
    warn "/dev/kvm not accessible; sandboxes need KVM (try: sudo usermod -aG kvm $USER)"
  pkg_add docker
  sudo systemctl enable --now docker.socket
  id -nG "$USER" | tr ' ' '\n' | grep -qx docker || { sudo usermod -aG docker "$USER"; warn "added you to the docker group: log out and in"; }
  aur_add docker-sbx-bin
  ok "$(sbx version 2>/dev/null | head -1)"
  sbx ls >/dev/null 2>&1 || warn "Not signed in yet: run 'sbx login'"
}
