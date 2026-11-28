import Quickshell
import Quickshell.Io
import QtQuick
import Quickshell.Services.Mpris

pragma Singleton

Singleton {
	id: root
	property MprisPlayer player: Mpris.players.values[0] ?? null;
	property bool playing: player && player.playbackState === MprisPlaybackState.Playing ? true : false
	property bool paused: player && player.playbackState === MprisPlaybackState.Paused ? true : false
	property bool stopped: !playing && !paused
	IpcHandler {
		target: "Player"
		function play() {
			player.play()
		}
		function stop() {
			player.pause()
		}
		function toggle() {
			if(player !== null) {
				player.togglePlaying()
			} else { return 0 }
		}
		function status() {
			print("playing: ", playing, "paused: ", paused)
		}
		
	}
}
