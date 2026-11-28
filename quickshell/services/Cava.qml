import Quickshell
import Quickshell.Io
import QtQuick

pragma Singleton


Item {
	id: root
	property var barsData: ["0", "0", "0", "0", "0", "0"]
	Process {
		id: sixBarsProcess
		running: PlayerService.playing
		command: ["sh", "-c", "~/.config/quickshell/services/cava/cava_config.sh "]
		onRunningChanged: {
			print(barsData)
			if(!running) {
				root.barsData = ["0", "0", "0", "0", "0", "0"]
			}
			print(barsData)
		}
		stdout: SplitParser {
			onRead: data => {
				root.barsData = data.split("#")
			}
		}
	}
}

