import Quickshell
import Quickshell.Widgets
import Quickshell.Io
import QtQuick
import QtQuick.Shapes
import QtQuick.Layouts

import "../services"


Item {
	anchors.fill: parent
	opacity: island.mode === "controlPanel" ? 1 : 0
	Behavior on opacity { NumberAnimation { duration: 100 } }
	ColumnLayout {
		id: buttonsGrid
		width: 300
        spacing: 15
		anchors {
			horizontalCenter: parent.horizontalCenter
			bottom: parent.bottom
		}


		// First row --- Wifi and Bluetooth

		RowLayout {
			Layout.alignment: Qt.AlignHCenter
			Repeater {
				model: 2
				Rectangle {
					Layout.fillWidth: true
					height: 50
					radius: 10
					color: controlPanelHoverButtons.hovered ? Colors.primary : Colors.fg
					Text {
						anchors.centerIn: parent
						text: index === 0 ? "" : ""
						color: controlPanelHoverButtons.hovered ? Colors.fg : Colors.white
						font.pixelSize: index === 0 ? 32 : 36
						font.family: Fonts.iconFont.name
						Behavior on color { ColorAnimation { duration: 150 }}
					}
					HoverHandler { id: controlPanelHoverButtons; enabled: island.mode === "controlPanel" }
					Behavior on color { ColorAnimation { duration: 150 }}
					TapHandler {
						enabled: island.mode === "controlPanel"
						onTapped: index === 0 ? island.mode = "wifi" : island.mode = "bluetooth"
					}
				}
			}
		}

		// Second row --- stress, wallpaper and palette

        Binding {
            target: System
            property: "usageToggle"
            value: island.mode === "controlPanel"
        }
		RowLayout {
			Layout.alignment: Qt.AlignHCenter
            Rectangle {
                Layout.fillWidth: true
                height: 65
                radius: 10
                color: controlPanelHoverButtons.hovered ? Qt.lighter(Colors.fg, 1.1) : Colors.fg
                Rectangle {
                    width: 50
                    height: width
                    radius: width / 2
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: 10
                    color: Colors.fg1
                    Text {
                        anchors.centerIn: parent
                        color: Colors.white
                        text: ""
                        font.pixelSize: 28
                        font.family: Fonts.iconFont.name
                        Behavior on color { ColorAnimation { duration: 150 }}
                    }
                    Shape {
                        anchors.centerIn: parent
                        layer.enabled: true
                        layer.samples: 6
                        ShapePath {
                            fillColor: "transparent"
                            strokeColor: Colors.primary
                            strokeWidth: 3
                            capStyle: ShapePath.RoundCap
                            PathAngleArc {
                                centerX: 31
                                centerY: 31
                                radiusX: 24
                                radiusY: 24
                                startAngle: -90
                                sweepAngle: System.cpuUsage * 3.6
                                Behavior on sweepAngle { NumberAnimation { duration: 150; easing.type: Easing.OutCubic }}
                            }
                        }
                        ShapePath {
                            fillColor: "transparent"
                            strokeColor: "transparent"
                            strokeWidth: 4
                            capStyle: ShapePath.RoundCap
                            PathAngleArc {
                                centerX: 31
                                centerY: 31
                                radiusX: 30
                                radiusY: 30

                                startAngle: -90
                                sweepAngle: 360
                            }
                        }
                    }
                }
                Shape {
                    id: cpuGraphShape
                    x: 80
                    y: parent.height - height - 10
                    height: 40
                    width: 200
                    ShapePath {
                        function calcY(val) {
                            let clamped = Math.max(0, Math.min(100, val || 0))
                            return cpuGraphShape.height - (clamped / 100) * cpuGraphShape.height
                        }
                        id: cpuGraph
                        capStyle: ShapePath.RoundCap
                        strokeColor: Colors.white
                        strokeWidth: 3
                        fillColor: "transparent"
                        PathSvg {
                            path: {
                                let data = System.cpuUsageGraphData
                                if (!data || data.length === 0) return ""

                                let count = Math.min(data.length, 10)
                                let stepX = count > 1 ? cpuGraphShape.width / (count - 1) : 0
                                let h = cpuGraphShape.height

                                function toY(val) {
                                    let v = Math.max(0, Math.min(100, Number(val) || 0))
                                    return h - (v / 100) * h
                                }

                                let d = "M 0 " + toY(data[0])
                                for (let i = 1; i < count; i++) {
                                    let x = i * stepX
                                    let y = toY(data[i])
                                    d += " L " + x + " " + y
                                }
                                return d
                            }
                        }
                    }
                }
                HoverHandler { id: controlPanelHoverButtons; enabled: island.mode === "controlPanel" }
                Behavior on color { ColorAnimation { duration: 150 }}
                TapHandler {
                    enabled: island.mode === "controlPanel"
                    onTapped: island.mode = "stressMenu"
                }
            }
		}
	RowLayout {
		anchors {
			bottom: parent.bottom
			left: buttonsGrid.left
			right: buttonsGrid.right
			bottomMargin: 10
		}
		spacing: 4
		Repeater {
			model: battery.charge === "computer" ? 4 : 5
			Rectangle {
				height: 55
                width: height
				radius: 10
				Layout.fillWidth: true
				color: {
					if (index === 0 || index === 1 || index === 2) { return rowHover.hovered ? Colors.red : Colors.fg } 
					else { return rowHover.hovered ? Colors.primary : Colors.fg }
				}
				Behavior on color { ColorAnimation { duration: 200 }}
				Behavior on radius { NumberAnimation { duration: 300; easing.type: Easing.OutCubic }}
				Text {
					anchors.centerIn: parent
					text: {
						switch (index) {
							case 0: return ""; break;
							case 1: return ""; break;
							case 2: return ""; break;
							case 3: return ""; break;
							case 4: return ""; break;
						}
					}
					font.pixelSize: {
						switch (index) {
							case 0: return 26; break;
							case 1: return 36; break;
							case 2: return 32; break;
							case 3: return 28; break;
							case 4: return 32; break;
						}
					}
					font.family: Fonts.iconFont.name
					color: rowHover.hovered ? Colors.fg : Colors.white
					Behavior on color { ColorAnimation { duration: 200 }}
					Behavior on font.pixelSize { NumberAnimation { duration: 400; easing.type: Easing.OutCubic; }}
				}
				HoverHandler { id: rowHover; enabled: island.mode === "controlPanel"}
				TapHandler { 
					enabled: island.mode === "controlPanel"
					onTapped: { 
						switch (index) {
							case 0: shutdownCommand.running   = true; break
							case 1: rebootCommand.running     = true; break
							case 2: logoutCommand.running     = true; break
							case 3: island.mode               = "idle";
								settingsMenuLoader.isOpen = false;
								settingsMenuLoader.isOpen = true; break
							case 4: island.mode               = "battery"; break
						}
					}
				}
			}
		}
		Process {
			id: shutdownCommand
			command: ["poweroff"]
			running: false
		}
		Process {
			id: rebootCommand
			command: ["reboot"]
			running: false
		}
		Process {
			id: logoutCommand
			command: ["sh", "-c", "hyprctl dispatch 'hl.dsp.exit()'"]
			running: false
		}
		Process {
			id: battery
			property var charge: ""
			command: ["sh", "-c", "~/.config/quickshell/scripts/battery"]
			running: island.mode === "controlPanel"
			stdout: StdioCollector { onStreamFinished: { battery.charge = text.trim()} }
		}
	}
	}

	// Third row --- power options, settings and battery
	

	// Second row 
}
