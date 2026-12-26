// Supplier comparison and seasonal availability. Scores are transparent weighted sums (see docs/DOMAIN.md),
// and every figure is derived from persisted lots, deliveries and allocations.
singleton Class constructor()

// Score weights: price 40, on-time delivery 35, low rejection 25. The cheapest supplier scores full price points.
Function compare($product : 4D.Entity; $buyer : 4D.Entity) : Collection
	var $groups : Object:={}
	var $lot : 4D.Entity
	For each ($lot; ds.Lot.query("productID = :1 and status = :2"; $product.ID; "released"))
		var $key : Text:=String($lot.supplierID)
		If ($groups[$key]=Null)
			$groups[$key]:={supplierID: $lot.supplierID; name: $lot.supplier.name; region: $lot.supplier.region; country: $lot.supplier.country; lat: $lot.supplier.lat; lon: $lot.supplier.lon; freeKg: 0; lots: 0; costWeighted: 0; costKg: 0; bestCost: 0; grades: ""}
		End if
		var $g : Object:=$groups[$key]
		var $free : Real:=cs.AllocationService.me.available($lot)
		$g.freeKg:=$g.freeKg+$free
		$g.lots:=$g.lots+1
		$g.grades:=$g.grades+$lot.grade
		If ($free>0) && ($lot.unitCostEUR>0)
			$g.costWeighted:=$g.costWeighted+($free*$lot.unitCostEUR)
			$g.costKg:=$g.costKg+$free
			If (($g.bestCost=0) || ($lot.unitCostEUR<$g.bestCost))
				$g.bestCost:=$lot.unitCostEUR
			End if
		End if
	End for each
	var $rows : Collection:=[]
	var $cheapest : Real:=0
	var $key2 : Text
	For each ($key2; $groups)
		var $r : Object:=$groups[$key2]
		If ($r.costKg>0)
			$r.avgCostEUR:=Round($r.costWeighted/$r.costKg; 2)
			If ($cheapest=0) || ($r.avgCostEUR<$cheapest)
				$cheapest:=$r.avgCostEUR
			End if
		Else
			$r.avgCostEUR:=0
		End if
		$rows.push($r)
	End for each
	var $row : Object
	For each ($row; $rows)
		var $perf : Object:=This.performance($row.supplierID)
		$row.onTimeRate:=$perf.onTimeRate
		$row.rejectRate:=$perf.rejectRate
		$row.deliveries:=$perf.deliveries
		$row.distanceKm:=(($buyer#Null) ? cs.Money.me.distanceKm($buyer.lat; $buyer.lon; $row.lat; $row.lon) : 0)
		var $priceScore : Real:=(($cheapest>0) && ($row.avgCostEUR>0)) ? (($cheapest/$row.avgCostEUR)*40) : 0
		$row.priceScore:=Round($priceScore; 1)
		$row.score:=Round($priceScore+($perf.onTimeRate*35)+((1-$perf.rejectRate)*25); 1)
		$row.costNote:=(($row.avgCostEUR>0) ? "€"+String($row.avgCostEUR; "0.00")+"/kg" : "no priced stock")
	End for each
	return $rows.orderBy("score desc")

// Delivery record of a supplier across all of its lots.
Function performance($supplierID : Integer) : Object
	var $deliveries : 4D.EntitySelection:=ds.Delivery.query("lot.supplierID = :1"; $supplierID)
	var $received : Real:=Num($deliveries.sum("receivedKg"))
	var $rejected : Real:=Num($deliveries.sum("rejectedKg"))
	var $onTime : Integer:=$deliveries.query("onTime = :1"; True).length
	var $n : Integer:=$deliveries.length
	return {deliveries: $n; onTimeRate: ($n>0) ? Round($onTime/$n; 3) : 0; rejectRate: ($received>0) ? Round($rejected/$received; 3) : 0}

// Whether a month (1-12) falls inside a harvest window; windows may wrap over the new year.
Function inWindow($month : Integer; $from : Integer; $to : Integer) : Boolean
	If ($from=0) || ($to=0)
		return False
	End if
	If ($from<=$to)
		return ($month>=$from) && ($month<=$to)
	End if
	return ($month>=$from) || ($month<=$to)

// Matrix for the seasonal explorer: one row per product, twelve months, each cell with the in-season flag
// and the number of released lots actually harvested in that month.
Function calendar() : Collection
	var $rows : Collection:=[]
	var $p : 4D.Entity
	For each ($p; ds.Product.all().orderBy("name asc"))
		var $lots : 4D.EntitySelection:=ds.Lot.query("productID = :1 and status = :2"; $p.ID; "released")
		var $cells : Collection:=[]
		var $m : Integer
		For ($m; 1; 12)
			var $harvested : Integer:=0
			var $lot : 4D.Entity
			For each ($lot; $lots)
				$harvested:=$harvested+((Month of($lot.harvestDate)=$m) ? 1 : 0)
			End for each
			$cells.push({month: $m; inSeason: This.inWindow($m; $p.harvestFrom; $p.harvestTo); lots: $harvested})
		End for
		$rows.push({id: $p.ID; name: $p.name; from: $p.harvestFrom; to: $p.harvestTo; cells: $cells})
	End for each
	return $rows

// Seven-day forecast for a supplier's growing region (Open-Meteo, cached three hours).
Function forecastFor($supplier : 4D.Entity) : Object
	return cs.Weather.me.forecast($supplier.lat; $supplier.lon)
