import Quickshell
import Quickshell.Io
import Quickshell.Networking
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

import qs.services

Item {
	id: wifiRoot
	anchors.fill: parent
	implicitWidth: 380
	implicitHeight: 440
	enabled: island.mode === "wifi"
	opacity: island.mode === "wifi" ? 1 : 0
	Behavior on opacity { NumberAnimation { duration: 100 } }

	readonly property var wifiDevice: {
		const devs = Networking.devices.values
		for (let i = 0; i < devs.length; i++) {
			if (devs[i] && devs[i].type === DeviceType.Wifi) return devs[i]
		}
		return null
	}

	readonly property bool wifiAvailable: wifiDevice !== null
	readonly property bool wifiEnabled: Networking.wifiEnabled
	readonly property bool wifiHwEnabled: Networking.wifiHardwareEnabled
	readonly property bool isScanning: wifiDevice ? wifiDevice.scannerEnabled : false

	property var promptNetwork: null
	property string promptError: ""
	property bool showPassword: false
	readonly property bool passwordPromptOpen: promptNetwork !== null

	function pluralizeNetworks(n) {
		const mod100 = n % 100
		const mod10 = n % 10
		if (mod100 >= 11 && mod100 <= 14) return n + " сетей"
		if (mod10 === 1) return n + " сеть"
		if (mod10 >= 2 && mod10 <= 4) return n + " сети"
		return n + " сетей"
	}

	function signalPercent(net) {
		if (!net) return 0
		const raw = Number(net.signalStrength)
		if (isNaN(raw)) return 0
		const pct = raw <= 1.0 ? Math.round(raw * 100) : Math.round(raw)
		return Math.max(0, Math.min(100, pct))
	}

	function signalGlyph(pct) {
		if (pct >= 75) return String.fromCodePoint(0xf0928)
		if (pct >= 50) return String.fromCodePoint(0xf0925)
		if (pct >= 25) return String.fromCodePoint(0xf0922)
		return String.fromCodePoint(0xf091f)
	}

	function isSecured(net) {
		if (!net) return false
		return net.security !== WifiSecurityType.Open && net.security !== WifiSecurityType.Owe
	}

	function securityLabel(net) {
		if (!net) return ""
		switch (net.security) {
			case WifiSecurityType.Open:         return "Открытая"
			case WifiSecurityType.Owe:          return "OWE"
			case WifiSecurityType.WpaPsk:       return "WPA"
			case WifiSecurityType.Wpa2Psk:      return "WPA2"
			case WifiSecurityType.Sae:          return "WPA3"
			case WifiSecurityType.WpaEap:       return "WPA-EAP"
			case WifiSecurityType.Wpa2Eap:      return "WPA2-EAP"
			case WifiSecurityType.Wpa3SuiteB192:return "WPA3-EAP"
			case WifiSecurityType.StaticWep:
			case WifiSecurityType.DynamicWep:   return "WEP"
			case WifiSecurityType.Leap:         return "LEAP"
			default:                            return "Защищённая"
		}
	}

	readonly property string subtitleText: {
		if (!wifiAvailable) return "Адаптер не найден"
		if (!wifiHwEnabled) return "Отключён аппаратно"
		if (!wifiEnabled) return "Выкл."
		return "Вкл. • " + pluralizeNetworks(connectedNetworks.length + availableNetworks.length)
	}

	readonly property var networkGroups: {
		const raw = wifiDevice ? wifiDevice.networks.values : []
		const bySsid = {}

		for (let i = 0; i < raw.length; i++) {
			const net = raw[i]
			if (!net || !net.name) continue
			const ssid = net.name.trim()
			if (ssid === "") continue

			// Access reactive properties so QML tracks changes
			const isConn = net.connected
			const st = net.state
			const isKnown = net.known
			const sig = signalPercent(net)

			const existing = bySsid[ssid]
			if (!existing) {
				bySsid[ssid] = net
			} else {
				const exConn = existing.connected || existing.state === ConnectionState.Connected
				const curConn = isConn || st === ConnectionState.Connected
				if (curConn && !exConn) {
					bySsid[ssid] = net
				} else if (curConn === exConn) {
					if (isKnown && !existing.known) bySsid[ssid] = net
					else if (isKnown === existing.known && sig > signalPercent(existing)) bySsid[ssid] = net
				}
			}
		}

		const connected = []
		const available = []
		const keys = Object.keys(bySsid)

		for (let j = 0; j < keys.length; j++) {
			const net = bySsid[keys[j]]
			if (net.connected || net.state === ConnectionState.Connected || net.state === ConnectionState.Disconnecting) {
				connected.push(net)
			} else {
				available.push(net)
			}
		}

		connected.sort((a, b) => a.name.localeCompare(b.name))
		available.sort((a, b) => {
			const aBusy = (a.state === ConnectionState.Connecting || a.stateChanging) ? 1 : 0
			const bBusy = (b.state === ConnectionState.Connecting || b.stateChanging) ? 1 : 0
			if (aBusy !== bBusy) return bBusy - aBusy

			const aKnown = a.known ? 1 : 0
			const bKnown = b.known ? 1 : 0
			if (aKnown !== bKnown) return bKnown - aKnown

			const sigDiff = signalPercent(b) - signalPercent(a)
			if (sigDiff !== 0) return sigDiff

			return a.name.localeCompare(b.name)
		})

		return { connected: connected, available: available }
	}

	readonly property var connectedNetworks: networkGroups.connected
	readonly property var availableNetworks: networkGroups.available

	function togglePower() {
		if (!wifiHwEnabled) return
		if (Networking.wifiEnabled && wifiDevice && wifiDevice.scannerEnabled) {
			wifiDevice.scannerEnabled = false
			scanTimeout.stop()
		}
		if (Networking.wifiEnabled) closePasswordPrompt()
		Networking.wifiEnabled = !Networking.wifiEnabled
	}

	function toggleScan() {
		if (!wifiDevice || !wifiEnabled) return
		if (wifiDevice.scannerEnabled) {
			wifiDevice.scannerEnabled = false
			scanTimeout.stop()
		} else {
			wifiDevice.scannerEnabled = true
			rescanProc.running = false
			rescanProc.running = true
			scanTimeout.restart()
		}
	}

	function openPasswordPrompt(net, errMsg) {
		promptNetwork = net
		promptError = errMsg || ""
		showPassword = false
		passwordInput.text = ""
		passwordInput.forceActiveFocus()
	}

	function closePasswordPrompt() {
		promptNetwork = null
		promptError = ""
		passwordInput.text = ""
	}

	function submitPassword() {
		if (!promptNetwork) return
		const psk = passwordInput.text
		if (psk.length === 0) {
			promptError = "Введите пароль"
			return
		}
		const targetNet = promptNetwork
		closePasswordPrompt()
		targetNet.connectWithPsk(psk)
	}

	function openSettings() {
		wifiSettingsProc.running = false
		wifiSettingsProc.running = true
		island.mode = "idle"
	}

	Connections {
		target: island
		function onModeChanged() {
			if (island.mode !== "wifi") {
				wifiRoot.closePasswordPrompt()
				if (wifiRoot.wifiDevice && wifiRoot.wifiDevice.scannerEnabled) {
					wifiRoot.wifiDevice.scannerEnabled = false
					scanTimeout.stop()
				}
			}
		}
	}

	Component.onDestruction: {
		if (wifiDevice && wifiDevice.scannerEnabled) wifiDevice.scannerEnabled = false
	}

	Timer {
		id: scanTimeout
		interval: 15000
		repeat: false
		onTriggered: {
			if (wifiRoot.wifiDevice && wifiRoot.wifiDevice.scannerEnabled) {
				wifiRoot.wifiDevice.scannerEnabled = false
			}
		}
	}

	Process {
		id: rescanProc
		command: ["nmcli", "device", "wifi", "rescan"]
		running: false
	}

	Process {
		id: wifiSettingsProc
		command: ["sh", "-c", "command -v nm-connection-editor >/dev/null 2>&1 && exec nm-connection-editor || exec kitty -e nmtui"]
		running: false
	}

	ColumnLayout {
		anchors.fill: parent
		spacing: 0

		// Header
		Item {
			Layout.fillWidth: true
			Layout.preferredHeight: 68

			RowLayout {
				anchors.fill: parent
				anchors.leftMargin: 16
				anchors.rightMargin: 16
				spacing: 12

				// Circular Wi-Fi badge
				Rectangle {
					id: wifiHeaderBadge
					width: 40
					height: 40
					radius: 20
					color: wifiRoot.wifiEnabled ? Colors.primary : Colors.fg1
					Behavior on color { ColorAnimation { duration: 180 } }

					Text {
						anchors.centerIn: parent
						text: ""
						font.family: Fonts.iconFont.name
						font.pixelSize: 20
						color: wifiRoot.wifiEnabled ? Colors.bg : Colors.white
						Behavior on color { ColorAnimation { duration: 180 } }
					}

					TapHandler {
						enabled: wifiRoot.enabled
						onTapped: island.mode = "controlPanel"
					}
				}

				// Title & subtitle
				Column {
					Layout.fillWidth: true
					spacing: 1

					Text {
						width: parent.width
						text: "Wi-Fi"
						color: Colors.white
						font.family: "Roboto"
						font.pixelSize: 16
						font.weight: Font.DemiBold
						elide: Text.ElideRight
					}

					Text {
						width: parent.width
						text: wifiRoot.subtitleText
						color: Colors.subtext
						font.family: "Roboto"
						font.pixelSize: 12
						elide: Text.ElideRight
					}
				}

				// Power toggle switch
				Rectangle {
					id: wifiToggleTrack
					width: 46
					height: 26
					radius: 13
					opacity: (wifiRoot.wifiAvailable && wifiRoot.wifiHwEnabled) ? 1.0 : 0.45
					color: wifiRoot.wifiEnabled ? Colors.primary : Colors.fg1
					Behavior on color { ColorAnimation { duration: 200; easing.type: Easing.OutCubic } }

					Rectangle {
						width: 20
						height: 20
						radius: 10
						anchors.verticalCenter: parent.verticalCenter
						x: wifiRoot.wifiEnabled ? parent.width - width - 3 : 3
						color: wifiRoot.wifiEnabled ? Colors.bg : Colors.subtext
						Behavior on x { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
						Behavior on color { ColorAnimation { duration: 200 } }
					}

					TapHandler {
						enabled: wifiRoot.enabled && wifiRoot.wifiAvailable && wifiRoot.wifiHwEnabled
						onTapped: wifiRoot.togglePower()
					}
				}

				// Header settings gear button
				Rectangle {
					width: 30
					height: 30
					radius: 8
					color: headerGearHover.hovered ? Colors.fg1 : "transparent"
					Behavior on color { ColorAnimation { duration: 150 } }

					Text {
						anchors.centerIn: parent
						text: ""
						font.family: Fonts.iconFont.name
						font.pixelSize: 18
						color: headerGearHover.hovered ? Colors.white : Colors.subtext
						Behavior on color { ColorAnimation { duration: 150 } }
					}

					HoverHandler {
						id: headerGearHover
						enabled: wifiRoot.enabled
					}
					TapHandler {
						enabled: wifiRoot.enabled
						onTapped: wifiRoot.openSettings()
					}
				}
			}
		}

		// Top divider
		Rectangle {
			Layout.fillWidth: true
			Layout.preferredHeight: 1
			color: Qt.rgba(Colors.fg1.r, Colors.fg1.g, Colors.fg1.b, 0.85)
		}

		// Inline password prompt card (shown when connecting to a secured network)
		Rectangle {
			id: passwordCard
			visible: wifiRoot.passwordPromptOpen && wifiRoot.wifiEnabled
			Layout.fillWidth: true
			Layout.margins: 10
			Layout.bottomMargin: 2
			Layout.preferredHeight: passwordCol.implicitHeight + 20
			radius: 12
			color: Colors.fg
			border.width: 1
			border.color: Colors.fg1

			ColumnLayout {
				id: passwordCol
				anchors.fill: parent
				anchors.margins: 10
				spacing: 8

				RowLayout {
					Layout.fillWidth: true
					spacing: 6

					Text {
						text: String.fromCodePoint(0xf033e)
						font.family: "MesloLGS Nerd Font Propo"
						font.pixelSize: 15
						color: Colors.primary
					}

					Text {
						Layout.fillWidth: true
						text: wifiRoot.promptNetwork ? wifiRoot.promptNetwork.name : ""
						color: Colors.white
						font.family: "Roboto"
						font.pixelSize: 13
						font.weight: Font.DemiBold
						elide: Text.ElideRight
					}
				}

				// Password input box
				Rectangle {
					Layout.fillWidth: true
					Layout.preferredHeight: 34
					radius: 8
					color: Colors.bg
					border.width: 1
					border.color: passwordInput.activeFocus ? Colors.primary : Colors.fg1
					Behavior on border.color { ColorAnimation { duration: 150 } }

					RowLayout {
						anchors.fill: parent
						anchors.leftMargin: 10
						anchors.rightMargin: 6
						spacing: 4

						TextInput {
							id: passwordInput
							Layout.fillWidth: true
							color: Colors.white
							font.family: "Roboto"
							font.pixelSize: 13
							echoMode: wifiRoot.showPassword ? TextInput.Normal : TextInput.Password
							clip: true
							selectByMouse: true
							onTextChanged: {
								if (wifiRoot.promptError !== "") wifiRoot.promptError = ""
							}
							Keys.onReturnPressed: wifiRoot.submitPassword()
							Keys.onEnterPressed: wifiRoot.submitPassword()
							Keys.onEscapePressed: wifiRoot.closePasswordPrompt()

							Text {
								anchors.verticalCenter: parent.verticalCenter
								visible: passwordInput.text.length === 0
								text: "Пароль сети..."
								color: Colors.subtext
								font.family: "Roboto"
								font.pixelSize: 13
							}
						}

						Rectangle {
							Layout.preferredWidth: 26
							Layout.preferredHeight: 26
							radius: 6
							color: eyeHover.hovered ? Colors.fg1 : "transparent"

							Text {
								anchors.centerIn: parent
								text: wifiRoot.showPassword ? String.fromCodePoint(0xf0209) : String.fromCodePoint(0xf0208)
								font.family: "MesloLGS Nerd Font Propo"
								font.pixelSize: 15
								color: eyeHover.hovered ? Colors.white : Colors.subtext
							}

							HoverHandler { id: eyeHover }
							TapHandler {
								onTapped: wifiRoot.showPassword = !wifiRoot.showPassword
							}
						}
					}
				}

				Text {
					visible: wifiRoot.promptError !== ""
					Layout.fillWidth: true
					text: wifiRoot.promptError
					color: Colors.red
					font.family: "Roboto"
					font.pixelSize: 12
				}

				RowLayout {
					Layout.fillWidth: true
					spacing: 8

					Item { Layout.fillWidth: true }

					Rectangle {
						Layout.preferredHeight: 28
						Layout.preferredWidth: cancelLabel.implicitWidth + 20
						radius: 8
						color: cancelHover.hovered ? Colors.fg1 : "transparent"
						border.width: 1
						border.color: Colors.fg1

						Text {
							id: cancelLabel
							anchors.centerIn: parent
							text: "Отмена"
							color: Colors.subtext
							font.family: "Roboto"
							font.pixelSize: 12
							font.weight: Font.Medium
						}

						HoverHandler { id: cancelHover }
						TapHandler { onTapped: wifiRoot.closePasswordPrompt() }
					}

					Rectangle {
						Layout.preferredHeight: 28
						Layout.preferredWidth: connectLabel.implicitWidth + 22
						radius: 8
						color: connectHover.hovered ? Qt.lighter(Colors.primary, 1.08) : Colors.primary

						Text {
							id: connectLabel
							anchors.centerIn: parent
							text: "Подключиться"
							color: Colors.bg
							font.family: "Roboto"
							font.pixelSize: 12
							font.weight: Font.DemiBold
						}

						HoverHandler { id: connectHover }
						TapHandler { onTapped: wifiRoot.submitPassword() }
					}
				}
			}
		}

		// Body (network lists or empty/disabled state)
		Item {
			Layout.fillWidth: true
			Layout.fillHeight: true
			clip: true

			// Disabled or empty state
			Column {
				anchors.centerIn: parent
				width: parent.width - 48
				spacing: 8
				visible: !wifiRoot.wifiEnabled || (wifiRoot.connectedNetworks.length === 0 && wifiRoot.availableNetworks.length === 0)

				Text {
					anchors.horizontalCenter: parent.horizontalCenter
					text: wifiRoot.wifiEnabled ? String.fromCodePoint(0xf05a9) : String.fromCodePoint(0xf05aa)
					font.family: "MesloLGS Nerd Font Propo"
					font.pixelSize: 34
					color: Colors.fg1
				}

				Text {
					anchors.horizontalCenter: parent.horizontalCenter
					text: {
						if (!wifiRoot.wifiAvailable) return "Wi-Fi адаптер не найден"
						if (!wifiRoot.wifiHwEnabled) return "Wi-Fi отключён аппаратно"
						if (!wifiRoot.wifiEnabled) return "Wi-Fi выключен"
						if (wifiRoot.isScanning) return "Поиск сетей..."
						return "Сети не найдены"
					}
					color: Colors.white
					font.family: "Roboto"
					font.pixelSize: 14
					font.weight: Font.Medium
					horizontalAlignment: Text.AlignHCenter
				}

				Text {
					anchors.horizontalCenter: parent.horizontalCenter
					width: parent.width
					wrapMode: Text.WordWrap
					horizontalAlignment: Text.AlignHCenter
					text: {
						if (!wifiRoot.wifiAvailable) return "Проверьте наличие беспроводного интерфейса"
						if (!wifiRoot.wifiHwEnabled) return "Проверьте переключатель или состояние rfkill"
						if (!wifiRoot.wifiEnabled) return "Включите переключатель выше для поиска сетей"
						if (wifiRoot.isScanning) return "Сканирование доступных точек доступа"
						return "Нажмите «Искать сети» для обновления списка"
					}
					color: Colors.subtext
					font.family: "Roboto"
					font.pixelSize: 12
				}
			}

			// Scrollable network lists
			Flickable {
				id: networksFlick
				anchors.fill: parent
				visible: wifiRoot.wifiEnabled && (wifiRoot.connectedNetworks.length > 0 || wifiRoot.availableNetworks.length > 0)
				contentWidth: width
				contentHeight: networksColumn.implicitHeight + 20
				boundsBehavior: Flickable.StopAtBounds
				clip: true

				ScrollBar.vertical: ScrollBar {
					policy: ScrollBar.AsNeeded
					width: 4
					contentItem: Rectangle {
						implicitWidth: 4
						radius: 2
						color: Colors.fg1
					}
					background: Item {}
				}

				Column {
					id: networksColumn
					x: 10
					y: 10
					width: parent.width - 20
					spacing: 2

					// Connected section header
					Text {
						visible: wifiRoot.connectedNetworks.length > 0
						width: parent.width
						leftPadding: 8
						topPadding: 2
						bottomPadding: 4
						text: "ПОДКЛЮЧЕННЫЕ"
						color: Colors.subtext
						font.family: "Roboto"
						font.pixelSize: 11
						font.weight: Font.DemiBold
						font.letterSpacing: 1
					}

					Repeater {
						model: wifiRoot.wifiEnabled ? wifiRoot.connectedNetworks : []
						delegate: NetworkRow {
							isConnectedSection: true
						}
					}

					// Mid divider between Connected and Available
					Item {
						visible: wifiRoot.connectedNetworks.length > 0 && wifiRoot.availableNetworks.length > 0
						width: parent.width
						height: 14

						Rectangle {
							anchors.verticalCenter: parent.verticalCenter
							anchors.left: parent.left
							anchors.right: parent.right
							anchors.leftMargin: 6
							anchors.rightMargin: 6
							height: 1
							color: Qt.rgba(Colors.fg1.r, Colors.fg1.g, Colors.fg1.b, 0.8)
						}
					}

					// Available section header
					Text {
						visible: wifiRoot.availableNetworks.length > 0
						width: parent.width
						leftPadding: 8
						topPadding: 2
						bottomPadding: 4
						text: "ДОСТУПНЫЕ СЕТИ"
						color: Colors.subtext
						font.family: "Roboto"
						font.pixelSize: 11
						font.weight: Font.DemiBold
						font.letterSpacing: 1
					}

					Repeater {
						model: wifiRoot.wifiEnabled ? wifiRoot.availableNetworks : []
						delegate: NetworkRow {
							isConnectedSection: false
						}
					}
				}
			}
		}

		// Bottom divider
		Rectangle {
			Layout.fillWidth: true
			Layout.preferredHeight: 1
			color: Qt.rgba(Colors.fg1.r, Colors.fg1.g, Colors.fg1.b, 0.85)
		}

		// Footer
		Item {
			Layout.fillWidth: true
			Layout.preferredHeight: 50

			RowLayout {
				anchors.fill: parent
				anchors.leftMargin: 12
				anchors.rightMargin: 14
				spacing: 8

				// "Настройки Wi-Fi" button
				Rectangle {
					Layout.preferredHeight: 32
					Layout.preferredWidth: settingsRow.implicitWidth + 16
					radius: 8
					color: settingsFooterHover.hovered ? Colors.fg : "transparent"
					Behavior on color { ColorAnimation { duration: 150 } }

					Row {
						id: settingsRow
						anchors.centerIn: parent
						spacing: 7

						Text {
							anchors.verticalCenter: parent.verticalCenter
							text: ""
							font.family: Fonts.iconFont.name
							font.pixelSize: 16
							color: settingsFooterHover.hovered ? Colors.white : Colors.subtext
							Behavior on color { ColorAnimation { duration: 150 } }
						}

						Text {
							anchors.verticalCenter: parent.verticalCenter
							text: "Настройки Wi-Fi"
							font.family: "Roboto"
							font.pixelSize: 12
							font.weight: Font.Medium
							color: settingsFooterHover.hovered ? Colors.white : Colors.subtext
							Behavior on color { ColorAnimation { duration: 150 } }
						}
					}

					HoverHandler {
						id: settingsFooterHover
						enabled: wifiRoot.enabled
					}
					TapHandler {
						enabled: wifiRoot.enabled
						onTapped: wifiRoot.openSettings()
					}
				}

				Item { Layout.fillWidth: true }

				// "Искать сети" button
				Rectangle {
					Layout.preferredHeight: 30
					Layout.preferredWidth: scanBtnLabel.implicitWidth + 22
					radius: 8
					opacity: wifiRoot.wifiEnabled ? 1.0 : 0.4
					color: {
						if (!wifiRoot.wifiEnabled) return "transparent"
						if (wifiRoot.isScanning) {
							return scanHover.hovered ? Qt.rgba(Colors.primary.r, Colors.primary.g, Colors.primary.b, 0.24) : Qt.rgba(Colors.primary.r, Colors.primary.g, Colors.primary.b, 0.14)
						}
						return scanHover.hovered ? Colors.fg1 : Colors.fg
					}
					border.width: 1
					border.color: wifiRoot.isScanning ? Colors.primary : Colors.fg1
					Behavior on color { ColorAnimation { duration: 150 } }
					Behavior on border.color { ColorAnimation { duration: 150 } }

					Text {
						id: scanBtnLabel
						anchors.centerIn: parent
						text: wifiRoot.isScanning ? "Поиск..." : "Искать сети"
						color: wifiRoot.isScanning ? Colors.primary : Colors.white
						font.family: "Roboto"
						font.pixelSize: 12
						font.weight: Font.Medium
					}

					HoverHandler {
						id: scanHover
						enabled: wifiRoot.enabled && wifiRoot.wifiEnabled
					}
					TapHandler {
						enabled: wifiRoot.enabled && wifiRoot.wifiEnabled
						onTapped: wifiRoot.toggleScan()
					}
				}
			}
		}
	}

	component NetworkRow: Rectangle {
		id: rowRoot
		required property var modelData
		property bool isConnectedSection: false

		readonly property int sigPct: wifiRoot.signalPercent(modelData)
		readonly property bool secured: wifiRoot.isSecured(modelData)
		readonly property bool isConnecting: modelData ? modelData.state === ConnectionState.Connecting : false
		readonly property bool isDisconnecting: modelData ? modelData.state === ConnectionState.Disconnecting : false
		readonly property bool isKnown: modelData ? modelData.known : false

		width: networksColumn.width
		height: 48
		radius: 10
		color: rowHover.hovered ? Colors.fg : "transparent"
		Behavior on color { ColorAnimation { duration: 120 } }

		Connections {
			target: rowRoot.modelData
			function onConnectionFailed(reason) {
				if (!rowRoot.modelData) return
				if (reason === ConnectionFailReason.NoSecrets) {
					wifiRoot.openPasswordPrompt(rowRoot.modelData, "Неверный пароль или требуется ключ")
				}
			}
		}

		HoverHandler {
			id: rowHover
			enabled: wifiRoot.enabled
		}

		TapHandler {
			enabled: wifiRoot.enabled && !discHover.hovered && !forgetHover.hovered
			gesturePolicy: TapHandler.ReleaseWithinBounds
			onTapped: {
				const net = rowRoot.modelData
				if (!net) return
				if (rowRoot.isConnectedSection) {
					net.disconnect()
				} else if (net.known || !rowRoot.secured) {
					wifiRoot.closePasswordPrompt()
					net.connect()
				} else {
					wifiRoot.openPasswordPrompt(net, "")
				}
			}
		}

		RowLayout {
			anchors.fill: parent
			anchors.leftMargin: 8
			anchors.rightMargin: 8
			spacing: 12

			// Signal strength icon
			Text {
				Layout.preferredWidth: 24
				horizontalAlignment: Text.AlignHCenter
				text: wifiRoot.signalGlyph(rowRoot.sigPct)
				font.family: "MesloLGS Nerd Font Propo"
				font.pixelSize: 20
				color: rowRoot.isConnecting ? Colors.primary : Colors.white
				Behavior on color { ColorAnimation { duration: 150 } }
			}

			// SSID & status
			Column {
				Layout.fillWidth: true
				spacing: 1

				Text {
					width: parent.width
					text: rowRoot.modelData ? rowRoot.modelData.name : ""
					color: Colors.white
					font.family: "Roboto"
					font.pixelSize: 14
					font.weight: Font.Medium
					elide: Text.ElideRight
				}

				Row {
					width: parent.width
					spacing: 5

					Text {
						anchors.verticalCenter: parent.verticalCenter
						text: {
							if (rowRoot.isDisconnecting) return "Отключение..."
							if (rowRoot.isConnecting) return "Подключение..."
							if (rowRoot.isConnectedSection) {
								if (Networking.connectivity === NetworkConnectivity.None) return "Без интернета"
								if (Networking.connectivity === NetworkConnectivity.Limited) return "Ограничено"
								if (Networking.connectivity === NetworkConnectivity.Portal) return "Нужна авторизация"
								return "Подключено"
							}
							if (rowRoot.isKnown) return "Сохранённая"
							return wifiRoot.securityLabel(rowRoot.modelData)
						}
						color: {
							if (rowRoot.isConnecting) return Colors.primary
							if (rowRoot.isConnectedSection && (Networking.connectivity === NetworkConnectivity.None || Networking.connectivity === NetworkConnectivity.Limited || Networking.connectivity === NetworkConnectivity.Portal)) {
								return Colors.yellow
							}
							return Colors.subtext
						}
						font.family: "Roboto"
						font.pixelSize: 11
					}

					Text {
						anchors.verticalCenter: parent.verticalCenter
						text: "•"
						color: Colors.subtext
						font.family: "Roboto"
						font.pixelSize: 11
					}

					Text {
						anchors.verticalCenter: parent.verticalCenter
						text: rowRoot.sigPct + "%"
						color: Colors.subtext
						font.family: "Roboto"
						font.pixelSize: 11
					}
				}
			}

			// Lock indicator for secured networks
			Text {
				visible: rowRoot.secured
				text: String.fromCodePoint(0xf033e)
				font.family: "MesloLGS Nerd Font Propo"
				font.pixelSize: 14
				color: Colors.subtext
			}

			// Disconnect button for connected networks
			Rectangle {
				visible: rowRoot.isConnectedSection
				Layout.preferredWidth: 30
				Layout.preferredHeight: 30
				radius: 8
				color: discHover.hovered ? Colors.fg1 : "transparent"
				Behavior on color { ColorAnimation { duration: 120 } }

				Text {
					anchors.centerIn: parent
					text: String.fromCodePoint(0xf033a)
					font.family: "MesloLGS Nerd Font Propo"
					font.pixelSize: 17
					color: discHover.hovered ? Colors.red : Colors.subtext
					Behavior on color { ColorAnimation { duration: 120 } }
				}

				HoverHandler {
					id: discHover
					enabled: wifiRoot.enabled
				}
				TapHandler {
					enabled: wifiRoot.enabled
					gesturePolicy: TapHandler.ReleaseWithinBounds
					onTapped: {
						if (rowRoot.modelData) rowRoot.modelData.disconnect()
					}
				}
			}

			// Forget button for known networks on hover
			Rectangle {
				visible: !rowRoot.isConnectedSection && rowRoot.isKnown && (rowHover.hovered || forgetHover.hovered)
				Layout.preferredWidth: 28
				Layout.preferredHeight: 28
				radius: 8
				color: forgetHover.hovered ? Colors.fg1 : "transparent"
				Behavior on color { ColorAnimation { duration: 120 } }

				Text {
					anchors.centerIn: parent
					text: String.fromCodePoint(0xf0156)
					font.family: "MesloLGS Nerd Font Propo"
					font.pixelSize: 15
					color: forgetHover.hovered ? Colors.red : Colors.subtext
					Behavior on color { ColorAnimation { duration: 120 } }
				}

				HoverHandler {
					id: forgetHover
					enabled: wifiRoot.enabled
				}
				TapHandler {
					enabled: wifiRoot.enabled
					gesturePolicy: TapHandler.ReleaseWithinBounds
					onTapped: {
						if (rowRoot.modelData) rowRoot.modelData.forget()
					}
				}
			}
		}
	}
}
