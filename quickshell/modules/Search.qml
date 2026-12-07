import Quickshell
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

import "../services"

Item {
	id: searchRoot
	enabled: island.mode === "search"
	visible: opacity > 0
	clip: true
	anchors.fill: parent
	opacity: island.mode === "search" ? 1 : 0
	Behavior on opacity { NumberAnimation { duration: 100 } }

	property int selectedIndex: 0
	property string appPrompt: ""
	property bool hadFocus: false

	readonly property var filteredApps: {
		const q = appPrompt.trim().toLowerCase();
		if (q === "") return [];

		const apps = DesktopEntries.applications.values;

		const scored = [];
		for (let i = 0; i < apps.length; i++) {
			const entry = apps[i];
			const score = scoreEntry(entry, q);
			if (score >= 0) {
				scored.push({ entry: entry, score: score });
			}
		}

		scored.sort((a, b) => {
			if (b.score !== a.score) return b.score - a.score;
			return (a.entry.name || "").localeCompare(b.entry.name || "");
		});

		return scored.slice(0, 10).map(item => item.entry);
	}

	function fuzzySubsequenceScore(text, q) {
		let ti = 0;
		let qi = 0;
		let score = 0;
		let consecutive = 0;
		while (ti < text.length && qi < q.length) {
			if (text[ti] === q[qi]) {
				consecutive += 1;
				const isBoundary = ti === 0 || text[ti - 1] === " " || text[ti - 1] === "-" || text[ti - 1] === "_";
				score += 10 + consecutive * 6 + (isBoundary ? 12 : 0);
				qi += 1;
			} else {
				consecutive = 0;
			}
			ti += 1;
		}
		return qi === q.length ? score - (text.length - q.length) * 0.1 : -1;
	}

	function scoreEntry(entry, q) {
		const name = (entry.name || "").toLowerCase();
		if (name === q) return 10000;
		if (name.startsWith(q)) return 8000 - name.length;

		const wordBoundaryIdx = name.indexOf(" " + q);
		if (wordBoundaryIdx !== -1) return 6000 - wordBoundaryIdx;

		const nameIdx = name.indexOf(q);
		if (nameIdx !== -1) return 4000 - nameIdx;

		const fuzzy = fuzzySubsequenceScore(name, q);
		if (fuzzy >= 0) return 2000 + fuzzy;

		const generic = (entry.genericName || "").toLowerCase();
		if (generic.includes(q)) return 1000;

		const keywords = entry.keywords || [];
		for (let i = 0; i < keywords.length; i++) {
			if ((keywords[i] || "").toLowerCase().includes(q)) return 800;
		}

		const comment = (entry.comment || "").toLowerCase();
		if (comment.includes(q)) return 500;

		const id = (entry.id || "").toLowerCase();
		if (id.includes(q)) return 300;

		return -1;
	}

	function launchApp(entry) {
		if (!entry) return;

		if (entry.runInTerminal) {
			const spec = { command: ["kitty", "-e", ...entry.command] };
			if (entry.workingDirectory && entry.workingDirectory !== "") {
				spec.workingDirectory = entry.workingDirectory;
			}
			Quickshell.execDetached(spec);
		} else {
			entry.execute();
		}
		island.mode = "idle";
	}

	Connections {
		target: island
		function onModeChanged() {
			if (island.mode === "search") {
				searchRoot.hadFocus = false;
				searchRoot.selectedIndex = 0;
				searchText.text = "";
				searchText.forceActiveFocus();
			} else {
				searchRoot.hadFocus = false;
			}
		}
	}

	Rectangle {
		id: selection
		anchors.horizontalCenter: parent.horizontalCenter
		width: 290
		height: 33
		y: 33 * (searchRoot.selectedIndex + 1)
		color: searchRoot.filteredApps.length === 0 ? "transparent" : Colors.primary
		radius: 10
		Behavior on y { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
	}

	Text {
		anchors.left: parent.left
		anchors.leftMargin: 14
		anchors.top: parent.top
		anchors.topMargin: 6
		text: ""
		color: Colors.white
		font.pixelSize: 14
	}

	TextField {
		id: searchText
		anchors.horizontalCenter: parent.horizontalCenter
		anchors.top: parent.top
		anchors.topMargin: 4
		font.family: "Jetbrains Mono"
		font.pixelSize: 14
		width: 200
		focus: true
		placeholderText: "Search.."
		placeholderTextColor: "#6e6e6e"
		color: Colors.white
		horizontalAlignment: TextInput.AlignHCenter
		background: Rectangle { color: "transparent" }

		Keys.onPressed: (event) => {
			if (event.key === Qt.Key_Down) {
				if (searchRoot.selectedIndex < searchRoot.filteredApps.length - 1) {
					searchRoot.selectedIndex += 1;
				}
				event.accepted = true;
			} else if (event.key === Qt.Key_Up) {
				if (searchRoot.selectedIndex > 0) {
					searchRoot.selectedIndex -= 1;
				}
				event.accepted = true;
			} else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
				searchRoot.launchApp(searchRoot.filteredApps[searchRoot.selectedIndex]);
				event.accepted = true;
			} else if (event.key === Qt.Key_Escape) {
				island.mode = "idle";
				event.accepted = true;
			}
		}

		onActiveFocusChanged: {
			if (activeFocus) {
				searchRoot.hadFocus = true;
			} else if (searchRoot.hadFocus && island.mode === "search") {
				island.mode = "idle";
			}
		}

		onTextChanged: {
			searchRoot.appPrompt = searchText.text;
			searchRoot.selectedIndex = 0;
		}
	}

	ColumnLayout {
		anchors.horizontalCenter: parent.horizontalCenter
		anchors.top: parent.top
		anchors.topMargin: 33
		spacing: 0

		Repeater {
			model: ScriptModel {
				values: searchRoot.filteredApps
			}

			Rectangle {
				required property var modelData
				required property int index

				width: 290
				height: 33
				color: "transparent"

				RowLayout {
					anchors.fill: parent
					anchors.leftMargin: 14
					anchors.rightMargin: 14
					spacing: 10

					IconImage {
						Layout.preferredWidth: 18
						Layout.preferredHeight: 18
						source: modelData.icon !== "" ? Quickshell.iconPath(modelData.icon, true) : ""
						visible: source !== ""
						asynchronous: true
					}

					Text {
						id: appText
						Layout.fillWidth: true
						text: modelData.name
						elide: Text.ElideRight
						font.family: "Jetbrains Mono"
						font.pixelSize: 15
						color: index === searchRoot.selectedIndex ? Colors.bg : Colors.white
						Behavior on color { ColorAnimation { duration: 200; easing.type: Easing.OutCubic } }
					}
				}

				MouseArea {
					anchors.fill: parent
					hoverEnabled: true
					onEntered: searchRoot.selectedIndex = index
					onClicked: searchRoot.launchApp(modelData)
				}
			}
		}
	}
}



