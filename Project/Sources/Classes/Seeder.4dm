// Deterministic synthetic demonstration data. The seed runs through the same services a user would call
// (create, confirm, allocate, dispatch, close, cancel, issue), so the demonstration data is itself a test of
// the workflows. It is all-or-nothing and runs only into an empty data file: existing data is never changed.
singleton Class constructor()

Function run() : Object
	If (ds.Supplier.all().length>0)
		return {success: True; skipped: True; message: "Demonstration data is already present; nothing was changed."}
	End if
	cs.Clock.me.freeze("2026-12-26T09:00:00")
	var $result : Object:=cs.Db.me.atomic(Formula(cs.Seeder.me._seed()))
	cs.Clock.me.unfreeze()
	return $result

Function _seed() : Object
	var $suppliers : Collection:=[\
		{code: "SUP-NL-01"; name: "Westland Glasshouse Co-op (demo)"; region: "Westland"; country: "NL"; lat: 52.01; lon: 4.22}; \
		{code: "SUP-ES-02"; name: "Murcia Citrus Growers (demo)"; region: "Murcia"; country: "ES"; lat: 37.99; lon: -1.13}; \
		{code: "SUP-IT-03"; name: "Emilia Tomato Cooperative (demo)"; region: "Emilia-Romagna"; country: "IT"; lat: 44.65; lon: 10.93}; \
		{code: "SUP-DE-04"; name: "Altes Land Orchards (demo)"; region: "Altes Land"; country: "DE"; lat: 53.52; lon: 9.67}; \
		{code: "SUP-PL-05"; name: "Lublin Grain & Oilseed (demo)"; region: "Lublin"; country: "PL"; lat: 51.25; lon: 22.57}; \
		{code: "SUP-FR-06"; name: "Perigord Hazelnut Estate (demo)"; region: "Nouvelle-Aquitaine"; country: "FR"; lat: 45.18; lon: 0.72}]
	var $products : Collection:=[\
		{gtin: "8005110630408"; name: "Processing tomatoes for passata"; category: "Preserves"; brand: "Mutti"; from: 7; to: 10; price: 0.62}; \
		{gtin: "3254691592086"; name: "Cloudy apples for pressing"; category: "Beverages"; brand: "Pressade"; from: 9; to: 11; price: 0.31}; \
		{gtin: ""; name: "Vine tomatoes"; category: "Fresh produce"; brand: ""; from: 6; to: 10; price: 2.90}; \
		{gtin: ""; name: "Navel oranges"; category: "Citrus"; brand: ""; from: 11; to: 5; price: 1.40}; \
		{gtin: ""; name: "Milling wheat"; category: "Grain"; brand: ""; from: 7; to: 8; price: 0.24}; \
		{gtin: ""; name: "Hazelnuts in shell"; category: "Nuts"; brand: ""; from: 8; to: 10; price: 6.80}]
	var $buyers : Collection:=[\
		{code: "BUY-GB-01"; name: "Harbour Street Kitchens"; city: "London"; country: "GB"; lat: 51.51; lon: -0.13}; \
		{code: "BUY-US-02"; name: "Cascade Grocers"; city: "Portland"; country: "US"; lat: 45.52; lon: -122.68}; \
		{code: "BUY-DE-03"; name: "Rheinland Gastro"; city: "Koeln"; country: "DE"; lat: 50.94; lon: 6.96}; \
		{code: "BUY-NL-04"; name: "Delft Bakery Supply"; city: "Delft"; country: "NL"; lat: 52.01; lon: 4.36}; \
		{code: "BUY-FR-05"; name: "Lyon Canteen Group"; city: "Lyon"; country: "FR"; lat: 45.76; lon: 4.84}; \
		{code: "BUY-PL-06"; name: "Warsaw Distribution Hub"; city: "Warsaw"; country: "PL"; lat: 52.23; lon: 21.01}]
	var $item : Object
	For each ($item; $suppliers)
		var $s : 4D.Entity:=ds.Supplier.new()
		$s.code:=$item.code
		$s.name:=$item.name
		$s.region:=$item.region
		$s.country:=$item.country
		$s.lat:=$item.lat
		$s.lon:=$item.lon
		var $st : Object:=cs.Db.me.check($s.save(); "supplier")
		If ($st.success#True)
			return $st
		End if
	End for each
	var $p : Object
	var $pi : Integer:=0
	For each ($p; $products)
		$pi:=$pi+1
		var $prod : 4D.Entity:=ds.Product.new()
		$prod.gtin:=$p.gtin
		$prod.name:=$p.name
		$prod.category:=$p.category
		$prod.brand:=$p.brand
		$prod.harvestFrom:=$p.from
		$prod.harvestTo:=$p.to
		$prod.listPriceEUR:=$p.price
		$prod.offStatus:=""
		$prod.offRetrievedAt:=""
		$prod.nutriscore:=""
		var $pst : Object:=cs.Db.me.check($prod.save(); "product")
		If ($pst.success#True)
			return $pst
		End if
	End for each
	For each ($item; $buyers)
		var $b : 4D.Entity:=ds.Buyer.new()
		$b.code:=$item.code
		$b.name:=$item.name
		$b.city:=$item.city
		$b.country:=$item.country
		$b.lat:=$item.lat
		$b.lon:=$item.lon
		var $bst : Object:=cs.Db.me.check($b.save(); "buyer")
		If ($bst.success#True)
			return $bst
		End if
	End for each

	// 24 lots: product and supplier rotate deterministically; harvest months stay inside each product's window.
	var $i : Integer
	For ($i; 1; 24)
		var $pd : Object:=$products[($i-1)%6]
		var $supplierCode : Text:=$suppliers[(($i*5)%6)].code
		var $sup : 4D.Entity:=ds.Supplier.query("code = :1"; $supplierCode).first()
		var $prd : 4D.Entity:=ds.Product.query("name = :1"; $pd.name).first()
		var $span : Integer:=((($pd.to-$pd.from)+12)%12)+1
		var $month : Integer:=(($pd.from-1+($i%$span))%12)+1
		var $harvest : Date:=Add to date(!2026-01-01!; 0; $month-1; 4+($i%20))
		var $lot : 4D.Entity:=ds.Lot.new()
		$lot.lotNo:="LOT-"+String($i; "000")
		$lot.supplier:=$sup
		$lot.product:=$prd
		$lot.harvestDate:=$harvest
		$lot.grade:=["A"; "A"; "B"; "C"][$i%4]
		$lot.quantityKg:=900+((($i*331)%26)*100)
		$lot.unitCostEUR:=Round($pd.price*0.8*(1+(($i%4)*0.03)); 2)
		$lot.status:=($i=5) ? "quarantined" : "released"
		$lot.receivedDate:=Add to date($harvest; 0; 0; 3)
		var $lst : Object:=cs.Db.me.check($lot.save(); "lot")
		If ($lst.success#True)
			return $lst
		End if
		var $d : 4D.Entity:=ds.Delivery.new()
		$d.lot:=$lot
		$d.receivedDate:=$lot.receivedDate
		$d.receivedKg:=Round($lot.quantityKg*0.985; 1)
		$d.rejectedKg:=Round($lot.quantityKg*0.005*($i%3); 1)
		$d.onTime:=(($i%5)#0)
		var $dst : Object:=cs.Db.me.check($d.save(); "delivery")
		If ($dst.success#True)
			return $dst
		End if
	End for
	var $cc : Object:=This._orders()
	If ($cc.success#True)
		return $cc
	End if
	return {success: True; message: "Demonstration data created: 6 suppliers, 6 products, 24 lots, 6 buyers, 12 orders."; counts: {suppliers: 6; products: 6; lots: 24; buyers: 6; orders: 12}}

// Twelve orders in different lifecycle states, each reached through the production services.
Function _orders() : Object
	var $plan : Collection:=[\
		{buyer: "BUY-GB-01"; month: 1; lines: [{p: 3; kg: 800}]; step: "closed"; docs: ["order-confirmation"; "traceability-certificate"]}; \
		{buyer: "BUY-US-02"; month: 1; lines: [{p: 2; kg: 1200}; {p: 4; kg: 600}]; step: "dispatched"; docs: ["order-confirmation"; "allocation-note"]}; \
		{buyer: "BUY-DE-03"; month: 2; lines: [{p: 1; kg: 500}; {p: 6; kg: 150}]; step: "allocated"; docs: ["allocation-note"]}; \
		{buyer: "BUY-NL-04"; month: 2; lines: [{p: 5; kg: 9000}]; step: "confirmed"; docs: []}; \
		{buyer: "BUY-FR-05"; month: 3; lines: [{p: 4; kg: 400}]; step: "draft"; docs: []}; \
		{buyer: "BUY-PL-06"; month: 3; lines: [{p: 3; kg: 300}]; step: "cancelled"; docs: []}; \
		{buyer: "BUY-GB-01"; month: 3; lines: [{p: 6; kg: 220}]; step: "allocated"; docs: ["traceability-certificate"]}; \
		{buyer: "BUY-US-02"; month: 4; lines: [{p: 1; kg: 2000; sub: 2}]; step: "allocated"; docs: ["allocation-note"]}; \
		{buyer: "BUY-DE-03"; month: 4; lines: [{p: 2; kg: 700}]; step: "closed"; docs: ["traceability-certificate"]}; \
		{buyer: "BUY-NL-04"; month: 5; lines: [{p: 6; kg: 400}]; step: "dispatched"; docs: []}; \
		{buyer: "BUY-FR-05"; month: 5; lines: [{p: 3; kg: 1000; sub: 1}]; step: "allocated"; docs: ["allocation-note"]}; \
		{buyer: "BUY-PL-06"; month: 6; lines: [{p: 5; kg: 1500}]; step: "closed"; docs: ["order-confirmation"]}]
	var $products_names : Collection:=["Processing tomatoes for passata"; "Cloudy apples for pressing"; "Vine tomatoes"; "Navel oranges"; "Milling wheat"; "Hazelnuts in shell"]
	var $n : Integer
	For ($n; 0; $plan.length-1)
		var $spec : Object:=$plan[$n]
		var $buyer : 4D.Entity:=ds.Buyer.query("code = :1"; $spec.buyer).first()
		var $lines : Collection:=[]
		var $l : Object
		For each ($l; $spec.lines)
			var $product : 4D.Entity:=ds.Product.query("name = :1"; $products_names[$l.p-1]).first()
			var $entry : Object:={productID: $product.ID; quantityKg: $l.kg; unitPriceEUR: $product.listPriceEUR}
			If (Num($l.sub)>0)
				$entry.substituteProductID:=ds.Product.query("name = :1"; $products_names[$l.sub-1]).first().ID
			End if
			$lines.push($entry)
		End for each
		var $created : Object:=cs.OrderService.me._create($buyer; Add to date(!2027-01-01!; 0; $spec.month-1; 10+$n); $lines)
		If ($created.success#True)
			return $created
		End if
		var $order : 4D.Entity:=ds.SalesOrder.get($created.orderID)
		var $moved : Object:={success: True}
		Case of
			: ($spec.step="draft")
				$moved:={success: True}
			: ($spec.step="cancelled")
				$moved:=cs.OrderService.me._move($order; "confirmed"; {success: False; message: "offline seed"})
				If ($moved.success)
					$moved:=cs.OrderService.me._move($order; "cancelled"; {reason: "Buyer withdrew the request"})
				End if
			Else
				$moved:=cs.OrderService.me._move($order; "confirmed"; {success: False; message: "offline seed"})
				If ($moved.success) && ($spec.step="confirmed")
					// A quantity no lot can cover: the allocation is refused and nothing changes.
					var $refused : Object:=cs.AllocationService.me._commit($order)
					If ($refused.success)
						$moved:={success: False; message: "The shortfall order was unexpectedly allocated."}
					End if
				End if
				If ($moved.success) && ($spec.step#"confirmed")
					$moved:=cs.AllocationService.me._commit($order)
				End if
				If ($moved.success) && (($spec.step="dispatched") || ($spec.step="closed"))
					$moved:=cs.OrderService.me._move($order; "dispatched"; Null)
				End if
				If ($moved.success) && ($spec.step="closed")
					$moved:=cs.OrderService.me._move($order; "closed"; Null)
				End if
		End case
		If ($moved.success#True)
			return {success: False; message: "Seed order "+String($n+1)+" failed: "+String($moved.message)}
		End if
		var $docKind : Text
		For each ($docKind; $spec.docs)
			var $issued : Object:=cs.DocumentService.me._issue($order; $docKind)
			If ($issued.success#True)
				return {success: False; message: "Seed document failed: "+String($issued.message)}
			End if
		End for each
	End for
	return {success: True}
