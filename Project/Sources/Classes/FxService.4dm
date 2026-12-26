// Exchange rates from the Frankfurter API (ECB reference rates), base EUR.
// Live rates are stored in ExchangeRate as history; an order keeps the rate in force at confirmation.
singleton Class constructor()

// Returns {success; rate; rateDate; source; retrievedAt; fromCache; stale; message}.
Function rate($quote : Text) : Object
	var $maxAge : Integer:=6*3600
	var $cached : Object:=cs.Cache.me.get("fx:EUR:"+$quote; $maxAge)
	If ($cached#Null) && ($cached.fresh)
		return This._fromBody($cached.text; $cached.source; $cached.retrievedAt; $quote; True; False)
	End if
	var $source : Text:="Frankfurter API (ECB reference rates)"
	var $response : Object:=cs.Feeds.me.fetch("https://api.frankfurter.dev/v1/latest?base=EUR&symbols="+$quote)
	If (Not($response.success))
		If ($cached#Null)
			return This._fromBody($cached.text; $cached.source; $cached.retrievedAt; $quote; True; True)
		End if
		return {success: False; message: "No exchange rate for "+$quote+": "+$response.message}
	End if
	var $parsed : Object:=This._fromBody($response.text; $source; cs.Clock.me.stamp(); $quote; False; False)
	If ($parsed.success)
		cs.Cache.me.put("fx:EUR:"+$quote; $source; $response.text)
		This._recordHistory($quote; $parsed)
	End if
	return $parsed

Function _fromBody($text : Text; $source : Text; $retrievedAt : Text; $quote : Text; $fromCache : Boolean; $stale : Boolean) : Object
	var $body : Object:=JSON Parse($text)
	If (Value type($body)#Is object) || (Value type($body.rates)#Is object) || (Value type($body.rates[$quote])#Is real)
		return {success: False; message: "Frankfurter returned no usable "+$quote+" rate."}
	End if
	return {success: True; rate: $body.rates[$quote]; rateDate: String($body.date); source: $source; retrievedAt: $retrievedAt; fromCache: $fromCache; stale: $stale; base: "EUR"; quote: $quote}

Function _recordHistory($quote : Text; $rate : Object)
	var $row : 4D.Entity:=ds.ExchangeRate.query("quote = :1 and rateDate = :2"; $quote; $rate.rateDate).first()
	If ($row#Null)
		return
	End if
	$row:=ds.ExchangeRate.new()
	$row.base:="EUR"
	$row.quote:=$quote
	$row.rateDate:=$rate.rateDate
	$row.rate:=$rate.rate
	$row.source:=$rate.source
	$row.retrievedAt:=$rate.retrievedAt
	$row.fetchedSec:=cs.Clock.me.nowSec()
	cs.Db.me.check($row.save(); "exchange rate history")

// Converts a EUR amount with a rate object returned by rate().
Function convert($amountEUR : Real; $rate : Object) : Real
	If ($rate=Null) || ($rate.success#True)
		return 0
	End if
	return Round($amountEUR*$rate.rate; 2)
