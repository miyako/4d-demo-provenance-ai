// Money formatting and arithmetic. Amounts are kept in EUR (the cooperative's base currency);
// other currencies are display snapshots taken at order confirmation.
singleton Class constructor()

Function round2($amount : Real) : Real
	return Round($amount; 2)

Function eur($amount : Real) : Text
	return "€"+String(Round($amount; 2); "#,##0.00")

Function format($amount : Real; $currency : Text) : Text
	Case of
		: ($currency="EUR")
			return This.eur($amount)
		: ($currency="GBP")
			return "£"+String(Round($amount; 2); "#,##0.00")
		: ($currency="USD")
			return "$"+String(Round($amount; 2); "#,##0.00")
		Else
			return $currency+" "+String(Round($amount; 2); "#,##0.00")
	End case

// Display currency for a buyer's country. Unknown countries stay in the base currency.
Function currencyFor($country : Text) : Text
	Case of
		: ($country="GB")
			return "GBP"
		: ($country="US")
			return "USD"
		Else
			return "EUR"
	End case

Function kg($value : Real) : Text
	return String(Round($value; 1); "#,##0.0")+" kg"

// Great-circle distance in kilometres (haversine).
Function distanceKm($lat1 : Real; $lon1 : Real; $lat2 : Real; $lon2 : Real) : Real
	var $r : Real:=6371
	var $dLat : Real:=(($lat2-$lat1)*Pi)/180
	var $dLon : Real:=(($lon2-$lon1)*Pi)/180
	var $a : Real:=(Sin($dLat/2)*Sin($dLat/2))+(Cos(($lat1*Pi)/180)*Cos(($lat2*Pi)/180)*Sin($dLon/2)*Sin($dLon/2))
	var $safe : Real:=($a>=1) ? 0.999999 : $a
	var $ratio : Real:=Square root($safe)/Square root(1-$safe)
	var $angle : Real:=Arctan($ratio)
	return Round($r*2*$angle; 0)
