import Quickshell
import Quickshell.Services.UPower

pragma Singleton

Singleton {
	property bool pc: false
	property UPowerDevice battery: UPower.displayDevice
	property int percent: battery.ready ? Math.round(battery.percentage * 100) : 0
	property int mode: PowerProfile.Balanced
	//PowerProfiles.profile = PowerProfile.Balanced
	function setMode(newProfile) {
		PowerProfiles.profile = newProfile
		mode = newProfile
	}
}
