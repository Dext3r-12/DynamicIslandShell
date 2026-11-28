import Quickshell
import Quickshell.Io
import QtQuick

pragma Singleton

Singleton {
	id: colors

	// ========================================================
	// ЕДИНАЯ СХЕМА ИНДЕКСОВ ДЛЯ ВСЕХ МАССИВОВ (12 цветов):
	// [0]  bg      - Основной фон (Base background)
	// [1]  fg      - Поверхность / карточки / остров (Surface0)
	// [2]  fg1     - Вторичная поверхность / рамки / ховер (Surface1)
	// [3]  primary - Главный акцентный цвет (Primary accent)
	// [4]  white   - Основной текст / чистый белый оттенок (Text / White)
	// [5]  subtext - Вторичный текст / приглушённый (Subtext / Muted)
	// [6]  red     - Красный / ошибки / выключение (Red / Error)
	// [7]  green   - Зелёный / успех / заряд (Green / Success)
	// [8]  blue    - Синий / инфо (Blue / Info)
	// [9]  yellow  - Жёлтый / оранжевый / предупреждение (Yellow / Peach)
	// [10] purple  - Фиолетовый / маджента (Purple / Mauve / Magenta)
	// [11] cyan    - Бирюзовый / аква (Cyan / Teal)
	// ========================================================

	property string activeTheme: "catppuccin"

	readonly property var activePalette: {
		switch (activeTheme) {
			case "catppuccin":
			case "mocha":
			case "catppuccin-mocha":     return catppuccinMocha;
			case "latte":
			case "catppuccin-latte":     return catppuccinLatte;
			case "gruvbox":              return gruvbox;
			case "rosepine":
			case "rose-pine":            return rosepine;
			case "cherryblossom":
			case "cherry-blossom":       return cherryblossom;
			case "tokyonight":
			case "tokyo-night":          return tokyonight;
			case "nord":                 return nord;
			default:                     return catppuccinMocha;
		}
	}

	// Семантические свойства (автоматически берут нужный цвет по единому индексу)
	property color bg:      activePalette[0]
	property color fg:      activePalette[1]
	property color fg1:     activePalette[2]
	property color primary: activePalette[3]
	property color white:   activePalette[4]
	property color subtext: activePalette[5]
	property color red:     activePalette[6]
	property color green:   activePalette[7]
	property color blue:    activePalette[8]
	property color yellow:  activePalette[9]
	property color purple:  activePalette[10]
	property color cyan:    activePalette[11]

	// Псевдоним для обратной совместимости
	property var catppuccin: catppuccinMocha

	// --------------------------------------------------------
	// Палитры тем
	// --------------------------------------------------------

	// 1. Catppuccin Mocha (Тёмная)
	property var catppuccinMocha: [
		"#1e1e2e", // [0]  bg (Base)
		"#28283d", // [1]  fg (Mantle/Surface blend)
		"#3b3c54", // [2]  fg1 (Surface1)
		"#89b4fa", // [3]  primary (Blue accent)
		"#cdd6f4", // [4]  white (Чистый белый оттенок текста)
		"#a6adc8", // [5]  subtext (Subtext0)
		"#f38ba8", // [6]  red
		"#a6e3a1", // [7]  green
		"#89b4fa", // [8]  blue
		"#fab387", // [9]  yellow (Peach)
		"#cba6f7", // [10] purple (Mauve)
		"#94e2d5"  // [11] cyan (Teal)
	]

	// 2. Catppuccin Latte (Светлая)
	property var catppuccinLatte: [
		"#eff1f5", // [0]  bg (Base)
		"#ccd0da", // [1]  fg (Surface0)
		"#bcc0cc", // [2]  fg1 (Surface1)
		"#8839ef", // [3]  primary (Blue accent)
		"#4c4f69", // [4]  white (Белый оттенок текста/иконок)
		"#6c6f85", // [5]  subtext (Subtext0)
		"#d20f39", // [6]  red
		"#40a02b", // [7]  green
		"#1e66f5", // [8]  blue
		"#fe640b", // [9]  yellow (Peach)
		"#8839ef", // [10] purple (Mauve)
		"#179299"  // [11] cyan (Teal)
	]

	// 3. Gruvbox Dark
	property var gruvbox: [
		"#282828", // [0]  bg (bg0)
		"#3c3836", // [1]  fg (bg1)
		"#504945", // [2]  fg1 (bg2)
		"#d5c4a1", // [3]  primary (Yellow/Gold accent)
		"#fbf1c7", // [4]  white (Чистый светлый белый оттенок Gruvbox fg0)
		"#a89984", // [5]  subtext (fg4)
		"#fb4934", // [6]  red
		"#b8bb26", // [7]  green
		"#83a598", // [8]  blue
		"#fe8019", // [9]  yellow (Orange)
		"#d3869b", // [10] purple
		"#8ec07c"  // [11] cyan (Aqua)
	]

	// 4. Rosé Pine
	property var rosepine: [
		"#191724", // [0]  bg (Base)
		"#1f1d2e", // [1]  fg (Surface)
		"#26233a", // [2]  fg1 (Overlay)
		"#ebbcba", // [3]  primary (Rose accent)
		"#faf4ed", // [4]  white (Светлый белый оттенок текста)
		"#908caa", // [5]  subtext (Subtle)
		"#eb6f92", // [6]  red (Love)
		"#31748f", // [7]  green (Pine)
		"#9ccfd8", // [8]  blue (Foam)
		"#f6c177", // [9]  yellow (Gold)
		"#c4a7e7", // [10] purple (Iris)
		"#56949f"  // [11] cyan (High foam)
	]

	// 5. Cherry Blossom
	property var cherryblossom: [
		"#1d1a1f", // [0]  bg (Dark Sakura Base)
		"#262229", // [1]  fg (Surface0)
		"#3b343d", // [2]  fg1 (Surface1)
		"#ff8cba", // [3]  primary (Sakura Pink accent)
		"#fff4f8", // [4]  white (Чистый бело-сакуровый оттенок)
		"#bdaec0", // [5]  subtext
		"#e86a84", // [6]  red
		"#a2c49b", // [7]  green (Matcha)
		"#91b4d5", // [8]  blue (Sky)
		"#f5c386", // [9]  yellow (Peach)
		"#d4a5d9", // [10] purple (Plum)
		"#98d1d0"  // [11] cyan (Mint)
	]

	// 6. Tokyo Night
	property var tokyonight: [
		"#1a1b26", // [0]  bg (Base)
		"#24283b", // [1]  fg (Surface)
		"#343b58", // [2]  fg1 (Overlay)
		"#7aa2f7", // [3]  primary (Tokyo Blue accent)
		"#ffffff", // [4]  white (Чистый белый оттенок текста)
		"#9aa5ce", // [5]  subtext
		"#f7768e", // [6]  red
		"#9ece6a", // [7]  green
		"#7aa2f7", // [8]  blue
		"#e0af68", // [9]  yellow
		"#bb9af7", // [10] purple
		"#7dcfff"  // [11] cyan
	]

	// 7. Nord
	property var nord: [
		"#2e3440", // [0]  bg (nord0)
		"#3b4252", // [1]  fg (nord1)
		"#434c5e", // [2]  fg1 (nord2)
		"#88c0d0", // [3]  primary (nord8 Frost accent)
		"#eceff4", // [4]  white (Белый Snow Storm оттенок)
		"#d8dee9", // [5]  subtext (nord4)
		"#bf616a", // [6]  red (nord11)
		"#a3be8c", // [7]  green (nord14)
		"#81a1c1", // [8]  blue (nord9)
		"#ebcb8b", // [9]  yellow (nord13)
		"#b48ead", // [10] purple (nord15)
		"#8fbcbb"  // [11] cyan (nord7)
	]

	// --------------------------------------------------------
	// Переключение темы
	// --------------------------------------------------------

	Process {
		id: applyTheme
		command: ["sh", "-c", "~/.config/fish/set-theme.fish " + activeTheme]
		running: false
	}

	function switchTheme(theme) {
		activeTheme = theme
		applyTheme.running = false
		applyTheme.running = true
	}

	// Чтение сохранённой темы при старте Quickshell
	Process {
		id: themeReader
		running: true
		command: ["sh", "-c", "cat ~/.config/quickshell/current_theme 2>/dev/null || echo catppuccin"]
		stdout: StdioCollector { 
			onStreamFinished: {
				let saved = text.trim()
				if (saved.length > 0) {
					colors.activeTheme = saved
				}
			}
		}
	}
}
