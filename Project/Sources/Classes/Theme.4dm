// Every screen colour comes from here. Printed documents keep their own fixed palette (see DocHead etc.).
singleton Class constructor()

Function names() : Collection
	return ["light"; "dark"]

Function tokens($theme : Text) : Object
	var $t : Object:={accent: "#0F7C7E"; accentText: "#FFFFFF"; side: "#0E2A3B"; sideText: "#F2F5F7"; sideMuted: "#8FA3B0"}
	If ($theme="dark")
		$t.page:="#14191E"
		$t.card:="#1D242B"
		$t.ink:="#E8EDF0"
		$t.muted:="#93A1AC"
		$t.line:="#303A44"
		$t.side:="#0A1D29"
	Else
		$t.page:="#EEF1F3"
		$t.card:="#FFFFFF"
		$t.ink:="#17252E"
		$t.muted:="#5F717D"
		$t.line:="#D5DDE2"
	End if
	$t.good:="#2F9E6D"
	$t.warn:="#B7791F"
	$t.bad:="#C8453D"
	return $t
