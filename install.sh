#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OVERLAY_DEST="$HOME/factorio-overlay"
MOD_FOLDER_NAME="stream-stats-exporter_0.1.0"

echo "=== Factorio LiveStream HUD — Instalador ==="

# 1. Detectar gerenciador de pacotes
PKG_MGR=""
if command -v apt-get >/dev/null 2>&1; then
  PKG_MGR="apt"
elif command -v dnf >/dev/null 2>&1; then
  PKG_MGR="dnf"
elif command -v pacman >/dev/null 2>&1; then
  PKG_MGR="pacman"
elif command -v zypper >/dev/null 2>&1; then
  PKG_MGR="zypper"
fi

install_pkg() {
  local pkg="$1"
  echo "Instalando: $pkg..."
  case "$PKG_MGR" in
    apt)
      sudo apt-get update -y && sudo apt-get install -y "$pkg"
      ;;
    dnf)
      sudo dnf install -y "$pkg"
      ;;
    pacman)
      sudo pacman -Sy --noconfirm "$pkg"
      ;;
    zypper)
      sudo zypper install -y "$pkg"
      ;;
    *)
      echo "AVISO: Não foi possível instalar '$pkg' automaticamente nesta distro. Instale manualmente e rode novamente."
      return 1
      ;;
  esac
}

# Garantir git e curl
for cmd in git curl; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    install_pkg "$cmd" || exit 1
  fi
done

# Garantir Docker
if ! command -v docker >/dev/null 2>&1; then
  echo "Docker não encontrado. Tentando instalar..."
  case "$PKG_MGR" in
    apt)
      install_pkg docker.io || exit 1
      install_pkg docker-compose-v2 || install_pkg docker-compose || true
      ;;
    dnf)
      install_pkg moby-engine || exit 1
      install_pkg docker-compose-plugin || true
      ;;
    pacman)
      install_pkg docker || exit 1
      install_pkg docker-compose || true
      ;;
    zypper)
      install_pkg docker || exit 1
      install_pkg docker-compose || true
      ;;
    *)
      echo "ERRO: Instale o Docker na sua distro e execute este script novamente."
      exit 1
      ;;
  esac
fi

if command -v systemctl >/dev/null 2>&1; then
  sudo systemctl enable --now docker >/dev/null 2>&1 || true
fi

# 2. Etapa 1/2: Garantir grupo docker e exigir reinicialização antes de prosseguir
ADDED_DOCKER_GROUP=0
if ! id -nG "$USER" | grep -qE '\bdocker\b'; then
  echo "Adicionando $USER ao grupo docker..."
  sudo usermod -aG docker "$USER" || true
  ADDED_DOCKER_GROUP=1
fi

if ! id -nG | grep -qE '\bdocker\b'; then
  if [ "$ADDED_DOCKER_GROUP" -eq 1 ]; then
    echo "O usuário '$USER' foi adicionado ao grupo 'docker', mas a sessão atual ainda não carregou essa permissão."
  else
    echo "O usuário '$USER' ainda não está com o grupo 'docker' ativo na sessão atual."
  fi
  echo "Reinicie o computador (sudo reboot) e execute ./install.sh novamente para concluir a instalação."
  exit 0
fi

# 3. Etapa 2/2: Localizar diretório base do Factorio
FACTORIO_BASE=""
for candidate in \
  "$HOME/.factorio" \
  "$HOME/.local/share/factorio" \
  "$HOME/.var/app/com.valvesoftware.Steam/.factorio"
do
  if [ -d "$candidate/mods" ] || [ -d "$candidate/script-output" ]; then
    FACTORIO_BASE="$candidate"
    break
  fi
done

if [ -z "$FACTORIO_BASE" ]; then
  found_mods="$(find "$HOME" -maxdepth 5 -type d -path "*factorio**/mods" 2>/dev/null | head -n 1 || true)"
  if [ -n "$found_mods" ]; then
    FACTORIO_BASE="$(dirname "$found_mods")"
  fi
fi

if [ -z "$FACTORIO_BASE" ]; then
  FACTORIO_BASE="$HOME/.factorio"
fi

MOD_DEST="$FACTORIO_BASE/mods/$MOD_FOLDER_NAME"
SCRIPT_OUT_DEST="$FACTORIO_BASE/script-output"

echo "Diretório Factorio: $FACTORIO_BASE"
mkdir -p "$MOD_DEST" "$SCRIPT_OUT_DEST" "$OVERLAY_DEST/public" "$OVERLAY_DEST/data"

# 4. Copiar mod
cp -f "$REPO_DIR/mods/$MOD_FOLDER_NAME/control.lua" "$MOD_DEST/control.lua"
cp -f "$REPO_DIR/mods/$MOD_FOLDER_NAME/info.json" "$MOD_DEST/info.json"

# 5. Copiar overlay e ajustar caminho de script-output se necessário
cp -f "$REPO_DIR/factorio-overlay/docker-compose.yml" "$OVERLAY_DEST/docker-compose.yml"
cp -f "$REPO_DIR/factorio-overlay/server.js" "$OVERLAY_DEST/server.js"
cp -rf "$REPO_DIR/factorio-overlay/public/"* "$OVERLAY_DEST/public/"

if [ "$SCRIPT_OUT_DEST" != "$HOME/.factorio/script-output" ]; then
  sed -i "s|~/.factorio/script-output|$SCRIPT_OUT_DEST|g" "$OVERLAY_DEST/docker-compose.yml"
fi

# 6. Subir container
cd "$OVERLAY_DEST"
if docker compose version >/dev/null 2>&1; then
  docker compose up -d
elif command -v docker-compose >/dev/null 2>&1; then
  docker-compose up -d
else
  echo "Docker Compose não encontrado. Inicie o container manualmente em $OVERLAY_DEST."
  exit 1
fi

echo ""
echo "=== Tudo pronto! ==="
echo "1. Abra o Factorio e ative o mod nas configurações de Mods."
echo "2. Entre no save, clique em 'LiveStream' no topo esquerdo e marque as variáveis."
echo "3. Acesse http://localhost:8085 para posicionar/renomear e use http://localhost:8085/overlay.html no OBS."
