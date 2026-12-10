import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import QtQuick
import QtQuick.Shapes
import QtQuick.Layouts

import qs.services

Item {
	id: rootPanel
	anchors.fill: parent
	implicitWidth: 370
	implicitHeight: 200
	opacity: island.mode === "controlPanel" ? 1 : 0
	Behavior on opacity { NumberAnimation { duration: 100 } }

	Binding {
		target: System
		property: "usageToggle"
		value: island.mode === "controlPanel"
	}

	// Wi-Fi & Bluetooth async state (avoids blocking UI thread on D-Bus init)
	property bool wifiConnected: false
	property bool wifiEnabled: true
	property string wifiSubtitle: "Отключено"

	property bool btEnabled: false
	property bool btConnected: false
	property string btSubtitle: "Отключено"

	function refreshStatus() {
		wifiStatusProc.running = false
		wifiStatusProc.running = true
		btStatusProc.running = false
		btStatusProc.running = true
	}

	onOpacityChanged: {
		if (island.mode === "controlPanel") refreshStatus()
	}

	Connections {
		target: island
		function onModeChanged() {
			if (island.mode === "controlPanel") rootPanel.refreshStatus()
		}
	}

	// Battery state label
	readonly property string batteryStateText: {
		if (!Battery.battery || !Battery.battery.ready) return "(разрядка)"
		switch (Battery.battery.state) {
			case UPowerDeviceState.Charging:         return "(зарядка)"
			case UPowerDeviceState.Discharging:      return "(разрядка)"
			case UPowerDeviceState.FullyCharged:     return "(заряжен)"
			case UPowerDeviceState.PendingCharge:    return "(ожидание)"
			case UPowerDeviceState.PendingDischarge: return "(разрядка)"
			default:                                 return "(питание)"
		}
	}

	// RAM history for sparkline
	property var ramUsageGraphData: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	readonly property real totalRamGb: {
		let parsed = parseFloat(System.ramAmount)
		return (!isNaN(parsed) && parsed > 0) ? parsed : 16.0
	}

	function pushRamSample(val) {
		let arr = Array.from(ramUsageGraphData)
		arr.push(Math.max(0, Number(val) || 0))
		if (arr.length > 20) arr.shift()
		ramUsageGraphData = arr
	}

	function buildSparklinePath(data, maxVal, w, h, closeArea) {
		if (!data || data.length === 0 || w <= 0 || h <= 0) return ""
		let count = Math.min(data.length, 20)
		let stepX = count > 1 ? w / (count - 1) : 0
		let padTop = 2
		let padBottom = 2
		let usableH = Math.max(1, h - padTop - padBottom)
		let limit = maxVal > 0 ? maxVal : 100

		function toY(val) {
			let ratio = Math.max(0, Math.min(1, (Number(val) || 0) / limit))
			return (h - padBottom) - ratio * usableH
		}

		let d = "M 0 " + toY(data[0]).toFixed(1)
		for (let i = 1; i < count; i++) {
			let x = (i * stepX).toFixed(1)
			let y = toY(data[i]).toFixed(1)
			d += " L " + x + " " + y
		}
		if (closeArea) {
			d += " L " + w.toFixed(1) + " " + (h - 1).toFixed(1)
			d += " L 0 " + (h - 1).toFixed(1) + " Z"
		}
		return d
	}

	Component.onCompleted: {
		if (System.ramUsage > 0) {
			let filled = []
			for (let i = 0; i < 20; i++) filled.push(System.ramUsage)
			ramUsageGraphData = filled
		}
		refreshStatus()
	}

	Connections {
		target: System
		function onRamUsageChanged() {
			rootPanel.pushRamSample(System.ramUsage)
		}
	}

	ColumnLayout {
		anchors.fill: parent
		anchors.margins: 10
		spacing: 8

		// Row 1: Wi-Fi & Bluetooth
		RowLayout {
			Layout.fillWidth: true
			Layout.fillHeight: true
			Layout.preferredHeight: 54
			spacing: 8

			// Wi-Fi card
			Rectangle {
				Layout.fillWidth: true
				Layout.fillHeight: true
				radius: 12
				color: {
					if (rootPanel.wifiConnected) {
						return wifiHover.hovered ? Qt.lighter(Colors.fg1, 1.08) : Colors.fg1
					}
					return wifiHover.hovered ? Qt.lighter(Colors.fg, 1.1) : Colors.fg
				}
				Behavior on color { ColorAnimation { duration: 150 } }

				Rectangle {
					id: wifiBadge
					width: Math.min(40, parent.height - 14)
					height: width
					radius: width / 2
					anchors.verticalCenter: parent.verticalCenter
					anchors.left: parent.left
					anchors.leftMargin: 8
					color: rootPanel.wifiConnected ? Colors.primary : Colors.fg1
					Behavior on color { ColorAnimation { duration: 150 } }

					Text {
						anchors.centerIn: parent
						text: ""
						color: rootPanel.wifiConnected ? Colors.bg : Colors.white
						font.pixelSize: Math.round(wifiBadge.width * 0.54)
						font.family: Fonts.iconFont.name
						Behavior on color { ColorAnimation { duration: 150 } }
					}
				}

				Column {
					anchors.verticalCenter: parent.verticalCenter
					anchors.left: wifiBadge.right
					anchors.leftMargin: 10
					anchors.right: parent.right
					anchors.rightMargin: 8
					spacing: 1

					Text {
						width: parent.width
						text: "Wi-Fi"
						color: Colors.white
						font.pixelSize: 14
						font.family: "Roboto"
						font.weight: Font.DemiBold
						elide: Text.ElideRight
					}
					Text {
						width: parent.width
						text: rootPanel.wifiSubtitle
						color: Colors.subtext
						font.pixelSize: 11
						font.family: "Roboto"
						elide: Text.ElideRight
					}
				}

				HoverHandler {
					id: wifiHover
					enabled: island.mode === "controlPanel"
				}
				TapHandler {
					enabled: island.mode === "controlPanel"
					acceptedButtons: Qt.LeftButton | Qt.RightButton
					onTapped: (eventPoint, button) => {
						if (button === Qt.RightButton) {
							wifiToggleProc.command = ["nmcli", "radio", "wifi", rootPanel.wifiEnabled ? "off" : "on"]
							wifiToggleProc.running = false
							wifiToggleProc.running = true
						} else {
							island.mode = "wifi"
						}
					}
				}
			}

			// Bluetooth card
			Rectangle {
				Layout.fillWidth: true
				Layout.fillHeight: true
				radius: 12
				color: btHover.hovered ? Qt.lighter(Colors.fg, 1.12) : Colors.fg
				Behavior on color { ColorAnimation { duration: 150 } }

				Rectangle {
					id: btBadge
					width: Math.min(40, parent.height - 14)
					height: width
					radius: width / 2
					anchors.verticalCenter: parent.verticalCenter
					anchors.left: parent.left
					anchors.leftMargin: 8
					color: Colors.fg1
					Behavior on color { ColorAnimation { duration: 150 } }

					Text {
						anchors.centerIn: parent
						text: ""
						color: Colors.white
						font.pixelSize: Math.round(btBadge.width * 0.56)
						font.family: Fonts.iconFont.name
					}
				}

				Column {
					anchors.verticalCenter: parent.verticalCenter
					anchors.left: btBadge.right
					anchors.leftMargin: 10
					anchors.right: parent.right
					anchors.rightMargin: 8
					spacing: 1

					Text {
						width: parent.width
						text: "Bluetooth"
						color: Colors.white
						font.pixelSize: 14
						font.family: "Roboto"
						font.weight: Font.DemiBold
						elide: Text.ElideRight
					}
					Text {
						width: parent.width
						text: rootPanel.btSubtitle
						color: Colors.subtext
						font.pixelSize: 11
						font.family: "Roboto"
						elide: Text.ElideRight
					}
				}

				HoverHandler {
					id: btHover
					enabled: island.mode === "controlPanel"
				}
				TapHandler {
					enabled: island.mode === "controlPanel"
					acceptedButtons: Qt.LeftButton | Qt.RightButton
					onTapped: (eventPoint, button) => {
						if (button === Qt.RightButton) {
							btToggleProc.command = ["bluetoothctl", "power", rootPanel.btEnabled ? "off" : "on"]
							btToggleProc.running = false
							btToggleProc.running = true
						} else {
							island.mode = "bluetooth"
						}
					}
				}
			}
		}

		// Row 2: System stats card ("Система")
		Rectangle {
			Layout.fillWidth: true
			Layout.fillHeight: true
			Layout.preferredHeight: 66
			radius: 12
			color: systemHover.hovered ? Qt.lighter(Colors.fg, 1.1) : Colors.fg
			Behavior on color { ColorAnimation { duration: 150 } }

			Item {
				id: cpuRingContainer
				width: Math.min(48, parent.height - 14)
				height: width
				anchors.verticalCenter: parent.verticalCenter
				anchors.left: parent.left
				anchors.leftMargin: 10

				Shape {
					anchors.fill: parent
					preferredRendererType: Shape.CurveRenderer

					ShapePath {
						fillColor: "transparent"
						strokeColor: Colors.fg1
						strokeWidth: 3.5
						capStyle: ShapePath.RoundCap
						PathAngleArc {
							centerX: cpuRingContainer.width / 2
							centerY: cpuRingContainer.height / 2
							radiusX: cpuRingContainer.width / 2 - 2.5
							radiusY: cpuRingContainer.height / 2 - 2.5
							startAngle: -90
							sweepAngle: 360
						}
					}

					ShapePath {
						fillColor: "transparent"
						strokeColor: Colors.primary
						strokeWidth: 3.5
						capStyle: ShapePath.RoundCap
						PathAngleArc {
							centerX: cpuRingContainer.width / 2
							centerY: cpuRingContainer.height / 2
							radiusX: cpuRingContainer.width / 2 - 2.5
							radiusY: cpuRingContainer.height / 2 - 2.5
							startAngle: -90
							sweepAngle: Math.max(0, Math.min(360, System.cpuUsage * 3.6))
							Behavior on sweepAngle { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
						}
					}
				}

				Rectangle {
					anchors.centerIn: parent
					width: parent.width - 10
					height: width
					radius: width / 2
					color: Colors.bg

					Text {
						anchors.centerIn: parent
						text: ""
						color: Colors.white
						font.pixelSize: Math.round(parent.width * 0.56)
						font.family: Fonts.iconFont.name
					}
				}
			}

			ColumnLayout {
				anchors.verticalCenter: parent.verticalCenter
				anchors.left: cpuRingContainer.right
				anchors.leftMargin: 10
				anchors.right: parent.right
				anchors.rightMargin: 12
				spacing: 2

				Text {
					text: "Система"
					color: Colors.white
					font.pixelSize: 14
					font.family: "Roboto"
					font.weight: Font.DemiBold
				}

				RowLayout {
					Layout.fillWidth: true
					spacing: 12

					// CPU column
					ColumnLayout {
						Layout.fillWidth: true
						spacing: 1

						Text {
							text: "ЦПУ: " + System.cpuUsage + "%"
							color: Colors.white
							font.pixelSize: 12
							font.family: "Roboto"
						}

						Item {
							id: cpuGraphBox
							Layout.fillWidth: true
							Layout.minimumWidth: 0
							Layout.preferredHeight: 15
							clip: true

							Shape {
								anchors.fill: parent
								preferredRendererType: Shape.CurveRenderer

								ShapePath {
									strokeWidth: 0
									fillColor: Qt.rgba(Colors.white.r, Colors.white.g, Colors.white.b, 0.12)
									PathSvg {
										path: rootPanel.buildSparklinePath(System.cpuUsageGraphData, 100, cpuGraphBox.width, cpuGraphBox.height, true)
									}
								}
								ShapePath {
									strokeColor: Colors.white
									strokeWidth: 1.5
									capStyle: ShapePath.RoundCap
									joinStyle: ShapePath.RoundJoin
									fillColor: "transparent"
									PathSvg {
										path: rootPanel.buildSparklinePath(System.cpuUsageGraphData, 100, cpuGraphBox.width, cpuGraphBox.height, false)
									}
								}
							}
						}
					}

					// RAM column
					ColumnLayout {
						Layout.fillWidth: true
						spacing: 1

						Text {
							text: "ОЗУ: " + Number(System.ramUsage).toFixed(1) + " ГБ"
							color: Colors.white
							font.pixelSize: 12
							font.family: "Roboto"
						}

						Item {
							id: ramGraphBox
							Layout.fillWidth: true
							Layout.minimumWidth: 0
							Layout.preferredHeight: 15
							clip: true

							Shape {
								anchors.fill: parent
								preferredRendererType: Shape.CurveRenderer

								ShapePath {
									strokeWidth: 0
									fillColor: Qt.rgba(Colors.white.r, Colors.white.g, Colors.white.b, 0.12)
									PathSvg {
										path: rootPanel.buildSparklinePath(rootPanel.ramUsageGraphData, rootPanel.totalRamGb, ramGraphBox.width, ramGraphBox.height, true)
									}
								}
								ShapePath {
									strokeColor: Colors.white
									strokeWidth: 1.5
									capStyle: ShapePath.RoundCap
									joinStyle: ShapePath.RoundJoin
									fillColor: "transparent"
									PathSvg {
										path: rootPanel.buildSparklinePath(rootPanel.ramUsageGraphData, rootPanel.totalRamGb, ramGraphBox.width, ramGraphBox.height, false)
									}
								}
							}
						}
					}
				}
			}

			HoverHandler {
				id: systemHover
				enabled: island.mode === "controlPanel"
			}
			TapHandler {
				enabled: island.mode === "controlPanel"
				onTapped: island.mode = "stressMenu"
			}
		}

		// Row 3: Power actions, Settings & Battery
		RowLayout {
			id: bottomRow
			Layout.fillWidth: true
			Layout.fillHeight: true
			Layout.preferredHeight: 44
			spacing: 8

			Repeater {
				model: [
					{ icon: "", size: 20, action: "shutdown" },
					{ icon: "", size: 25, action: "reboot" },
					{ icon: "", size: 22, action: "logout" }
				]
				Rectangle {
					required property var modelData
					Layout.fillHeight: true
					Layout.preferredWidth: bottomRow.height
					radius: 12
					color: actionHover.hovered ? Colors.red : Colors.fg1
					Behavior on color { ColorAnimation { duration: 150 } }

					Text {
						anchors.centerIn: parent
						text: modelData.icon
						font.pixelSize: modelData.size
						font.family: Fonts.iconFont.name
						color: actionHover.hovered ? Colors.bg : Colors.white
						Behavior on color { ColorAnimation { duration: 150 } }
					}

					HoverHandler {
						id: actionHover
						enabled: island.mode === "controlPanel"
					}
					TapHandler {
						enabled: island.mode === "controlPanel"
						onTapped: {
							if (modelData.action === "shutdown") shutdownCommand.running = true
							else if (modelData.action === "reboot") rebootCommand.running = true
							else logoutCommand.running = true
						}
					}
				}
			}

			Item { Layout.fillWidth: true }

			// Settings button
			Rectangle {
				Layout.fillHeight: true
				Layout.preferredWidth: bottomRow.height
				radius: 12
				color: settingsHover.hovered ? Colors.primary : Colors.fg1
				Behavior on color { ColorAnimation { duration: 150 } }

				Text {
					anchors.centerIn: parent
					text: ""
					font.pixelSize: 22
					font.family: Fonts.iconFont.name
					color: settingsHover.hovered ? Colors.bg : Colors.white
					Behavior on color { ColorAnimation { duration: 150 } }
				}

				HoverHandler {
					id: settingsHover
					enabled: island.mode === "controlPanel"
				}
				TapHandler {
					enabled: island.mode === "controlPanel"
					onTapped: {
						island.mode = "idle"
						settingsMenuLoader.isOpen = false
						settingsMenuLoader.isOpen = true
					}
				}
			}

			// Battery pill
			Rectangle {
				visible: !Battery.pc
				Layout.fillHeight: true
				Layout.preferredWidth: Math.max(96, batteryContent.implicitWidth + 20)
				radius: 12
				color: batteryHover.hovered ? Qt.lighter(Colors.fg, 1.12) : Colors.fg
				Behavior on color { ColorAnimation { duration: 150 } }

				Column {
					id: batteryContent
					anchors.centerIn: parent
					spacing: 0

					Row {
						anchors.horizontalCenter: parent.horizontalCenter
						spacing: 5

						Text {
							anchors.verticalCenter: parent.verticalCenter
							text: ""
							font.pixelSize: 13
							font.family: Fonts.iconFont.name
							color: Colors.primary
						}
						Text {
							anchors.verticalCenter: parent.verticalCenter
							text: Battery.percent + "%"
							font.pixelSize: 12
							font.family: "Roboto"
							font.weight: Font.Medium
							color: Colors.white
						}
					}

					Text {
						anchors.horizontalCenter: parent.horizontalCenter
						text: rootPanel.batteryStateText
						font.pixelSize: 10
						font.family: "Roboto"
						color: Colors.subtext
					}
				}

				HoverHandler {
					id: batteryHover
					enabled: island.mode === "controlPanel"
				}
				TapHandler {
					enabled: island.mode === "controlPanel"
					onTapped: island.mode = "battery"
				}
			}
		}
	}

	Process {
		id: wifiStatusProc
		command: ["sh", "-c", "if command -v nmcli >/dev/null 2>&1; then radio=$(nmcli radio wifi 2>/dev/null); if [ \"$radio\" = \"disabled\" ]; then echo 'off|Выкл'; else ssid=$(nmcli -t -f TYPE,NAME connection show --active 2>/dev/null | awk -F: '$1==\"802-11-wireless\"{print $2; exit}'); if [ -n \"$ssid\" ]; then echo \"on|$ssid\"; else echo 'disconnected|Отключено'; fi; fi; else ssid=$(iwgetid -r 2>/dev/null); [ -n \"$ssid\" ] && echo \"on|$ssid\" || echo 'disconnected|Отключено'; fi"]
		running: false
		stdout: StdioCollector {
			onStreamFinished: {
				let line = text.trim()
				let sep = line.indexOf("|")
				if (sep === -1) return
				let state = line.slice(0, sep)
				let label = line.slice(sep + 1)
				rootPanel.wifiEnabled = state !== "off"
				rootPanel.wifiConnected = state === "on"
				rootPanel.wifiSubtitle = label || "Отключено"
			}
		}
	}

	Process {
		id: btStatusProc
		command: ["sh", "-c", "if bluetoothctl show 2>/dev/null | grep -q 'Powered: yes'; then if bluetoothctl devices Connected 2>/dev/null | grep -q '^Device '; then echo 'connected|Подключено'; else echo 'on|Включено'; fi; else echo 'off|Отключено'; fi"]
		running: false
		stdout: StdioCollector {
			onStreamFinished: {
				let line = text.trim()
				let sep = line.indexOf("|")
				if (sep === -1) return
				let state = line.slice(0, sep)
				let label = line.slice(sep + 1)
				rootPanel.btEnabled = state !== "off"
				rootPanel.btConnected = state === "connected"
				rootPanel.btSubtitle = label || "Отключено"
			}
		}
	}

	Process {
		id: wifiToggleProc
		running: false
		onRunningChanged: {
			if (!running) rootPanel.refreshStatus()
		}
	}

	Process {
		id: btToggleProc
		running: false
		onRunningChanged: {
			if (!running) rootPanel.refreshStatus()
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
}
