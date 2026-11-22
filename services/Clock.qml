import Quickshell
import QtQuick

pragma Singleton

Singleton {
	id: root
	property var currentTime: clock.date
	SystemClock {
		id: clock
		precision: SystemClock.Seconds
	}
}


