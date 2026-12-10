import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

import qs.services

Item {
	id: btRoot
	anchors.fill: parent
	implicitWidth: 380
	implicitHeight: 450
	enabled: island.mode === "bluetooth"
	opacity: island.mode === "bluetooth" ? 1 : 0
	Behavior on opacity { NumberAnimation { duration: 100 } }

	readonly property var adapter: Bluetooth.defaultAdapter
	readonly property bool btAvailable: adapter !== null
	readonly property bool btEnabled: adapter ? adapter.enabled : false
	readonly property bool isDiscovering: adapter ? adapter.discovering : false
	property var pendingStates: ({})

	readonly property string btHelperScript: [
		"import os, sys, dbus, dbus.service, dbus.mainloop.glib",
		"from gi.repository import GLib",
		"",
		"dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)",
		"bus = dbus.SystemBus()",
		"dev_path = sys.argv[1]",
		"",
		"class Agent(dbus.service.Object):",
		"    @dbus.service.method('org.bluez.Agent1', in_signature='', out_signature='')",
		"    def Release(self): pass",
		"    @dbus.service.method('org.bluez.Agent1', in_signature='o', out_signature='s')",
		"    def RequestPinCode(self, device): return '0000'",
		"    @dbus.service.method('org.bluez.Agent1', in_signature='os', out_signature='')",
		"    def DisplayPinCode(self, device, pincode): pass",
		"    @dbus.service.method('org.bluez.Agent1', in_signature='o', out_signature='u')",
		"    def RequestPasskey(self, device): return dbus.UInt32(0)",
		"    @dbus.service.method('org.bluez.Agent1', in_signature='ouq', out_signature='')",
		"    def DisplayPasskey(self, device, passkey, entered): pass",
		"    @dbus.service.method('org.bluez.Agent1', in_signature='ou', out_signature='')",
		"    def RequestConfirmation(self, device, passkey): pass",
		"    @dbus.service.method('org.bluez.Agent1', in_signature='o', out_signature='')",
		"    def RequestAuthorization(self, device): pass",
		"    @dbus.service.method('org.bluez.Agent1', in_signature='os', out_signature='')",
		"    def AuthorizeService(self, device, uuid): pass",
		"    @dbus.service.method('org.bluez.Agent1', in_signature='', out_signature='')",
		"    def Cancel(self): pass",
		"",
		"agent_path = f'/org/quickshell/bt_agent_{os.getpid()}'",
		"agent = Agent(bus, agent_path)",
		"mgr = dbus.Interface(bus.get_object('org.bluez', '/org/bluez'), 'org.bluez.AgentManager1')",
		"mgr.RegisterAgent(agent_path, 'NoInputNoOutput')",
		"try:",
		"    mgr.RequestDefaultAgent(agent_path)",
		"except dbus.DBusException:",
		"    pass",
		"",
		"loop = GLib.MainLoop()",
		"exit_code = [0]",
		"cleaned = [False]",
		"",
		"def cleanup():",
		"    if cleaned[0]: return",
		"    cleaned[0] = True",
		"    try: mgr.UnregisterAgent(agent_path)",
		"    except dbus.DBusException: pass",
		"",
		"def finish(code):",
		"    exit_code[0] = code",
		"    cleanup()",
		"    loop.quit()",
		"    return False",
		"",
		"def fail(msg):",
		"    sys.stderr.write(msg + '\\n')",
		"    sys.stderr.flush()",
		"    finish(1)",
		"",
		"dev_obj = bus.get_object('org.bluez', dev_path)",
		"props = dbus.Interface(dev_obj, 'org.freedesktop.DBus.Properties')",
		"dev = dbus.Interface(dev_obj, 'org.bluez.Device1')",
		"",
		"try:",
		"    adp_path = props.Get('org.bluez.Device1', 'Adapter')",
		"    adp_props = dbus.Interface(bus.get_object('org.bluez', adp_path), 'org.freedesktop.DBus.Properties')",
		"    adp_props.Set('org.bluez.Adapter1', 'Pairable', dbus.Boolean(True))",
		"except dbus.DBusException:",
		"    pass",
		"",
		"props.Set('org.bluez.Device1', 'Trusted', dbus.Boolean(True))",
		"paired = bool(props.Get('org.bluez.Device1', 'Paired'))",
		"try:",
		"    bonded = bool(props.Get('org.bluez.Device1', 'Bonded'))",
		"except dbus.DBusException:",
		"    bonded = paired",
		"",
		"just_paired = [False]",
		"retries = [2 if (not paired or not bonded) else 0]",
		"",
		"def on_conn_ok():",
		"    sys.stdout.write('CONNECTED\\n')",
		"    sys.stdout.flush()",
		"    GLib.timeout_add(1500, lambda: finish(0))",
		"",
		"def on_conn_err(err):",
		"    name = err.get_dbus_name() or ''",
		"    if name == 'org.bluez.Error.AlreadyConnected':",
		"        on_conn_ok()",
		"        return",
		"    if retries[0] > 0 and (name in ('org.bluez.Error.InProgress', 'org.bluez.Error.NotReady') or (just_paired[0] and name == 'org.bluez.Error.Failed')):",
		"        retries[0] -= 1",
		"        GLib.timeout_add(700, start_connect)",
		"        return",
		"    fail(str(err))",
		"",
		"def start_connect():",
		"    try:",
		"        dev.Connect(reply_handler=on_conn_ok, error_handler=on_conn_err, timeout=30)",
		"    except Exception as e:",
		"        fail(str(e))",
		"    return False",
		"",
		"def on_pair_ok():",
		"    just_paired[0] = True",
		"    try: props.Set('org.bluez.Device1', 'Trusted', dbus.Boolean(True))",
		"    except dbus.DBusException: pass",
		"    sys.stdout.write('PAIRED\\n')",
		"    sys.stdout.flush()",
		"    GLib.timeout_add(350, start_connect)",
		"",
		"def on_pair_err(err):",
		"    if (err.get_dbus_name() or '') == 'org.bluez.Error.AlreadyExists':",
		"        on_pair_ok()",
		"        return",
		"    fail(str(err))",
		"",
		"def start():",
		"    if not paired or not bonded:",
		"        try:",
		"            dev.Pair(reply_handler=on_pair_ok, error_handler=on_pair_err, timeout=30)",
		"        except Exception as e:",
		"            fail(str(e))",
		"    else:",
		"        start_connect()",
		"    return False",
		"",
		"GLib.idle_add(start)",
		"GLib.timeout_add_seconds(45, lambda: fail('Bluetooth operation timed out') or False)",
		"loop.run()",
		"sys.exit(exit_code[0])"
	].join("\n")

	function setPendingState(path, state) {
		if (!path) return
		const next = Object.assign({}, pendingStates)
		if (state) next[path] = state
		else delete next[path]
		pendingStates = next
	}

	function pendingState(dev) {
		if (!dev || !dev.dbusPath) return ""
		return pendingStates[dev.dbusPath] || ""
	}

	Component {
		id: helperProcComp
		Process {
			id: helperProc
			property string devPath: ""
			running: false
			stdout: SplitParser {
				onRead: data => {
					const line = data.trim()
					if (line === "PAIRED") {
						btRoot.setPendingState(helperProc.devPath, "connect")
					} else if (line === "CONNECTED") {
						btRoot.setPendingState(helperProc.devPath, "")
					}
				}
			}
			stderr: SplitParser {
				onRead: data => {
					const err = data.trim()
					if (err !== "") console.warn("Bluetooth helper:", err)
				}
			}
			onExited: {
				btRoot.setPendingState(helperProc.devPath, "")
				helperProc.destroy()
			}
		}
	}

	function connectOrPairDevice(dev) {
		if (!dev || !dev.dbusPath || !btEnabled) return
		if (dev.pairing || dev.state === BluetoothDeviceState.Connecting || dev.state === BluetoothDeviceState.Disconnecting) return
		if (pendingState(dev) !== "") return

		// Stop active scanning to avoid radio contention while paging/connecting
		if (adapter && adapter.discovering) {
			adapter.discovering = false
			scanTimeout.stop()
		}

		const needsPair = !(dev.paired || dev.bonded)
		if (adapter && needsPair) adapter.pairable = true
		dev.trusted = true
		setPendingState(dev.dbusPath, needsPair ? "pair" : "connect")

		const proc = helperProcComp.createObject(btRoot, {
			devPath: dev.dbusPath,
			command: ["python3", "-c", btHelperScript, dev.dbusPath]
		})
		if (proc) {
			proc.running = true
		} else {
			setPendingState(dev.dbusPath, "")
		}
	}

	function deviceDisplayName(dev) {
		if (!dev) return ""
		if (dev.name && dev.name.trim() !== "") return dev.name.trim()
		if (dev.deviceName && dev.deviceName.trim() !== "") return dev.deviceName.trim()
		return dev.address || "Устройство"
	}

	function isMacLikeName(name, addr) {
		if (!name) return true
		if (addr && name.toUpperCase() === addr.toUpperCase()) return true
		return /^[0-9A-Fa-f]{2}([:-][0-9A-Fa-f]{2}){5}$/.test(name)
	}

	function pluralizeDevices(n) {
		const mod100 = n % 100
		const mod10 = n % 10
		if (mod100 >= 11 && mod100 <= 14) return n + " устройств"
		if (mod10 === 1) return n + " устройство"
		if (mod10 >= 2 && mod10 <= 4) return n + " устройства"
		return n + " устройств"
	}

	function deviceGlyph(dev) {
		if (!dev) return String.fromCodePoint(0xf00af)
		const ic = (dev.icon || "").toLowerCase()
		const nm = deviceDisplayName(dev).toLowerCase()

		if (ic.includes("headset")) return String.fromCodePoint(0xf02ce)
		if (ic.includes("headphone") || ic.includes("earbud") ||
			/wh-|wf-|xm[0-9]|airpods|buds|headphone|earphone|sennheiser|bose|beats/.test(nm)) {
			return String.fromCodePoint(0xf02cb)
		}
		if (ic.includes("mouse") || /mouse|mx master|mx anywhere|viper|deathadder|g pro/.test(nm)) {
			return String.fromCodePoint(0xf037d)
		}
		if (ic.includes("keyboard") || /keyboard|keychron|hhkb/.test(nm)) {
			return String.fromCodePoint(0xf030c)
		}
		if (ic.includes("gaming") || ic.includes("joystick") ||
			/dualsense|dualshock|xbox|controller|gamepad|joy-con|8bitdo/.test(nm)) {
			return String.fromCodePoint(0xf02b4)
		}
		if (ic.includes("phone") || /pixel|iphone|galaxy|xiaomi|oneplus|redmi|phone/.test(nm)) {
			return String.fromCodePoint(0xf03f2)
		}
		if (ic.includes("audio") || ic.includes("speaker") ||
			/jbl|flip|charge|boom|sonos|marshall|speaker|soundbar/.test(nm)) {
			return String.fromCodePoint(0xf057e)
		}
		if (ic.includes("computer") || ic.includes("laptop")) {
			return String.fromCodePoint(0xf0322)
		}
		return String.fromCodePoint(0xf00af)
	}

	function batteryPercent(dev) {
		if (!dev || !dev.batteryAvailable) return -1
		const raw = Number(dev.battery)
		if (isNaN(raw)) return -1
		const pct = raw <= 1.0 ? Math.round(raw * 100) : Math.round(raw)
		return Math.max(0, Math.min(100, pct))
	}

	function batteryGlyph(pct) {
		if (pct >= 90) return String.fromCodePoint(0xf0079)
		if (pct >= 65) return String.fromCodePoint(0xf0081)
		if (pct >= 35) return String.fromCodePoint(0xf007e)
		return String.fromCodePoint(0xf007b)
	}

	readonly property string subtitleText: {
		if (!btAvailable) return "Адаптер не найден"
		if (adapter.state === BluetoothAdapterState.Blocked) return "Заблокирован"
		if (adapter.state === BluetoothAdapterState.Enabling) return "Включение..."
		if (adapter.state === BluetoothAdapterState.Disabling) return "Выключение..."
		if (!btEnabled) return "Выкл."
		return "Вкл. • " + pluralizeDevices(connectedDevices.length + availableDevices.length)
	}

	readonly property var deviceGroups: {
		const devs = adapter ? adapter.devices.values : []
		const connected = []
		const available = []

		for (let i = 0; i < devs.length; i++) {
			const dev = devs[i]
			if (!dev) continue
			const isConn = dev.connected
			const st = dev.state
			const isPaired = dev.paired || dev.bonded
			const nm = deviceDisplayName(dev)
			const pState = pendingState(dev)
			const isPairBusy = dev.pairing || pState === "pair"
			const isConnBusy = st === BluetoothDeviceState.Connecting || pState === "connect"

			if (!isPairBusy && (isConn || st === BluetoothDeviceState.Connected || st === BluetoothDeviceState.Disconnecting)) {
				connected.push(dev)
			} else if (isPaired || isPairBusy || isConnBusy || !isMacLikeName(nm, dev.address)) {
				available.push(dev)
			}
		}

		connected.sort((a, b) => deviceDisplayName(a).localeCompare(deviceDisplayName(b)))
		available.sort((a, b) => {
			const aBusy = (a.pairing || a.state === BluetoothDeviceState.Connecting || pendingState(a) !== "") ? 1 : 0
			const bBusy = (b.pairing || b.state === BluetoothDeviceState.Connecting || pendingState(b) !== "") ? 1 : 0
			if (aBusy !== bBusy) return bBusy - aBusy

			const aPaired = (a.paired || a.bonded) ? 1 : 0
			const bPaired = (b.paired || b.bonded) ? 1 : 0
			if (aPaired !== bPaired) return bPaired - aPaired

			return deviceDisplayName(a).localeCompare(deviceDisplayName(b))
		})

		return { connected: connected, available: available }
	}

	readonly property var connectedDevices: deviceGroups.connected
	readonly property var availableDevices: deviceGroups.available

	function togglePower() {
		if (!adapter) return
		if (adapter.discovering) {
			adapter.discovering = false
			scanTimeout.stop()
		}
		adapter.enabled = !adapter.enabled
	}

	function toggleScan() {
		if (!adapter || !btEnabled) return
		if (adapter.discovering) {
			adapter.discovering = false
			scanTimeout.stop()
		} else {
			adapter.discovering = true
			scanTimeout.restart()
		}
	}

	Connections {
		target: island
		function onModeChanged() {
			if (island.mode !== "bluetooth" && btRoot.adapter && btRoot.adapter.discovering) {
				btRoot.adapter.discovering = false
				scanTimeout.stop()
			}
		}
	}

	Component.onDestruction: {
		if (adapter && adapter.discovering) adapter.discovering = false
	}

	Timer {
		id: scanTimeout
		interval: 20000
		repeat: false
		onTriggered: {
			if (btRoot.adapter && btRoot.adapter.discovering) {
				btRoot.adapter.discovering = false
			}
		}
	}

	ColumnLayout {
		anchors.fill: parent
		anchors.margins: 12
		spacing: 10

		// MD3 Header Card
		Rectangle {
			Layout.fillWidth: true
			Layout.preferredHeight: 68
			radius: 18
			color: Colors.fg

			RowLayout {
				anchors.fill: parent
				anchors.leftMargin: 14
				anchors.rightMargin: 14
				spacing: 12

				// Circular Bluetooth badge (click returns to controlPanel)
				Rectangle {
					width: 42
					height: 42
					radius: 21
					color: btRoot.btEnabled ? Colors.primary : Colors.fg1
					Behavior on color { ColorAnimation { duration: 180 } }

					Text {
						anchors.centerIn: parent
						text: ""
						font.family: Fonts.iconFont.name
						font.pixelSize: 20
						color: btRoot.btEnabled ? Colors.bg : Colors.white
						Behavior on color { ColorAnimation { duration: 180 } }
					}

					TapHandler {
						enabled: btRoot.enabled
						onTapped: island.mode = "controlPanel"
					}
				}

				// Title & subtitle
				Column {
					Layout.fillWidth: true
					spacing: 2

					Text {
						width: parent.width
						text: "Bluetooth"
						color: Colors.white
						font.family: "Roboto"
						font.pixelSize: 16
						font.weight: Font.DemiBold
						elide: Text.ElideRight
					}

					Text {
						width: parent.width
						text: btRoot.subtitleText
						color: Colors.subtext
						font.family: "Roboto"
						font.pixelSize: 12
						elide: Text.ElideRight
					}
				}

				// MD3 Switch
				Rectangle {
					id: btSwitchTrack
					width: 52
					height: 32
					radius: 16
					opacity: btRoot.btAvailable ? 1 : 0.45
					color: btRoot.btEnabled ? Colors.primary : Colors.fg1
					Behavior on color { ColorAnimation { duration: 200; easing.type: Easing.OutCubic } }

					Rectangle {
						width: btRoot.btEnabled ? 24 : 16
						height: width
						radius: width / 2
						anchors.verticalCenter: parent.verticalCenter
						x: btRoot.btEnabled ? parent.width - width - 4 : 8
						color: btRoot.btEnabled ? Colors.bg : Colors.subtext
						Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
						Behavior on x { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
						Behavior on color { ColorAnimation { duration: 200 } }
					}

					TapHandler {
						enabled: btRoot.enabled && btRoot.btAvailable
						onTapped: btRoot.togglePower()
					}
				}
			}
		}

		// Body (device cards or empty/disabled state)
		Item {
			Layout.fillWidth: true
			Layout.fillHeight: true
			clip: true

			// Disabled or empty state
			Rectangle {
				anchors.fill: parent
				radius: 18
				color: Colors.fg
				visible: !btRoot.btEnabled || (btRoot.connectedDevices.length === 0 && btRoot.availableDevices.length === 0)

				Column {
					anchors.centerIn: parent
					width: parent.width - 48
					spacing: 8

					Rectangle {
						anchors.horizontalCenter: parent.horizontalCenter
						width: 56
						height: 56
						radius: 28
						color: Colors.fg1

						Text {
							anchors.centerIn: parent
							text: ""
							font.family: Fonts.iconFont.name
							font.pixelSize: 26
							color: Colors.subtext
						}
					}

					Text {
						anchors.horizontalCenter: parent.horizontalCenter
						text: {
							if (!btRoot.btAvailable) return "Bluetooth-адаптер не найден"
							if (!btRoot.btEnabled) return "Bluetooth выключен"
							if (btRoot.isDiscovering) return "Поиск устройств..."
							return "Устройства не найдены"
						}
						color: Colors.white
						font.family: "Roboto"
						font.pixelSize: 15
						font.weight: Font.Medium
						horizontalAlignment: Text.AlignHCenter
					}

					Text {
						anchors.horizontalCenter: parent.horizontalCenter
						width: parent.width
						wrapMode: Text.WordWrap
						horizontalAlignment: Text.AlignHCenter
						text: {
							if (!btRoot.btAvailable) return "Проверьте наличие адаптера или состояние rfkill"
							if (!btRoot.btEnabled) return "Включите переключатель выше для подключения устройств"
							if (btRoot.isDiscovering) return "Убедитесь, что устройство находится в режиме сопряжения"
							return "Нажмите «Искать устройства» для сканирования"
						}
						color: Colors.subtext
						font.family: "Roboto"
						font.pixelSize: 12
					}
				}
			}

			// Scrollable MD3 device list
			Flickable {
				id: devicesFlick
				anchors.fill: parent
				visible: btRoot.btEnabled && (btRoot.connectedDevices.length > 0 || btRoot.availableDevices.length > 0)
				contentWidth: width
				contentHeight: devicesColumn.implicitHeight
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
					id: devicesColumn
					width: parent.width
					spacing: 6

					// Connected section header
					Text {
						visible: btRoot.connectedDevices.length > 0
						width: parent.width
						leftPadding: 6
						topPadding: 2
						bottomPadding: 2
						text: "Подключённые"
						color: Colors.primary
						font.family: "Roboto"
						font.pixelSize: 12
						font.weight: Font.Medium
					}

					Repeater {
						model: btRoot.btEnabled ? btRoot.connectedDevices : []
						delegate: DeviceRow {
							isConnectedSection: true
						}
					}

					Item {
						visible: btRoot.connectedDevices.length > 0 && btRoot.availableDevices.length > 0
						width: parent.width
						height: 4
					}

					// Available section header
					Text {
						visible: btRoot.availableDevices.length > 0
						width: parent.width
						leftPadding: 6
						topPadding: 2
						bottomPadding: 2
						text: "Доступные устройства"
						color: Colors.subtext
						font.family: "Roboto"
						font.pixelSize: 12
						font.weight: Font.Medium
					}

					Repeater {
						model: btRoot.btEnabled ? btRoot.availableDevices : []
						delegate: DeviceRow {
							isConnectedSection: false
						}
					}
				}
			}
		}

		// Footer MD3 action bar
		RowLayout {
			Layout.fillWidth: true
			Layout.preferredHeight: 40
			spacing: 8

			Item { Layout.fillWidth: true }

			// MD3 Pill Button ("Искать устройства")
			Rectangle {
				Layout.preferredHeight: 38
				Layout.preferredWidth: scanBtnRow.implicitWidth + 32
				radius: 19
				opacity: btRoot.btEnabled ? 1 : 0.4
				color: {
					if (!btRoot.btEnabled) return Colors.fg
					if (btRoot.isDiscovering) {
						return scanHover.hovered ? Qt.lighter(Colors.primary, 1.08) : Colors.primary
					}
					return scanHover.hovered ? Qt.lighter(Colors.fg1, 1.08) : Colors.fg1
				}
				Behavior on color { ColorAnimation { duration: 150 } }

				Row {
					id: scanBtnRow
					anchors.centerIn: parent
					spacing: 8

					Text {
						anchors.verticalCenter: parent.verticalCenter
						text: String.fromCodePoint(0xf0450)
						font.family: "MesloLGS Nerd Font Propo"
						font.pixelSize: 16
						color: btRoot.isDiscovering ? Colors.bg : Colors.white
						Behavior on color { ColorAnimation { duration: 150 } }

						RotationAnimation on rotation {
							loops: Animation.Infinite
							from: 0
							to: 360
							duration: 1200
							running: btRoot.isDiscovering
						}
					}

					Text {
						anchors.verticalCenter: parent.verticalCenter
						text: btRoot.isDiscovering ? "Поиск..." : "Искать устройства"
						color: btRoot.isDiscovering ? Colors.bg : Colors.white
						font.family: "Roboto"
						font.pixelSize: 13
						font.weight: Font.Medium
						Behavior on color { ColorAnimation { duration: 150 } }
					}
				}

				HoverHandler {
					id: scanHover
					enabled: btRoot.enabled && btRoot.btEnabled
				}
				TapHandler {
					enabled: btRoot.enabled && btRoot.btEnabled
					onTapped: btRoot.toggleScan()
				}
			}
		}
	}

	component DeviceRow: Rectangle {
		id: rowRoot
		required property var modelData
		property bool isConnectedSection: false

		readonly property int battPct: btRoot.batteryPercent(modelData)
		readonly property string pendingOp: btRoot.pendingState(modelData)
		readonly property bool isConnecting: (modelData ? modelData.state === BluetoothDeviceState.Connecting : false) || pendingOp === "connect"
		readonly property bool isDisconnecting: modelData ? modelData.state === BluetoothDeviceState.Disconnecting : false
		readonly property bool isPairing: (modelData ? modelData.pairing : false) || pendingOp === "pair"
		readonly property bool isPaired: modelData ? (modelData.paired || modelData.bonded) : false

		width: devicesColumn.width
		height: 56
		radius: 16
		color: {
			if (rowRoot.isConnectedSection) {
				return rowHover.hovered ? Qt.lighter(Colors.fg1, 1.06) : Colors.fg1
			}
			return rowHover.hovered ? Colors.fg1 : Colors.fg
		}
		Behavior on color { ColorAnimation { duration: 140 } }

		HoverHandler {
			id: rowHover
			enabled: btRoot.enabled
		}

		TapHandler {
			enabled: btRoot.enabled && !discHover.hovered && !forgetHover.hovered
			gesturePolicy: TapHandler.ReleaseWithinBounds
			onTapped: {
				const dev = rowRoot.modelData
				if (!dev) return
				if (rowRoot.isConnectedSection) {
					if (!rowRoot.isDisconnecting) dev.disconnect()
				} else {
					btRoot.connectOrPairDevice(dev)
				}
			}
		}

		RowLayout {
			anchors.fill: parent
			anchors.leftMargin: 10
			anchors.rightMargin: 10
			spacing: 12

			// MD3 circular device icon badge
			Rectangle {
				Layout.preferredWidth: 38
				Layout.preferredHeight: 38
				radius: 19
				color: rowRoot.isConnectedSection ? Colors.primary : Colors.fg1
				Behavior on color { ColorAnimation { duration: 150 } }

				Text {
					anchors.centerIn: parent
					text: btRoot.deviceGlyph(rowRoot.modelData)
					font.family: "MesloLGS Nerd Font Propo"
					font.pixelSize: 18
					color: {
						if (rowRoot.isConnectedSection) return Colors.bg
						if (rowRoot.isConnecting || rowRoot.isPairing) return Colors.primary
						return Colors.white
					}
					Behavior on color { ColorAnimation { duration: 150 } }
				}
			}

			// Name & status
			Column {
				Layout.fillWidth: true
				spacing: 2

				Text {
					width: parent.width
					text: btRoot.deviceDisplayName(rowRoot.modelData)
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
							if (rowRoot.isPairing) return "Сопряжение..."
							if (rowRoot.isConnectedSection) return "Подключено"
							if (rowRoot.isPaired) return "Сопряжено"
							return "Доступно"
						}
						color: (rowRoot.isConnecting || rowRoot.isPairing) ? Colors.primary : Colors.subtext
						font.family: "Roboto"
						font.pixelSize: 12
					}

					Text {
						visible: rowRoot.isConnectedSection && rowRoot.battPct >= 0
						anchors.verticalCenter: parent.verticalCenter
						text: "•"
						color: Colors.subtext
						font.family: "Roboto"
						font.pixelSize: 12
					}

					Text {
						visible: rowRoot.isConnectedSection && rowRoot.battPct >= 0
						anchors.verticalCenter: parent.verticalCenter
						text: btRoot.batteryGlyph(rowRoot.battPct)
						font.family: "MesloLGS Nerd Font Propo"
						font.pixelSize: 13
						color: rowRoot.battPct <= 20 ? Colors.red : Colors.subtext
					}

					Text {
						visible: rowRoot.isConnectedSection && rowRoot.battPct >= 0
						anchors.verticalCenter: parent.verticalCenter
						text: rowRoot.battPct + "%"
						color: rowRoot.battPct <= 20 ? Colors.red : Colors.subtext
						font.family: "Roboto"
						font.pixelSize: 12
					}
				}
			}

			// Disconnect pill icon button
			Rectangle {
				visible: rowRoot.isConnectedSection
				Layout.preferredWidth: 34
				Layout.preferredHeight: 34
				radius: 17
				color: discHover.hovered ? Colors.red : Colors.fg
				Behavior on color { ColorAnimation { duration: 140 } }

				Text {
					anchors.centerIn: parent
					text: String.fromCodePoint(0xf033a)
					font.family: "MesloLGS Nerd Font Propo"
					font.pixelSize: 16
					color: discHover.hovered ? Colors.bg : Colors.white
					Behavior on color { ColorAnimation { duration: 140 } }
				}

				HoverHandler {
					id: discHover
					enabled: btRoot.enabled
				}
				TapHandler {
					enabled: btRoot.enabled
					gesturePolicy: TapHandler.ReleaseWithinBounds
					onTapped: {
						if (rowRoot.modelData && !rowRoot.isDisconnecting) rowRoot.modelData.disconnect()
					}
				}
			}

			// Forget pill icon button on hover for paired devices
			Rectangle {
				visible: !rowRoot.isConnectedSection && rowRoot.isPaired && (rowHover.hovered || forgetHover.hovered)
				Layout.preferredWidth: 32
				Layout.preferredHeight: 32
				radius: 16
				color: forgetHover.hovered ? Colors.red : Colors.fg
				Behavior on color { ColorAnimation { duration: 140 } }

				Text {
					anchors.centerIn: parent
					text: String.fromCodePoint(0xf0156)
					font.family: "MesloLGS Nerd Font Propo"
					font.pixelSize: 15
					color: forgetHover.hovered ? Colors.bg : Colors.subtext
					Behavior on color { ColorAnimation { duration: 140 } }
				}

				HoverHandler {
					id: forgetHover
					enabled: btRoot.enabled
				}
				TapHandler {
					enabled: btRoot.enabled
					gesturePolicy: TapHandler.ReleaseWithinBounds
					onTapped: {
						if (rowRoot.modelData && !rowRoot.isConnecting && !rowRoot.isPairing) rowRoot.modelData.forget()
					}
				}
			}
		}
	}
}
