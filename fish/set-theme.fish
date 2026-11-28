#!/usr/bin/env fish

# Определение выбранной темы из аргумента
set THEME $argv[1]

# Базовая директория с папками обоев
# Поддерживаем .config/wallpapers (и .config/wallpapers как резерв)
if test -d "$HOME/.config/wallpapers"
    set WALLPAPER_BASE_DIR "$HOME/.config/wallpapers"
else if test -d "$HOME/.config/wallpapers"
    set WALLPAPER_BASE_DIR "$HOME/.config/wallpapers"
else
    set WALLPAPER_BASE_DIR "$HOME/.config/wallpapers"
end

# Файл для сохранения текущего состояния темы
set STATE_FILE "$HOME/.config/quickshell/current_theme"

# --- Валидация аргументов ---
switch $THEME
    case catppuccin mocha catppuccin-mocha latte catppuccin-latte gruvbox cherryblossom cherry-blossom tokyonight tokyo-night rosepine rose-pine nord wallpaper
        # Имя темы корректно
    case '*'
        echo "Использование: set-theme <catppuccin|latte|gruvbox|cherryblossom|tokyonight|rosepine|nord|wallpaper>"
        return 1
end

# Нормализация имени темы для папки обоев
set FOLDER_THEME "$THEME"
switch $THEME
    case mocha catppuccin-mocha
        if not test -d "$WALLPAPER_BASE_DIR/$FOLDER_THEME"
            set FOLDER_THEME "catppuccin"
        end
    case latte catppuccin-latte
        if not test -d "$WALLPAPER_BASE_DIR/$FOLDER_THEME"
            set FOLDER_THEME "latte"
        end
    case cherry-blossom
        if not test -d "$WALLPAPER_BASE_DIR/$FOLDER_THEME"
            set FOLDER_THEME "cherryblossom"
        end
    case rose-pine
        if not test -d "$WALLPAPER_BASE_DIR/$FOLDER_THEME"
            set FOLDER_THEME "rosepine"
        end
    case tokyo-night
        if not test -d "$WALLPAPER_BASE_DIR/$FOLDER_THEME"
            set FOLDER_THEME "tokyonight"
        end
end

# --- 1. Выбор случайных обоев из папки темы ---
set TARGET_DIR "$WALLPAPER_BASE_DIR/$FOLDER_THEME"

if test -d "$TARGET_DIR"
    # Ищем файлы изображений (png, jpg, jpeg, webp) и выбираем случайный
    set WALLPAPERS (find "$TARGET_DIR" -type f \( -iname "*.png" -o -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.webp" \))
    
    if test (count $WALLPAPERS) -gt 0
        set WALLPAPER (random choice $WALLPAPERS)
    else
        set WALLPAPER ""
        echo "Предупреждение: В папке $TARGET_DIR нет подходящих картинок!"
    end
else
    set WALLPAPER ""
    echo "Предупреждение: Папка $TARGET_DIR не существует!"
end

# --- 2. Настройка цветов Fish ---
switch $THEME
    case catppuccin mocha catppuccin-mocha
        # Fish Syntax Highlighting (Catppuccin Mocha)
        set -U fish_color_normal cdd6f4
        set -U fish_color_command 89b4fa
        set -U fish_color_param f5e0dc
        set -U fish_color_keyword f38ba8
        set -U fish_color_quote a6e3a1
        set -U fish_color_redirection f2cdcd
        set -U fish_color_end fab387
        set -U fish_color_error f38ba8
        set -U fish_color_comment 6c7086
        set -U fish_color_selection --background=585b70
        set -U fish_color_search_match --background=585b70
        set -U fish_color_operator f5e0dc
        set -U fish_color_escape f2cdcd

    case latte catppuccin-latte
        # Fish Syntax Highlighting (Catppuccin Latte)
        set -U fish_color_normal 4c4f69
        set -U fish_color_command 1e66f5
        set -U fish_color_param 179299
        set -U fish_color_keyword 8839ef
        set -U fish_color_quote 40a02b
        set -U fish_color_redirection ea76cb
        set -U fish_color_end fe640b
        set -U fish_color_error d20f39
        set -U fish_color_comment 9ca0b0
        set -U fish_color_selection --background=ccd0da
        set -U fish_color_search_match --background=ccd0da
        set -U fish_color_operator 1e66f5
        set -U fish_color_escape ea76cb

    case gruvbox
        # Fish Syntax Highlighting (Gruvbox Dark)
        set -U fish_color_normal ebdbb2
        set -U fish_color_command 83a598
        set -U fish_color_param d5c4a1
        set -U fish_color_keyword fb4934
        set -U fish_color_quote b8bb26
        set -U fish_color_redirection d3869b
        set -U fish_color_end fe8019
        set -U fish_color_error fb4934
        set -U fish_color_comment 928374
        set -U fish_color_selection --background=504945
        set -U fish_color_search_match --background=504945
        set -U fish_color_operator 83a598
        set -U fish_color_escape 8ec07c

    case cherryblossom cherry-blossom
        # Fish Syntax Highlighting (Cherry Blossom / Soft Sakura)
        set -U fish_color_normal e0def4
        set -U fish_color_command f6c177
        set -U fish_color_param ea9a97
        set -U fish_color_keyword eb6f92
        set -U fish_color_quote 9ccfd8
        set -U fish_color_redirection c4a7e7
        set -U fish_color_end f6c177
        set -U fish_color_error eb6f92
        set -U fish_color_comment 6e6a86
        set -U fish_color_selection --background=393552
        set -U fish_color_search_match --background=393552
        set -U fish_color_operator 9ccfd8
        set -U fish_color_escape ea9a97

    case tokyonight tokyo-night
        # Fish Syntax Highlighting (Tokyo Night)
        set -U fish_color_normal c0caf5
        set -U fish_color_command 7aa2f7
        set -U fish_color_param 9d7cd8
        set -U fish_color_keyword bb9af7
        set -U fish_color_quote 9ece6a
        set -U fish_color_redirection 7dcfff
        set -U fish_color_end ff9e64
        set -U fish_color_error f7768e
        set -U fish_color_comment 565f89
        set -U fish_color_selection --background=28344a
        set -U fish_color_search_match --background=28344a
        set -U fish_color_operator 7dcfff
        set -U fish_color_escape bb9af7

    case rosepine rose-pine
        # Fish Syntax Highlighting (Rosé Pine)
        set -U fish_color_normal e0def4
        set -U fish_color_command 9ccfd8
        set -U fish_color_param e0def4
        set -U fish_color_keyword eb6f92
        set -U fish_color_quote 31748f
        set -U fish_color_redirection c4a7e7
        set -U fish_color_end f6c177
        set -U fish_color_error eb6f92
        set -U fish_color_comment 6e6a86
        set -U fish_color_selection --background=2a283e
        set -U fish_color_search_match --background=2a283e
        set -U fish_color_operator 9ccfd8
        set -U fish_color_escape ebbcba

    case nord
        # Fish Syntax Highlighting (Nord)
        set -U fish_color_normal d8dee9
        set -U fish_color_command 88c0d0
        set -U fish_color_param 81a1c1
        set -U fish_color_keyword 81a1c1
        set -U fish_color_quote a3be8c
        set -U fish_color_redirection b48ead
        set -U fish_color_end 88c0d0
        set -U fish_color_error bf616a
        set -U fish_color_comment 4c566a
        set -U fish_color_selection --background=434c5e
        set -U fish_color_search_match --background=434c5e
        set -U fish_color_operator 8fbcbb
        set -U fish_color_escape d08770
end

# --- 3. Сохранение имени темы ---
mkdir -p (dirname $STATE_FILE)
echo "$THEME" > $STATE_FILE
if test -f "$HOME/.config/niri/scripts/launch_agy.sh"
    bash "$HOME/.config/niri/scripts/launch_agy.sh" --generate-only
end

# --- 4. Применение случайно выбранных обоев ---
if test -n "$WALLPAPER"
    echo "Устанавливаю обои: $WALLPAPER"
    
    # Для swww / awww:
    if type -q awww
        awww img "$WALLPAPER" --transition-type outer --transition-step 90
    else if type -q swww
        swww img "$WALLPAPER" --transition-type outer --transition-step 90
    end
end

echo "Тема $THEME успешно применена!"
