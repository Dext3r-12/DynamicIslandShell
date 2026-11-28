import Quickshell
import QtQuick
import "../services"
Text {
	id: clocks
	anchors.top: parent.top
	anchors.topMargin: island.mode === "hovered" ? 0 : 7 
	anchors.horizontalCenter: parent.horizontalCenter
	text: Qt.formatDateTime(Time.currentTime, "hh:mm")
	font.pixelSize: island.mode === "hovered" ? 40 : 14
	font.family: "Jetbrains Mono"
	color: Colors.white
	opacity: island.mode === "idle" ? 1 : (island.mode === "hovered" ? 1 : 0)	
	Behavior on font.pixelSize { NumberAnimation {duration: 80} }
	Behavior on opacity { NumberAnimation { duration: 100} }
	Behavior on font.pixelSize { NumberAnimation {duration: 450; easing.type: Easing.OutBack } }
	Behavior on anchors.topMargin { NumberAnimation {duration: 80} }
}

