// Search over persisted records. Results carry live stock figures (computed from lots and allocations)
// so that a hit leads directly to a decision: compare suppliers, allocate, or open the order.
singleton Class constructor()

Function categories() : Collection
	var $names : Collection:=ds.Product.all().extract("category")
	var $unique : Collection:=[]
	var $name : Text
	For each ($name; $names)
		If ($unique.indexOf($name)<0)
			$unique.push($name)
		End if
	End for each
	$unique.sort()
	return ["All categories"].combine($unique)

Function products($text : Text; $category : Text) : Collection
	var $q : 4D.EntitySelection:=ds.Product.all()
	If (Length($text)>0)
		$q:=ds.Product.query("name = :1 or brand = :1 or category = :1"; "@"+$text+"@")
	End if
	If (Length($category)>0) && ($category#"All categories")
		$q:=$q.query("category = :1"; $category)
	End if
	var $out : Collection:=[]
	var $p : 4D.Entity
	For each ($p; $q.orderBy("name asc"))
		$out.push(This.productRow($p))
	End for each
	return $out

Function productRow($p : 4D.Entity) : Object
	var $lots : 4D.EntitySelection:=ds.Lot.query("productID = :1 and status = :2"; $p.ID; "released")
	var $free : Real:=0
	var $best : Real:=0
	var $lot : 4D.Entity
	For each ($lot; $lots)
		$free:=$free+cs.AllocationService.me.available($lot)
		If ($lot.unitCostEUR>0) && (($best=0) || ($lot.unitCostEUR<$best))
			$best:=$lot.unitCostEUR
		End if
	End for each
	return {id: $p.ID; gtin: $p.gtin; name: $p.name; category: $p.category; brand: $p.brand; listPriceEUR: $p.listPriceEUR; freeKg: Round($free; 1); lotCount: $lots.length; bestCostEUR: $best; offStatus: $p.offStatus}

// Lots matching the filter. $filter keys (all optional): text, productID, grade, supplierID, minKg, harvestFrom, harvestTo, status, sort.
Function lots($filter : Object) : Collection
	var $q : 4D.EntitySelection:=ds.Lot.all()
	If (Length(String($filter.text))>0)
		$q:=$q.query("lotNo = :1"; "@"+String($filter.text)+"@")
	End if
	If (Num($filter.productID)>0)
		$q:=$q.query("productID = :1"; Num($filter.productID))
	End if
	If (Num($filter.supplierID)>0)
		$q:=$q.query("supplierID = :1"; Num($filter.supplierID))
	End if
	If (Length(String($filter.grade))>0)
		$q:=$q.query("grade = :1"; String($filter.grade))
	End if
	If (Length(String($filter.status))>0)
		$q:=$q.query("status = :1"; String($filter.status))
	End if
	If (Num($filter.minKg)>0)
		$q:=$q.query("quantityKg >= :1"; Num($filter.minKg))
	End if
	If (Value type($filter.harvestFrom)=Is date) && ($filter.harvestFrom#!00-00-00!)
		$q:=$q.query("harvestDate >= :1"; $filter.harvestFrom)
	End if
	If (Value type($filter.harvestTo)=Is date) && ($filter.harvestTo#!00-00-00!)
		$q:=$q.query("harvestDate <= :1"; $filter.harvestTo)
	End if
	var $order : Text:="lotNo asc"
	Case of
		: (String($filter.sort)="harvest")
			$order:="harvestDate desc, lotNo asc"
		: (String($filter.sort)="price")
			$order:="unitCostEUR asc, lotNo asc"
		: (String($filter.sort)="volume")
			$order:="quantityKg desc, lotNo asc"
	End case
	var $out : Collection:=[]
	var $lot : 4D.Entity
	For each ($lot; $q.orderBy($order))
		$out.push({id: $lot.ID; lotNo: $lot.lotNo; productID: $lot.productID; product: $lot.product.name; supplierID: $lot.supplierID; supplier: $lot.supplier.name; region: $lot.supplier.region; harvestDate: cs.Clock.me.isoDate($lot.harvestDate); grade: $lot.grade; quantityKg: $lot.quantityKg; freeKg: cs.AllocationService.me.available($lot); unitCostEUR: $lot.unitCostEUR; status: $lot.status})
	End for each
	return $out

// Cross-entity search: suppliers, products, lots, buyers and orders matching a fragment of text.
Function global($text : Text) : Collection
	var $hits : Collection:=[]
	If (Length($text)<2)
		return $hits
	End if
	var $pattern : Text:="@"+$text+"@"
	var $s : 4D.Entity
	For each ($s; ds.Supplier.query("name = :1 or code = :1 or region = :1"; $pattern))
		$hits.push({kind: "Supplier"; label: $s.name; detail: $s.region+", "+$s.country; id: $s.ID})
	End for each
	var $p : 4D.Entity
	For each ($p; ds.Product.query("name = :1 or brand = :1 or gtin = :1"; $pattern))
		$hits.push({kind: "Product"; label: $p.name; detail: $p.category; id: $p.ID})
	End for each
	var $l : 4D.Entity
	For each ($l; ds.Lot.query("lotNo = :1"; $pattern))
		$hits.push({kind: "Lot"; label: $l.lotNo; detail: $l.product.name+" from "+$l.supplier.name; id: $l.ID})
	End for each
	var $b : 4D.Entity
	For each ($b; ds.Buyer.query("name = :1 or city = :1"; $pattern))
		$hits.push({kind: "Buyer"; label: $b.name; detail: $b.city+", "+$b.country; id: $b.ID})
	End for each
	var $o : 4D.Entity
	For each ($o; ds.SalesOrder.query("orderNo = :1"; $pattern))
		$hits.push({kind: "Order"; label: $o.orderNo; detail: $o.buyer.name+" · "+$o.status; id: $o.ID})
	End for each
	return $hits
