import Quickshell
import Quickshell.Io
import QtQuick

import "../../services"




Item {
	readonly property var themesList: [
		{ name: "Catppuccin", id: "catppuccin",    palette: Colors.catppuccinMocha },
		{ name: "Gruvbox",    id: "gruvbox",       palette: Colors.gruvbox },
		{ name: "Cherry",     id: "cherryblossom", palette: Colors.cherryblossom },
		{ name: "Latte",      id: "latte",         palette: Colors.catppuccinLatte },
		{ name: "Rose-Pine",  id: "rosepine",      palette: Colors.rosepine },
		{ name: "Nord",       id: "nord",          palette: Colors.nord }
	]
	anchors.fill: parent
	Grid {
		anchors.top: parent.top
		anchors.horizontalCenter: parent.horizontalCenter
		anchors.topMargin: 20
		rows: 3
		columns: 2
		spacing: 10
		Repeater {
			model: 6
			Rectangle {
				id: container
				property int indx: index
				width: 270
				height: 50
				radius: 10
				color: colorContainerHover.hovered ? Qt.lighter(themesList[index].palette[1], 1.15) : Qt.lighter(themesList[index].palette[1], 1.05)
				border.width: 2
				border.color: themesList[index].palette === Colors.activePalette ? themesList[index].palette[3] : themesList[index].palette[2]
				HoverHandler { id: colorContainerHover }
				Behavior on color { ColorAnimation { duration: 100 }}
				transform: Scale {
					id: extrution
					origin.x: width / 2
					origin.y: height / 2
					xScale: colorContainerHover.hovered ? 1.07 : 1.0 
					yScale: colorContainerHover.hovered ? 1.07 : 1.0 
					Behavior on xScale { NumberAnimation { duration: 300; easing.type: Easing.OutBack }}
					Behavior on yScale { NumberAnimation { duration: 300; easing.type: Easing.OutBack }}
				}
				Text {
					anchors {
						horizontalCenter: parent.horizontalCenter
						top: parent.top
						topMargin: 5
					}
					text: themesList[index].name
					color: themesList[index].palette[4]
					font.family: "Junicode"
					font.pixelSize: 18
				}
				Row {
					anchors.horizontalCenter: parent.horizontalCenter
					anchors.bottom: parent.bottom
					anchors.bottomMargin: 10
					spacing: 10
					Repeater {
						model: 12
						Rectangle {
							width: 10
							height: 10
							radius: 5
							color: themesList[container.indx].palette[index]
						}
					}
				}
				TapHandler {
					enabled: true
					onTapped: {
						Colors.switchTheme(themesList[container.indx].id)
					}				
				}
			}
		}
	}
}
