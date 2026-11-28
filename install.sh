#!/usr/bin/env bash
# ==============================================================================
#  Arch / CachyOS Environment Installer & Bootstrap Script
#  Setup: Niri (Wayland) + Quickshell (DynamicIslandShell) + Kitty + Fish
# ==============================================================================

set -euo pipefail

# --- Color Formatting ---
BOLD='\033[1m'
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

msg_info()    { echo -e "${BLUE}${BOLD}[ИНФО]${NC} $*"; }
msg_success() { echo -e "${GREEN}${BOLD}[ГОТОВО]${NC} $*"; }
msg_warn()    { echo -e "${YELLOW}${BOLD}[ВНИМАНИЕ]${NC} $*"; }
msg_error()   { echo -e "${RED}${BOLD}[ОШИБКА]${NC} $*"; }

# --- Flags ---
INSTALL_EXTRA_APPS=true
INSTALL_FLATPAKS=true

for arg in "$@"; do
    case "$arg" in
        --core-only)
            INSTALL_EXTRA_APPS=false
            INSTALL_FLATPAKS=false
            ;;
        --no-flatpak)
            INSTALL_FLATPAKS=false
            ;;
        --help|-h)
            echo "Использование: $0 [ПАРАМЕТРЫ]"
            echo "Параметры:"
            echo "  --core-only   Установить только ядро системы (Niri, Quickshell, Kitty, Fish, шрифты, аудио)"
            echo "  --no-flatpak  Пропустить установку Flatpak приложений"
            echo "  --help, -h    Показать эту справку"
            exit 0
            ;;
    esac
done

echo -e "${PURPLE}${BOLD}"
echo "╔════════════════════════════════════════════════════════════════╗"
echo "║          Установка и настройка рабочего окружения              ║"
echo "║      Niri + Quickshell + Fish + Kitty (CachyOS / Arch)        ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo -e "${NC}"

# --- 1. Проверка прав пользователя ---
if [ "$EUID" -eq 0 ]; then
    msg_error "Не запускайте этот скрипт от пользователя root!"
    msg_error "Запустите от обычного пользователя (скрипт сам запросит sudo при необходимости)."
    exit 1
fi

msg_info "Проверка прав sudo..."
sudo -v
# Обновляем таймер sudo в фоновом режиме, пока скрипт работает
while true; do sudo -n true; sleep 60; kill -0 "$$" || exit; done 2>/dev/null &

# --- 2. Определение дистрибутива ---
if [ ! -f /etc/os-release ]; then
    msg_error "Не удалось определить дистрибутив Linux (/etc/os-release не найден)."
    exit 1
fi

. /etc/os-release
msg_info "Обнаружена система: $PRETTY_NAME"

IS_CACHYOS=false
if [ "${ID:-}" = "cachyos" ] || [ "${ID_LIKE:-}" = "cachyos" ] || grep -qi "cachyos" /etc/os-release; then
    IS_CACHYOS=true
    msg_info "Репозитории CachyOS активированы."
fi

# --- 3. Проверка расположения и копирование конфигов ---
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET_CONFIG="$HOME/.config"

if [ "$SCRIPT_DIR" != "$TARGET_CONFIG" ]; then
    msg_info "Скрипт запущен из внешней директории: $SCRIPT_DIR"
    msg_info "Синхронизация конфигурационных файлов в $TARGET_CONFIG..."
    mkdir -p "$TARGET_CONFIG"
    
    # Копируем всё содержимое, исключая .git и сам install.sh
    for item in "$SCRIPT_DIR"/* "$SCRIPT_DIR"/.[!.]*; do
        [ -e "$item" ] || continue
        base_name="$(basename "$item")"
        [ "$base_name" = ".git" ] && continue
        [ "$base_name" = "install.sh" ] && continue
        
        cp -rn "$item" "$TARGET_CONFIG/" 2>/dev/null || cp -r "$item" "$TARGET_CONFIG/"
    done
    msg_success "Конфиги скопированы в $TARGET_CONFIG"
else
    msg_info "Конфиги уже находятся в $TARGET_CONFIG"
fi

# --- 4. Проверка и установка AUR helper (yay / paru) ---
AUR_HELPER=""
if command -v yay >/dev/null 2>&1; then
    AUR_HELPER="yay"
elif command -v paru >/dev/null 2>&1; then
    AUR_HELPER="paru"
else
    msg_info "AUR helper не найден. Установка yay..."
    sudo pacman -S --needed --noconfirm base-devel git
    BUILD_DIR="$(mktemp -d)"
    git clone https://aur.archlinux.org/yay-bin.git "$BUILD_DIR/yay-bin" || git clone https://aur.archlinux.org/yay.git "$BUILD_DIR/yay"
    cd "$BUILD_DIR"/*
    makepkg -si --noconfirm
    cd "$SCRIPT_DIR"
    rm -rf "$BUILD_DIR"
    AUR_HELPER="yay"
    msg_success "yay успешно установлен!"
fi
msg_info "Используется AUR helper: $AUR_HELPER"

# --- 5. Функция универсальной установки пакетов ---
install_pkg() {
    local pkgs=("$@")
    local pacman_queue=()
    local aur_queue=()

    for p in "${pkgs[@]}"; do
        if pacman -Qq "$p" >/dev/null 2>&1; then
            continue
        fi

        if pacman -Si "$p" >/dev/null 2>&1; then
            pacman_queue+=("$p")
        else
            aur_queue+=("$p")
        fi
    done

    if [ ${#pacman_queue[@]} -gt 0 ]; then
        msg_info "Установка через pacman: ${pacman_queue[*]}"
        sudo pacman -S --needed --noconfirm "${pacman_queue[@]}"
    fi

    if [ ${#aur_queue[@]} -gt 0 ]; then
        msg_info "Установка через $AUR_HELPER: ${aur_queue[*]}"
        "$AUR_HELPER" -S --needed --noconfirm "${aur_queue[@]}"
    fi
}

# --- 6. Установка пакетов базовой системы и утилит сборки ---
msg_info "Обновление баз данных пакетов..."
sudo pacman -Sy

msg_info "Установка инструментов сборки и базовых утилит..."
install_pkg \
    base-devel \
    git \
    curl \
    wget \
    rsync \
    unzip \
    zip \
    jq \
    pkgfile \
    gcc \
    clang \
    cmake \
    ripgrep \
    tree

# --- 7. Установка Wayland, Niri и Quickshell ---
msg_info "Установка Niri, Quickshell и Wayland-компонентов..."
install_pkg \
    niri \
    xwayland-satellite \
    swaylock \
    slurp \
    grim \
    wl-clipboard \
    brightnessctl \
    playerctl \
    libnotify \
    polkit-kde-agent \
    xdg-desktop-portal \
    xdg-desktop-portal-gnome \
    xdg-desktop-portal-gtk \
    xdg-user-dirs \
    xsettingsd

# Quickshell (в CachyOS есть в репо, в Arch в AUR)
if pacman -Si quickshell >/dev/null 2>&1 || "$AUR_HELPER" -Si quickshell >/dev/null 2>&1; then
    install_pkg quickshell
elif "$AUR_HELPER" -Si quickshell-git >/dev/null 2>&1; then
    install_pkg quickshell-git
fi

# Обои (awww или swww)
if pacman -Si awww >/dev/null 2>&1 || "$AUR_HELPER" -Si awww >/dev/null 2>&1; then
    install_pkg awww
elif pacman -Si swww >/dev/null 2>&1 || "$AUR_HELPER" -Si swww >/dev/null 2>&1; then
    install_pkg swww
fi

# --- 8. Установка аудио (PipeWire & WirePlumber) ---
msg_info "Установка звуковой подсистемы (PipeWire)..."
install_pkg \
    pipewire \
    wireplumber \
    pipewire-pulse \
    pipewire-alsa \
    pavucontrol

# --- 9. Установка терминала, шелла и CLI-утилит ---
msg_info "Установка Kitty, Fish, Neovim и CLI-утилит..."
install_pkg \
    kitty \
    fish \
    fastfetch \
    btop \
    cava \
    kew \
    neovim \
    vim

# --- 10. Установка шрифтов и тем оформления ---
msg_info "Установка шрифтов и тем (Breeze, Capitaine)..."
install_pkg \
    ttf-jetbrains-mono \
    ttf-meslo-nerd \
    ttf-roboto \
    otf-junicode \
    awesome-terminal-fonts \
    noto-fonts \
    noto-fonts-emoji \
    noto-fonts-cjk \
    cantarell-fonts \
    ttf-dejavu \
    ttf-liberation \
    breeze \
    breeze-gtk \
    breeze-icons \
    capitaine-cursors

# --- 11. Системные службы (Сеть, Bluetooth, Питание) ---
msg_info "Установка системных демонов..."
install_pkg \
    networkmanager \
    bluez \
    bluez-utils \
    upower \
    power-profiles-daemon

# --- 12. Пользовательские приложения (опционально) ---
if [ "$INSTALL_EXTRA_APPS" = true ]; then
    msg_info "Установка пользовательских приложений (Браузер, Файловый менеджер, Мультимедиа)..."
    
    # Zen Browser
    if pacman -Si zen-browser-bin >/dev/null 2>&1 || "$AUR_HELPER" -Si zen-browser-bin >/dev/null 2>&1; then
        install_pkg zen-browser-bin
    elif pacman -Si firefox >/dev/null 2>&1; then
        install_pkg firefox
    fi

    # KDE/Qt Utilities
    install_pkg \
        dolphin \
        ark \
        kcalc \
        gwenview \
        haruna \
        mpv \
        imv

    # Дополнительные инструменты (Steam, Godot, Blender, OBS)
    install_pkg \
        steam \
        prismlauncher \
        obs-studio \
        godot \
        blender \
        obsidian 2>/dev/null || true

    # Скринсейвер и музыкальные AUR пакеты
    install_pkg hypa-ttfx-bin spotify 2>/dev/null || true
fi

# --- 13. Flatpak приложения ---
if [ "$INSTALL_FLATPAKS" = true ]; then
    msg_info "Проверка и установка Flatpak..."
    install_pkg flatpak
    sudo flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo

    FLATPAK_APPS=(
        "org.telegram.desktop"
        "com.github.taiko2k.tauonmb"
        "it.mijorus.gearlever"
    )
    for fapp in "${FLATPAK_APPS[@]}"; do
        if ! flatpak info "$fapp" >/dev/null 2>&1; then
            msg_info "Установка Flatpak: $fapp..."
            flatpak install -y flathub "$fapp" 2>/dev/null || msg_warn "Пропущен Flatpak: $fapp"
        fi
    done
fi

# --- 14. Настройка каталогов и symlink'ов в ~/.local/bin ---
msg_info "Настройка локальных скриптов и симлинков..."
mkdir -p "$HOME/.local/bin"

# 1. Kitty wrapper link (перехватывает вызовы kitty и запускает open_terminal.sh)
if [ -f "$HOME/.config/niri/scripts/open_terminal.sh" ]; then
    ln -sf "$HOME/.config/niri/scripts/open_terminal.sh" "$HOME/.local/bin/kitty"
    msg_success "Создан симлинк ~/.local/bin/kitty -> open_terminal.sh"
fi

# 2. Telegram wrapper
cat << 'INNER_TEOF' > "$HOME/.local/bin/telegram"
#!/bin/sh
if command -v flatpak >/dev/null 2>&1 && flatpak info org.telegram.desktop >/dev/null 2>&1; then
    exec flatpak run org.telegram.desktop "$@"
elif command -v telegram-desktop >/dev/null 2>&1; then
    exec /usr/bin/telegram-desktop "$@"
fi
INNER_TEOF
chmod +x "$HOME/.local/bin/telegram"
ln -sf "$HOME/.local/bin/telegram" "$HOME/.local/bin/telegram-desktop"

# 3. Добавление ~/.local/bin в PATH для .profile и .bashrc
if [ -f "$HOME/.profile" ]; then
    if ! grep -q '\.local/bin' "$HOME/.profile"; then
        echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$HOME/.profile"
    fi
else
    echo 'export PATH="$HOME/.local/bin:$PATH"' > "$HOME/.profile"
fi

if [ -f "$HOME/.bashrc" ]; then
    if ! grep -q '\.local/bin' "$HOME/.bashrc"; then
        echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$HOME/.bashrc"
    fi
fi

# --- 15. Компиляция C++ вспомогательных утилит ---
msg_info "Компиляция необходимых C++ утилит..."

# 1. toggle_touchpad
if [ -f "$HOME/.config/niri/scripts/toggle_touchpad.cpp" ]; then
    msg_info "Компиляция toggle_touchpad.cpp..."
    g++ -O3 "$HOME/.config/niri/scripts/toggle_touchpad.cpp" -o "$HOME/.config/niri/scripts/toggle_touchpad" 2>/dev/null || msg_warn "Не удалось скомпилировать toggle_touchpad"
fi

# 2. systemInfo (мониторинг CPU/RAM/GPU для Quickshell)
if [ -f "$HOME/.config/quickshell/services/scripts/main.cpp" ]; then
    msg_info "Компиляция systemInfo (main.cpp)..."
    g++ -O3 "$HOME/.config/quickshell/services/scripts/main.cpp" -o "$HOME/.config/quickshell/services/scripts/systemInfo" 2>/dev/null || msg_warn "Не удалось скомпилировать systemInfo"
fi

# --- 16. Установка прав на исполнение скриптов ---
msg_info "Выставление прав на исполнение (chmod +x)..."
chmod +x "$HOME/.config/niri/scripts/"* 2>/dev/null || true
chmod +x "$HOME/.config/quickshell/services/scripts/"* 2>/dev/null || true
chmod +x "$HOME/.config/quickshell/services/cava/"*.sh 2>/dev/null || true
chmod +x "$HOME/.config/screensaver/"*.sh 2>/dev/null || true
chmod +x "$HOME/.local/bin/"* 2>/dev/null || true

# --- 17. Настройка тем GTK и курсоров ---
msg_info "Настройка конфигурации GTK (Breeze-Dark + Capitaine Cursors)..."
cat << 'INNER_GTK2' > "$HOME/.gtkrc-2.0"
gtk-enable-animations=1
gtk-theme-name="Breeze-Dark"
gtk-primary-button-warps-slider=1
gtk-toolbar-style=3
gtk-menu-images=1
gtk-button-images=1
gtk-cursor-blink-time=1000
gtk-cursor-blink=1
gtk-cursor-theme-size=24
gtk-cursor-theme-name="capitaine-cursors"
gtk-sound-theme-name="ocean"
gtk-icon-theme-name="breeze-dark"
gtk-font-name="Noto Sans,  10"
INNER_GTK2

mkdir -p "$HOME/.config/gtk-3.0"
cat << 'INNER_GTK3' > "$HOME/.config/gtk-3.0/settings.ini"
[Settings]
gtk-application-prefer-dark-theme=true
gtk-button-images=true
gtk-cursor-blink=true
gtk-cursor-blink-time=1000
gtk-cursor-theme-name=capitaine-cursors
gtk-cursor-theme-size=24
gtk-decoration-layout=icon:minimize,maximize,close
gtk-enable-animations=true
gtk-font-name=Noto Sans,  10
gtk-icon-theme-name=breeze-dark
gtk-menu-images=true
gtk-primary-button-warps-slider=true
gtk-sound-theme-name=ocean
gtk-theme-name=Breeze
gtk-toolbar-style=3
INNER_GTK3

mkdir -p "$HOME/.config/gtk-4.0"
cat << 'INNER_GTK4' > "$HOME/.config/gtk-4.0/settings.ini"
[Settings]
gtk-application-prefer-dark-theme=true
gtk-cursor-blink=true
gtk-cursor-blink-time=1000
gtk-cursor-theme-name=capitaine-cursors
gtk-cursor-theme-size=24
gtk-decoration-layout=icon:minimize,maximize,close
gtk-enable-animations=true
gtk-font-name=Noto Sans,  10
gtk-icon-theme-name=breeze-dark
gtk-primary-button-warps-slider=true
gtk-sound-theme-name=ocean
INNER_GTK4

# --- 18. Регистрация шрифтов ---
msg_info "Обновление кэша шрифтов (fc-cache)..."
mkdir -p "$HOME/.local/share/fonts"
if [ -d "$HOME/.config/quickshell/services/fonts" ]; then
    cp -rn "$HOME/.config/quickshell/services/fonts/"* "$HOME/.local/share/fonts/" 2>/dev/null || true
fi
fc-cache -fv >/dev/null 2>&1

# --- 19. Настройка обоев и генерация темы ---
if [ -f "$HOME/.config/niri/scripts/launch_agy.sh" ]; then
    msg_info "Генерация цветовой палитры Kitty..."
    bash "$HOME/.config/niri/scripts/launch_agy.sh" --generate-only 2>/dev/null || true
fi

# --- 20. Активация systemd служб ---
msg_info "Включение системных служб..."
sudo systemctl enable --now NetworkManager 2>/dev/null || true
sudo systemctl enable --now bluetooth 2>/dev/null || true
sudo systemctl enable --now upower 2>/dev/null || true
if [ "$IS_CACHYOS" = true ]; then
    sudo systemctl enable --now ananicy-cpp 2>/dev/null || true
fi

# Пользовательские службы Pipewire
msg_info "Включение пользовательских аудио-служб PipeWire..."
systemctl --user enable --now pipewire pipewire-pulse wireplumber 2>/dev/null || true

# --- 21. Настройка Fish как оболочки по умолчанию ---
if command -v fish >/dev/null 2>&1; then
    FISH_BIN="$(which fish)"
    if ! grep -Fxq "$FISH_BIN" /etc/shells; then
        echo "$FISH_BIN" | sudo tee -a /etc/shells >/dev/null
    fi

    CURRENT_SHELL="$(getent passwd "$USER" | cut -d: -f7)"
    if [ "$CURRENT_SHELL" != "$FISH_BIN" ]; then
        msg_info "Установка Fish в качестве командной оболочки по умолчанию ($FISH_BIN)..."
        chsh -s "$FISH_BIN" "$USER" || msg_warn "Не удалось автоматически изменить шелл, выполните: chsh -s $FISH_BIN"
    else
        msg_info "Fish уже установлен как командная оболочка по умолчанию."
    fi
fi

# --- 22. Проверка автозапуска Niri на tty1 ---
if [ -f "$HOME/.config/fish/config.fish" ]; then
    if ! grep -q "exec niri --session" "$HOME/.config/fish/config.fish"; then
        msg_info "Добавление автозапуска Niri на tty1 в config.fish..."
        cat << 'INNER_FEOF' >> "$HOME/.config/fish/config.fish"

if status is-login
    if test (tty) = "/dev/tty1"
        exec niri --session
    end
end
INNER_FEOF
    fi
fi

echo -e "\n${GREEN}${BOLD}════════════════════════════════════════════════════════════════${NC}"
echo -e "${GREEN}${BOLD}      Установка и настройка успешно завершены!                  ${NC}"
echo -e "${GREEN}${BOLD}════════════════════════════════════════════════════════════════${NC}"
echo -e "Что было настроено:"
echo -e "  ✔ Окружение:    ${CYAN}Niri${NC} + ${CYAN}Quickshell (DynamicIslandShell)${NC}"
echo -e "  ✔ Терминал:     ${CYAN}Kitty${NC} (с обёрткой в ~/.local/bin/kitty)"
echo -e "  ✔ Оболочка:     ${CYAN}Fish${NC} (автозапуск niri при входе на tty1)"
echo -e "  ✔ Звук:         ${CYAN}PipeWire${NC} + ${CYAN}WirePlumber${NC}"
echo -e "  ✔ Темы/шрифты:  ${CYAN}Capitaine-cursors${NC}, ${CYAN}Breeze-Dark${NC}, ${CYAN}JetBrains Mono${NC}"
echo -e "  ✔ Скомпилированы: ${CYAN}toggle_touchpad${NC}, ${CYAN}systemInfo${NC}"
echo -e ""
echo -e "${YELLOW}${BOLD}Следующие шаги:${NC}"
echo -e "1. Перезагрузите компьютер (${BOLD}sudo reboot${NC})."
echo -e "2. Войдите в систему на ${BOLD}tty1${NC} — сессия Niri запустится автоматически!"
echo -e "════════════════════════════════════════════════════════════════\n"
