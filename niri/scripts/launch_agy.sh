#!/usr/bin/env bash

THEME_FILE="$HOME/.config/quickshell/current_theme"
if [ -f "$THEME_FILE" ]; then
    THEME=$(cat "$THEME_FILE" | tr -d '[:space:]')
else
    THEME="catppuccin"
fi

CONFIG_DIR="$HOME/.config/kitty"
mkdir -p "$CONFIG_DIR"
AGY_CONF="$CONFIG_DIR/agy.conf"

case "$THEME" in
    gruvbox)
        BG="#282828"
        FG="#ebdbb2"
        SEL_BG="#504945"
        SEL_FG="#ebdbb2"
        CURSOR="#fe8019"
        C0="#282828"; C8="#928374"
        C1="#cc241d"; C9="#fb4934"
        C2="#98971a"; C10="#b8bb26"
        C3="#d79921"; C11="#fabd2f"
        C4="#458588"; C12="#83a598"
        C5="#b16286"; C13="#d3869b"
        C6="#689d6a"; C14="#8ec07c"
        C7="#a89984"; C15="#ebdbb2"
        ;;
    rosepine|rose-pine)
        BG="#191724"
        FG="#e0def4"
        SEL_BG="#26233a"
        SEL_FG="#e0def4"
        CURSOR="#c4a7e7"
        C0="#26233a"; C8="#6e6a86"
        C1="#eb6f92"; C9="#eb6f92"
        C2="#31748f"; C10="#31748f"
        C3="#f6c177"; C11="#f6c177"
        C4="#9ccfd8"; C12="#9ccfd8"
        C5="#c4a7e7"; C13="#c4a7e7"
        C6="#ebbcba"; C14="#ebbcba"
        C7="#e0def4"; C15="#e0def4"
        ;;
    cherryblossom|cherry-blossom)
        BG="#1d1a1f"
        FG="#fff4f8"
        SEL_BG="#3b343d"
        SEL_FG="#fff4f8"
        CURSOR="#ff8cba"
        C0="#1f1622"; C8="#47334e"
        C1="#e86a84"; C9="#ff6b7a"
        C2="#a2c49b"; C10="#b8ff47"
        C3="#e6c86e"; C11="#ffd966"
        C4="#91b4d5"; C12="#91a4ff"
        C5="#ff8cba"; C13="#ff70b3"
        C6="#56c8d0"; C14="#72e0e8"
        C7="#e3d8e0"; C15="#ffffff"
        ;;
    tokyonight)
        BG="#1a1b26"
        FG="#c0caf5"
        SEL_BG="#28344a"
        SEL_FG="#c0caf5"
        CURSOR="#7aa2f7"
        C0="#15161e"; C8="#414868"
        C1="#f7768e"; C9="#f7768e"
        C2="#9ece6a"; C10="#9ece6a"
        C3="#e0af68"; C11="#e0af68"
        C4="#7aa2f7"; C12="#7aa2f7"
        C5="#bb9af7"; C13="#bb9af7"
        C6="#7dcfff"; C14="#7dcfff"
        C7="#a9b1d6"; C15="#c0caf5"
        ;;
    catppuccin|*)
        BG="#1e1e2e"
        FG="#cdd6f4"
        SEL_BG="#45475a"
        SEL_FG="#cdd6f4"
        CURSOR="#89b4fa"
        C0="#181825"; C8="#585b70"
        C1="#f38ba8"; C9="#f38ba8"
        C2="#a6e3a1"; C10="#a6e3a1"
        C3="#f9e2af"; C11="#f9e2af"
        C4="#89b4fa"; C12="#89b4fa"
        C5="#f5c2e7"; C13="#f5c2e7"
        C6="#94e2d5"; C14="#94e2d5"
        C7="#bac2de"; C15="#a6adc8"
        ;;
esac

cat << EOF > "$AGY_CONF"
# Modern Minimalist Theme for AGY Chat
# Generated from Quickshell Theme: $THEME

# Base terminal settings
confirm_os_window_close 0
enable_audio_bell no
hide_window_decorations yes

# Layout & Margins (Clean minimalist padding)
window_padding_width 18 22
placement_strategy center

# Glassmorphism / Sleek Translucency
background_opacity 0.85
dynamic_background_opacity yes

# Cursor styling
cursor_shape beam
cursor_blink_interval 0.5

# Theme Palette ($THEME)
background $BG
foreground $FG
selection_background $SEL_BG
selection_foreground $SEL_FG
cursor $CURSOR
cursor_text_color $BG

color0 $C0
color1 $C1
color2 $C2
color3 $C3
color4 $C4
color5 $C5
color6 $C6
color7 $C7
color8 $C8
color9 $C9
color10 $C10
color11 $C11
color12 $C12
color13 $C13
color14 $C14
color15 $C15
EOF

if [ "$1" != "--generate-only" ]; then
    exec kitty --app-id=agy --config "$AGY_CONF" -e agy
fi
