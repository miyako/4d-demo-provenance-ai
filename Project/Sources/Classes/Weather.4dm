// Open-Meteo seven-day forecast for a supplier's growing region. Forecasts inform the seasonal
// explorer; they are never stored as business facts.
singleton Class constructor()

// Returns {success; days: [{date; tmaxC; tminC; rainMm}]; source; retrievedAt; fromCache; message}.
Function forecast($lat : Real; $lon : Real) : Object
	var $source : Text:="Open-Meteo (open-meteo.com)"
	var $key : Text:="meteo:"+This._coord($lat)+","+This._coord($lon)
	var $cached : Object:=cs.Cache.me.get($key; 3*3600)
	var $text : Text
	var $retrievedAt : Text
	var $fromCache : Boolean:=False
	If ($cached#Null) && ($cached.fresh)
		$text:=$cached.text
		$retrievedAt:=$cached.retrievedAt
		$fromCache:=True
	Else
		var $url : Text:="https://api.open-meteo.com/v1/forecast?latitude="+This._coord($lat)+"&longitude="+This._coord($lon)+"&daily=temperature_2m_max,temperature_2m_min,precipitation_sum&timezone=auto&forecast_days=7"
		var $response : Object:=cs.Feeds.me.fetch($url)
		If (Not($response.success))
			If ($cached#Null)
				$text:=$cached.text
				$retrievedAt:=$cached.retrievedAt
				$fromCache:=True
			Else
				return {success: False; days: []; source: $source; message: $response.message}
			End if
		Else
			$text:=$response.text
			$retrievedAt:=cs.Clock.me.stamp()
			cs.Cache.me.put($key; $source; $text)
		End if
	End if
	var $body : Object:=JSON Parse($text)
	If (Value type($body)#Is object) || (Value type($body.daily)#Is object) || (Value type($body.daily.time)#Is collection)
		return {success: False; days: []; source: $source; message: "Unexpected forecast format."}
	End if
	var $days : Collection:=[]
	var $i : Integer
	For ($i; 0; $body.daily.time.length-1)
		$days.push({date: $body.daily.time[$i]; tmaxC: $body.daily.temperature_2m_max[$i]; tminC: $body.daily.temperature_2m_min[$i]; rainMm: $body.daily.precipitation_sum[$i]})
	End for
	return {success: True; days: $days; source: $source; retrievedAt: $retrievedAt; fromCache: $fromCache; message: ""}

// Coordinates as plain decimal text (two places), independent of the locale's decimal separator.
Function _coord($value : Real) : Text
	return Replace string(String(Round($value; 2)); ","; ".")
