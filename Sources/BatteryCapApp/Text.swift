import Foundation
import BatteryCapCore

/// Two-language UI following the system language.
let isChinese = Locale.preferredLanguages.first?.hasPrefix( "zh" ) ?? false

func tr( _ en: String, _ zh: String ) -> String { isChinese ? zh : en }

let uiLocale = isChinese ? Locale( identifier: "zh_Hans_CN" ) : Locale.current

var weekdayNames: [ String ] {
	let formatter = DateFormatter()
	formatter.locale = uiLocale
	return formatter.shortWeekdaySymbols
}

/// The menu header's second line.
func summary( _ s: Status ) -> String {
	let state: String
	let target = s.policy.limitOn && s.policy.full == nil ? s.policy.limit : 100
	if s.chargingAllowed == nil {
		state = tr( "Charge control unavailable", "无法控制充电" )
	} else if !s.acAttached {
		state = s.policy.full == nil ? tr( "On battery", "使用电池" ) : tr( "Plug in to charge to 100%", "接通电源后充到 100%" )
	} else if s.percent >= 100 {
		state = tr( "Fully charged", "已充满" )
	} else if s.chargingAllowed == false {
		state = tr( "Charging paused", "暂停充电" )
	} else if s.isCharging {
		state = tr( "Charging to \( target )%", "正在充到 \( target )%" )
	} else {
		state = tr( "Not charging yet", "尚未开始充电" )
	}
	return tr( "\( s.percent )% · ", "电量 \( s.percent )% · " ) + state
}
