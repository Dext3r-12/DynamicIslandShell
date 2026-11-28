import Quickshell
import QtQuick
import QtQuick.Layouts

import "../services"

Item {
	anchors.fill: parent
	opacity: island.mode === "themeSelect" ? 1 : 0
	enabled: island.mode === "themeSelect" ? 1 : 0

	readonly property var themesList: [
		{ name: "Catppuccin", id: "catppuccin",    palette: Colors.catppuccinMocha },
		{ name: "Gruvbox",    id: "gruvbox",       palette: Colors.gruvbox },
		{ name: "Cherry",     id: "cherryblossom", palette: Colors.cherryblossom },
		{ name: "Latte",      id: "latte",         palette: Colors.catppuccinLatte },
		{ name: "Rose-Pine",  id: "rosepine",      palette: Colors.rosepine },
		{ name: "Nord",       id: "nord",          palette: Colors.nord }
	]

	GridLayout {
		anchors.bottom: parent.bottom
		anchors.bottomMargin: 15
		anchors.horizontalCenter: parent.horizontalCenter
		rows: 2
		columns: 3
		columnSpacing: 10
		rowSpacing: 10

		Repeater {
			id: themeBoxes
			model: themesList.length
			Rectangle {
				id: themeCard
				property int themeIdx: index
				width: 130
				height: 70
				radius: 10
				color: Colors.fg

				TapHandler {
					enabled: island.mode === "themeSelect"
					onTapped: Colors.switchTheme(themesList[themeCard.themeIdx].id)
				}

				Text {
					id: themeText
					text: themesList[themeCard.themeIdx].name
					anchors.top: parent.top
					anchors.topMargin: 5
					anchors.horizontalCenter: parent.horizontalCenter
					font.pixelSize: 18
					font.family: "Jetbrains Mono"
					color: Colors.white

					RowLayout {
						spacing: 8
						anchors.horizontalCenter: parent.horizontalCenter
						anchors.top: parent.bottom
						anchors.topMargin: 10
						Repeater {
							model: [0, 2, 3, 4]
							Rectangle {
								width: 10
								height: width
								radius: width / 2
								color: themesList[themeCard.themeIdx].palette[modelData]
							}
						}
					}
				}
			}
		}
	}
}
