// Controller of the application shell. Business rules live in the service classes; this class gathers the
// user's choice, calls them and presents the outcome in plain words. Every message says what happened.
property coopName; title; crumb; status; globalText; tourTitle; tourText; page; tourStep; theme
property tile1; tile2; tile3; tile4; fxText; weatherText; feedMessage
property orders; order; searchText; ddCategory; products; product; lots; lot; productInfo
property ddCProduct; ddBuyer; suppliers; supplier; supplierInfo; forecastText
property calendar; calendarRow; seasonNote
property orderInfo; planText; actionMessage
property documents; document; docInfo; pdfMessage
property ddTheme; ddLanding; ddCurrency; settingsMessage; aboutText; exportFolder; guiScript; guiStep; guiMarker; selectedOrderID; selectedDocID : Variant

Class constructor()
	This.page:=1
	This.tourStep:=-1
	This.status:=""
	This.globalText:=""
	This.searchText:=""
	This.coopName:="Provenance Food Cooperative (demo)"
	This.crumb:=""
	This.title:=""
	This.productInfo:=""
	This.supplierInfo:=""
	This.forecastText:=""
	This.orderInfo:=""
	This.planText:=""
	This.actionMessage:=""
	This.docInfo:=""
	This.pdfMessage:=""
	This.settingsMessage:=""
	This.fxText:=""
	This.weatherText:=""
	This.feedMessage:=""
	This.seasonNote:=""
	This.aboutText:=""
	This.exportFolder:=Folder(fk desktop folder).folder("Provenance PDFs")
	This.orders:=[]
	This.products:=[]
	This.lots:=[]
	This.suppliers:=[]
	This.calendar:=[]
	This.documents:=[]

// --------------------------------------------------------------- events
Function onFormEvent($event : Object)
	var $name : Text:=String($event.objectName)
	Case of
		: ($event.code=On Load)
			This.start()
		: ($event.code=On Timer)
			This.guiTick()
		: ($event.code=On Close Box)
			CANCEL
		: ($event.code=On Clicked)
			This.clicked($name)
		: ($event.code=On Data Change)
			This.changed($name)
		: ($event.code=On Selection Change)
			This.selected($name)
		: ($event.code=On Double Clicked)
			This.opened($name)
	End case

Function start()
	var $prefs : Object:=cs.Prefs.me.data()
	This.theme:=String($prefs.theme)
	This.ddTheme:=This.drop(["light"; "dark"]; This.theme)
	This.ddLanding:=This.drop(["Overview"; "Exchange"; "Suppliers"; "Seasons"; "Orders"; "Documents"; "Settings"]; "Overview")
	This.ddLanding.index:=Num($prefs.landingPage)
	This.ddLanding.currentValue:=This.ddLanding.values[This.ddLanding.index]
	This.ddCurrency:=This.drop(["EUR"; "GBP"; "USD"]; String($prefs.displayCurrency))
	This.ddCategory:=This.drop(cs.SearchService.me.categories(); "All categories")
	This.ddCProduct:=This.drop(This._productNames(); "")
	This.ddBuyer:=This.drop(This._buyerNames(); "")
	This.applyTheme()
	This.reloadAll()
	This.go(Num($prefs.landingPage)+1)
	This.guiStart()

// Builds a drop-down value: the list, the selected index and its value.
Function drop($values : Collection; $current : Variant) : Object
	var $i : Integer:=$values.indexOf($current)
	$i:=($i<0) ? 0 : $i
	return {values: $values; index: $i; currentValue: ($values.length>0) ? $values[$i] : ""}

Function choice($drop : Object) : Text
	If ($drop=Null) || ($drop.index<0) || ($drop.index>=$drop.values.length)
		return ""
	End if
	return String($drop.values[$drop.index])

Function _productNames() : Collection
	var $names : Collection:=ds.Product.all().orderBy("name asc").extract("name")
	return $names

Function _buyerNames() : Collection
	return ds.Buyer.all().orderBy("name asc").extract("name")

// --------------------------------------------------------------- navigation
Function go($n : Integer)
	This.page:=$n
	FORM GOTO PAGE($n)
	var $names : Collection:=["Overview"; "Exchange"; "Suppliers"; "Seasons"; "Orders"; "Documents"; "Settings"]
	This.title:=$names[$n-1]
	This.crumb:="Provenance › "+$names[$n-1]
	This.reloadPage()
	This.applyTheme()

Function reloadPage()
	Case of
		: (This.page=1)
			This.reloadOverview()
		: (This.page=2)
			This.reloadProducts()
		: (This.page=3)
			This.reloadCompare()
		: (This.page=4)
			This.reloadSeasons()
		: (This.page=5)
			This.reloadOrders()
		: (This.page=6)
			This.reloadDocuments()
		: (This.page=7)
			This.reloadSettings()
	End case

Function reloadAll()
	This.reloadOverview()
	This.reloadOrders()
	This.reloadDocuments()

// --------------------------------------------------------------- clicks
Function clicked($name : Text)
	Case of
		: ($name="nav_1") || ($name="nav_2") || ($name="nav_3") || ($name="nav_4") || ($name="nav_5") || ($name="nav_6") || ($name="nav_7")
			This.go(Num(Substring($name; 5)))
		: ($name="btn_tour")
			This.tour(0)
		: ($name="btn_tourdo")
			This.tourDoIt()
		: ($name="btn_tournext")
			This.tour(This.tourStep+1)
		: ($name="btn_tourback")
			This.tour(This.tourStep-1)
		: ($name="btn_tourend")
			This.tour(-1)
		: ($name="btn_global")
			This.globalSearch()
		: ($name="btn_refresh")
			This.refreshFeeds()
		: ($name="btn_search")
			This.reloadProducts()
		: ($name="btn_compare")
			This.compareSelectedProduct()
		: ($name="btn_off")
			This.enrichSelectedProduct()
		: ($name="btn_recompare")
			This.reloadCompare()
		: ($name="btn_forecast")
			This.forecastSelectedSupplier()
		: ($name="btn_neworder")
			This.newSampleOrder()
		: ($name="btn_confirm")
			This.orderAction("confirm")
		: ($name="btn_allocate")
			This.orderAction("allocate")
		: ($name="btn_dispatch")
			This.orderAction("dispatch")
		: ($name="btn_close")
			This.orderAction("close")
		: ($name="btn_cancel")
			This.orderAction("cancel")
		: ($name="btn_docconf")
			This.issueForSelectedOrder("order-confirmation")
		: ($name="btn_docalloc")
			This.issueForSelectedOrder("allocation-note")
		: ($name="btn_doctrace")
			This.issueForSelectedOrder("traceability-certificate")
		: ($name="btn_pdf")
			This.exportSelectedDocument()
		: ($name="btn_savesettings")
			This.saveSettings()
	End case

Function changed($name : Text)
	Case of
		: ($name="dd_cproduct") || ($name="dd_cbuyer")
			This.reloadCompare()
		: ($name="dd_category")
			This.reloadProducts()
		: ($name="dd_theme")
			This.theme:=This.choice(This.ddTheme)
			This.applyTheme()
	End case

Function selected($name : Text)
	Case of
		: ($name="lb_overview") || ($name="lb_orders_all")
			If (This.order#Null)
				This.selectedOrderID:=This.order.id
			End if
			This.reloadOrderDetail()
		: ($name="lb_products")
			This.reloadLots()
		: ($name="lb_suppliers")
			This.reloadSupplierDetail()
		: ($name="lb_docs")
			If (This.document#Null)
				This.selectedDocID:=This.document.id
			End if
			This.reloadDocumentDetail()
	End case

Function opened($name : Text)
	Case of
		: ($name="lb_overview")
			This.go(5)
		: ($name="lb_products")
			This.compareSelectedProduct()
	End case

// --------------------------------------------------------------- overview
Function reloadOverview()
	This.orders:=This._orderRows(ds.SalesOrder.all().orderBy("orderNo desc"))
	var $openCount : Integer:=0
	var $allocatedKg : Real:=0
	var $o : 4D.Entity
	For each ($o; ds.SalesOrder.query("status = :1 or status = :2 or status = :3"; "confirmed"; "allocated"; "dispatched"))
		$openCount:=$openCount+1
		var $line : 4D.Entity
		For each ($line; $o.lines)
			$allocatedKg:=$allocatedKg+cs.AllocationService.me.allocatedKg($line)
		End for each
	End for each
	var $free : Real:=0
	var $lot : 4D.Entity
	For each ($lot; ds.Lot.query("status = :1"; "released"))
		$free:=$free+cs.AllocationService.me.available($lot)
	End for each
	var $infeasible : Integer:=0
	For each ($o; ds.SalesOrder.query("status = :1"; "confirmed"))
		If (cs.AllocationService.me.plan($o).feasible=False)
			$infeasible:=$infeasible+1
		End if
	End for each
	var $quarantined : Integer:=ds.Lot.query("status = :1"; "quarantined").length
	This.tile1:=String($openCount)
	This.tile2:=String(Round($allocatedKg; 0); "#,##0")+" kg"
	This.tile3:=String(Round($free; 0))+" kg"
	This.tile4:=String($infeasible+$quarantined)
	If (This.fxText="") || (This.fxText=Null)
		This.fxText:="Press 'Refresh external feeds' to fetch the current EUR reference rates from the Frankfurter API."
	End if
	If (This.weatherText="") || (This.weatherText=Null)
		This.weatherText:="Open-Meteo forecast for a supplier region appears here after a refresh."
	End if

// Frankfurter (rates) and Open-Meteo (forecast for the largest supplier) — live requests, with cache fallback.
Function refreshFeeds()
	var $usd : Object:=cs.FxService.me.rate("USD")
	var $gbp : Object:=cs.FxService.me.rate("GBP")
	This.fxText:=This._rateLine("USD"; $usd)+"\r"+This._rateLine("GBP"; $gbp)
	var $supplier : 4D.Entity:=ds.Supplier.query("code = :1"; "SUP-NL-01").first()
	var $wx : Object:=cs.Weather.me.forecast($supplier.lat; $supplier.lon)
	If ($wx.success)
		var $text : Text:="Westland glasshouse region, next 7 days ("+$wx.source+", "+$wx.retrievedAt+(($wx.fromCache) ? ", cached" : "")+"):"
		var $day : Object
		For each ($day; $wx.days)
			$text:=$text+"\r"+$day.date+"   "+String(Round($day.tminC; 0))+" to "+String(Round($day.tmaxC; 0))+" °C   rain "+String(Round($day.rainMm; 1))+" mm"
		End for each
		This.weatherText:=$text
	Else
		This.weatherText:="Weather unavailable: "+$wx.message
	End if
	This.feedMessage:="Feeds refreshed "+cs.Clock.me.stamp()+". Business records are unaffected by feed status."

Function _rateLine($code : Text; $r : Object) : Text
	If ($r.success#True)
		return "EUR → "+$code+": unavailable. "+String($r.message)
	End if
	return "EUR → "+$code+": "+String($r.rate; "0.0000")+"  (rates of "+$r.rateDate+", "+$r.source+(($r.fromCache) ? ", cached" : "")+")"

// --------------------------------------------------------------- exchange
Function reloadProducts()
	This.products:=cs.SearchService.me.products(This.searchText; This.choice(This.ddCategory))
	This.lots:=[]
	This.productInfo:=String(This.products.length)+" product(s) match. Select one to see its lots and the open-order demand."

Function reloadLots()
	If (This.product=Null)
		return
	End if
	This.lots:=cs.SearchService.me.lots({productID: This.product.id; sort: "harvest"})
	var $p : 4D.Entity:=ds.Product.get(This.product.id)
	var $demand : Real:=0
	var $line : 4D.Entity
	For each ($line; ds.OrderLine.query("productID = :1 and salesOrder.status = :2"; $p.ID; "confirmed"))
		$demand:=$demand+$line.quantityKg
	End for each
	This.productInfo:=$p.name+"\r"+"Category: "+$p.category+"\r"+"Brand: "+(($p.brand="") ? "none (fresh or bulk)" : $p.brand)+"\r"+"Barcode: "+(($p.gtin="") ? "none" : $p.gtin)+"\r"+"List price: "+cs.Money.me.eur($p.listPriceEUR)+"/kg\r"+"Harvest window: month "+String($p.harvestFrom)+" to "+String($p.harvestTo)+"\r"+"Open demand (confirmed orders): "+cs.Money.me.kg($demand)+"\r"+"Open Food Facts: "+(($p.offStatus="") ? "not yet enriched" : $p.offStatus+" · "+$p.offRetrievedAt)

Function compareSelectedProduct()
	If (This.product=Null)
		This.productInfo:="Select a product first."
		return
	End if
	This.ddCProduct:=This.drop(This._productNames(); This.product.name)
	This.go(3)

Function enrichSelectedProduct()
	If (This.product=Null)
		This.productInfo:="Select a product first."
		return
	End if
	var $r : Object:=cs.FoodFacts.me.enrich(ds.Product.get(This.product.id))
	This.productInfo:=String($r.message)+"\r"+"Source: "+String($r.source)
	This.reloadLots()

Function globalSearch()
	var $hits : Collection:=cs.SearchService.me.global(This.globalText)
	This.go(2)
	var $lines : Text:=String($hits.length)+" result(s) for '"+This.globalText+"':"
	var $h : Object
	For each ($h; $hits)
		$lines:=$lines+"\r"+$h.kind+": "+$h.label+"  ("+$h.detail+")"
	End for each
	This.productInfo:=$lines

// --------------------------------------------------------------- suppliers
Function reloadCompare()
	var $product : 4D.Entity:=ds.Product.query("name = :1"; This.choice(This.ddCProduct)).first()
	var $buyer : 4D.Entity:=ds.Buyer.query("name = :1"; This.choice(This.ddBuyer)).first()
	If ($product=Null)
		This.suppliers:=[]
		This.supplierInfo:="Choose a product to compare its suppliers."
		return
	End if
	This.suppliers:=cs.Sourcing.me.compare($product; $buyer)
	If (This.suppliers.length=0)
		This.supplierInfo:="No released lots of this product: nothing to compare."
	Else
		This.supplier:=This.suppliers[0]
		This.reloadSupplierDetail()
	End if

Function reloadSupplierDetail()
	If (This.supplier=Null)
		return
	End if
	var $s : Object:=This.supplier
	This.supplierInfo:=$s.name+"\r"+"Region: "+$s.region+", "+$s.country+"\r"+"Free stock: "+cs.Money.me.kg($s.freeKg)+" from "+String($s.lots)+" lot(s); grades "+$s.grades+"\r"+"Average price: "+$s.costNote+"\r"+"Deliveries recorded: "+String($s.deliveries)+"; on time "+String(Round($s.onTimeRate*100; 0))+"%; rejected "+String(Round($s.rejectRate*100; 1))+"%\r"+"Distance to buyer: "+String($s.distanceKm)+" km\r"+"Score: "+String($s.score)+" of 100 (price "+String($s.priceScore)+" + on time + low rejection)"
	This.forecastText:="Select 'Seven-day forecast' to fetch the region's weather."

Function forecastSelectedSupplier()
	If (This.supplier=Null)
		This.forecastText:="Select a supplier first."
		return
	End if
	var $sup : 4D.Entity:=ds.Supplier.get(This.supplier.supplierID)
	var $wx : Object:=cs.Sourcing.me.forecastFor($sup)
	If ($wx.success)
		var $text : Text:=$wx.source+"\r"+"Retrieved "+$wx.retrievedAt+(($wx.fromCache) ? " (cached)" : "")
		var $day : Object
		For each ($day; $wx.days)
			$text:=$text+"\r"+$day.date+"  "+String(Round($day.tminC; 1))+" / "+String(Round($day.tmaxC; 1))+" °C  rain "+String(Round($day.rainMm; 1))+" mm"
		End for each
		This.forecastText:=$text
	Else
		This.forecastText:="Forecast unavailable: "+$wx.message
	End if

// --------------------------------------------------------------- seasons
Function reloadSeasons()
	var $rows : Collection:=[]
	var $r : Object
	For each ($r; cs.Sourcing.me.calendar())
		var $row : Object:={name: $r.name; id: $r.id}
		var $cell : Object
		For each ($cell; $r.cells)
			var $mark : Text:=$cell.inSeason ? "●" : "·"
			$row["m"+String($cell.month)]:=$mark+((Num($cell.lots)>0) ? " "+String($cell.lots) : "")
		End for each
		$rows.push($row)
	End for each
	This.calendar:=$rows
	This.seasonNote:="● in harvest window   · outside it   Number = released lots harvested that month (2026).\r"+"Harvest windows wrap over the new year: navel oranges run November to May, so their window is 11–5.\r"+"A product can have stock in months outside its window only through lots that were harvested in another month and remain unallocated."

// --------------------------------------------------------------- orders
Function _orderRows($selection : 4D.EntitySelection) : Collection
	var $rows : Collection:=[]
	var $o : 4D.Entity
	For each ($o; $selection)
		var $totals : Object:=cs.OrderService.me.totals($o)
		$rows.push({id: $o.ID; orderNo: $o.orderNo; buyer: $o.buyer.name; status: $o.status; requestedDate: cs.Clock.me.isoDate($o.requestedDate); kg: cs.Money.me.kg($totals.requestedKg); totalEUR: cs.Money.me.eur($totals.subtotalEUR)})
	End for each
	return $rows

Function reloadOrders()
	This.orders:=This._orderRows(ds.SalesOrder.all().orderBy("orderNo desc"))
	If (This.order=Null) && (This.orders.length>0)
		This.order:=This.orders[0]
	End if
	If (This.order#Null) && (Num(This.selectedOrderID)<=0)
		This.selectedOrderID:=This.order.id
	End if
	This.reloadOrderDetail()

// The selection is kept as an ID, not read from the list box row: reloading a list resets its current row,
// which would otherwise clear the selection between two clicks.
Function selectedOrder() : 4D.Entity
	If (Num(This.selectedOrderID)<=0)
		return Null
	End if
	return ds.SalesOrder.get(Num(This.selectedOrderID))

Function reloadOrderDetail()
	var $o : 4D.Entity:=This.selectedOrder()
	If ($o=Null)
		This.orderInfo:="No order selected."
		This.planText:=""
		return
	End if
	var $t : Object:=cs.OrderService.me.totals($o)
	var $lines : Text:=$o.orderNo+" · "+$o.buyer.name+" ("+$o.buyer.city+", "+$o.buyer.country+")\r"+"Status: "+$o.status+" · revision "+String($o.revision)+"\r"+"Requested delivery: "+cs.Clock.me.isoDate($o.requestedDate)+"\r"+"Total (EUR, excl. tax): "+cs.Money.me.eur($t.subtotalEUR)+"\r"+"Requested "+cs.Money.me.kg($t.requestedKg)+", allocated "+cs.Money.me.kg($t.allocatedKg)+"\r"
	If ($t.displayAmount>0)
		$lines:=$lines+"Indicative "+$o.currency+": "+cs.Money.me.format($t.displayAmount; $o.currency)+" at "+String($o.fxRate; "0.0000")+" ("+$o.fxSource+")\r"
	Else
		$lines:=$lines+"Currency: EUR only (no exchange rate in force)\r"
	End if
	var $line : 4D.Entity
	For each ($line; $o.lines.orderBy("position asc"))
		$lines:=$lines+"\r"+String($line.position)+". "+$line.product.name+"  "+cs.Money.me.kg($line.quantityKg)+" at "+cs.Money.me.eur($line.unitPriceEUR)+"/kg"+(($line.substitute#Null) ? "  (substitute: "+$line.substitute.name+")" : "")+"\r   allocated "+cs.Money.me.kg(cs.AllocationService.me.allocatedKg($line))
	End for each
	This.orderInfo:=$lines
	If ($o.status="confirmed") || ($o.status="allocated")
		var $plan : Object:=cs.AllocationService.me.plan($o)
		var $text : Text:=$o.status="allocated" ? "Allocation is complete." : "Allocation plan (read-only):"
		var $pl : Object
		For each ($pl; $plan.lines)
			$text:=$text+"\r"+"Line "+String($pl.position)+" "+$pl.productName+": "
			If ($pl.picks.length=0)
				$text:=$text+"no free stock"
			End if
			var $pick : Object
			For each ($pick; $pl.picks)
				$text:=$text+$pick.lotNo+" "+cs.Money.me.kg($pick.kg)+($pick.substituted ? " (substitute)" : "")+"; "
			End for each
		End for each
		If ($plan.feasible=False)
			var $short : Object
			For each ($short; $plan.shortfalls)
				$text:=$text+"\r"+"SHORTFALL: "+$short.productName+" "+cs.Money.me.kg($short.shortKg)
			End for each
		End if
		This.planText:=$text
	Else
		This.planText:=""
	End if

Function orderAction($action : Text)
	var $o : 4D.Entity:=This.selectedOrder()
	If ($o=Null)
		This.actionMessage:="Select an order first."
		return
	End if
	var $r : Object
	Case of
		: ($action="confirm")
			$r:=cs.OrderService.me.confirm($o)
		: ($action="allocate")
			$r:=cs.AllocationService.me.commit($o)
		: ($action="dispatch")
			$r:=cs.OrderService.me.dispatch($o)
		: ($action="close")
			$r:=cs.OrderService.me.close($o)
		: ($action="cancel")
			$r:=cs.OrderService.me.cancel($o; "Cancelled from the Orders page")
	End case
	This.actionMessage:=($r.success ? "Done. " : "Not done. ")+String($r.message)
	This.reloadOrders()
	This.reloadOverview()

Function newSampleOrder()
	var $buyer : 4D.Entity:=ds.Buyer.query("code = :1"; "BUY-DE-03").first()
	var $selected : 4D.Entity:=This.selectedOrder()
	If ($selected#Null)
		$buyer:=$selected.buyer
	End if
	var $tomatoes : 4D.Entity:=ds.Product.query("name = :1"; "Vine tomatoes").first()
	var $r : Object:=cs.OrderService.me.create($buyer; cs.Clock.me.day()+30; [{productID: $tomatoes.ID; quantityKg: 500; unitPriceEUR: $tomatoes.listPriceEUR}])
	This.actionMessage:=($r.success ? "Done. " : "Not done. ")+String($r.message)
	This.reloadOrders()
	This.reloadOverview()

Function issueForSelectedOrder($kind : Text)
	var $o : 4D.Entity:=This.selectedOrder()
	If ($o=Null)
		This.actionMessage:="Select an order first."
		return
	End if
	var $r : Object:=cs.DocumentService.me.issue($o; $kind)
	This.actionMessage:=($r.success ? "Done. " : "Not done. ")+String($r.message)
	This.reloadDocuments()

// --------------------------------------------------------------- documents
Function reloadDocuments()
	var $rows : Collection:=[]
	var $d : 4D.Entity
	For each ($d; ds.IssuedDocument.all().orderBy("docNo desc"))
		$rows.push({id: $d.ID; docNo: $d.docNo; kind: $d.kind; version: $d.version; orderNo: $d.salesOrder.orderNo; issuedAt: $d.issuedAt; hash: Substring($d.contentHash; 1; 16)+"…"})
	End for each
	This.documents:=$rows
	If (This.document=Null) && ($rows.length>0)
		This.document:=$rows[0]
	End if
	If (This.document#Null)
		This.selectedDocID:=This.document.id
	End if
	This.reloadDocumentDetail()

Function reloadDocumentDetail()
	If (Num(This.selectedDocID)<=0)
		This.docInfo:="No document issued yet. Issue one from an order."
		return
	End if
	var $d : 4D.Entity:=ds.IssuedDocument.get(Num(This.selectedDocID))
	var $doc : Object:=JSON Parse($d.payload)
	var $text : Text:=$doc.title+" "+$d.docNo+", version "+String($d.version)+"\r"+"Order "+$doc.orderNo+" · "+$doc.buyer+" ("+$doc.buyerLocation+")\r"+"Issued "+$d.issuedAt+"\r"+"SHA-256 "+$d.contentHash
	var $row : Object
	For each ($row; $doc.rows)
		If ($row.kind="h")
			$text:=$text+"\r\r"+$row.c1
		Else
			$text:=$text+"\r"+$row.c1+"  |  "+$row.c2+"  |  "+$row.c3+"  |  "+$row.c4
		End if
	End for each
	This.docInfo:=$text

Function exportSelectedDocument()
	If (Num(This.selectedDocID)<=0)
		This.pdfMessage:="Select a document first."
		return
	End if
	var $d : 4D.Entity:=ds.IssuedDocument.get(Num(This.selectedDocID))
	var $file : 4D.File:=This.exportFolder.file($d.docNo+".pdf")
	var $r : Object:=cs.DocumentService.me.pdf($d; $file)
	This.pdfMessage:=($r.success ? "PDF written to:\r"+$r.path+"\r"+String($r.pages)+" page(s)." : "PDF not written: "+String($r.message))

// --------------------------------------------------------------- settings
Function reloadSettings()
	var $prefs : Object:=cs.Prefs.me.data()
	This.ddTheme:=This.drop(["light"; "dark"]; String($prefs.theme))
	This.ddLanding:=This.drop(["Overview"; "Exchange"; "Suppliers"; "Seasons"; "Orders"; "Documents"; "Settings"]; "Overview")
	This.ddLanding.index:=Num($prefs.landingPage)
	This.ddLanding.currentValue:=This.ddLanding.values[This.ddLanding.index]
	This.ddCurrency:=This.drop(["EUR"; "GBP"; "USD"]; String($prefs.displayCurrency))
	This.aboutText:="Provenance demonstrates a regional food-supply exchange: product search, supplier comparison, seasonal availability, order allocation with transactional guarantees, and traceable documents.\r\r"+"Business data lives in the 4D data file. Preferences live in the user's preferences folder. External feeds: Open Food Facts, Open-Meteo, Frankfurter. Nothing in the business records depends on them."

Function saveSettings()
	var $prefs : cs.Prefs:=cs.Prefs.me
	$prefs.set("theme"; This.choice(This.ddTheme))
	$prefs.set("landingPage"; This.ddLanding.index)
	$prefs.set("displayCurrency"; This.choice(This.ddCurrency))
	This.theme:=This.choice(This.ddTheme)
	This.applyTheme()
	This.settingsMessage:="Preferences saved to "+$prefs.file.platformPath

// --------------------------------------------------------------- appearance
Function applyTheme()
	var $t : Object:=cs.Theme.me.tokens(String(This.theme))
	// Native widgets (scroll bars, controls) follow the application colour scheme, so the theme is set there too.
	SET APPLICATION COLOR SCHEME(String(This.theme))
	ARRAY TEXT($names; 0)
	FORM GET OBJECTS($names)
	var $i : Integer
	For ($i; 1; Size of array($names))
		var $n : Text:=$names{$i}
		var $prefix : Text:=Substring($n; 1; Position("_"; $n))
		Case of
			: ($n="bg_page")
				OBJECT SET RGB COLORS(*; $n; $t.page; $t.page)
			: ($prefix="side_")
				OBJECT SET RGB COLORS(*; $n; $t.side; $t.side)
			: ($prefix="card_")
				OBJECT SET RGB COLORS(*; $n; $t.line; $t.card)
			: ($prefix="navbar_")
				OBJECT SET RGB COLORS(*; $n; $t.accent; $t.accent)
				OBJECT SET VISIBLE(*; $n; $n=("navbar_"+String(This.page)))
			: ($prefix="navt_")
				OBJECT SET RGB COLORS(*; $n; ($n=("navt_"+String(This.page))) ? $t.sideText : $t.sideMuted; "transparent")
			: ($prefix="stx_")
				OBJECT SET RGB COLORS(*; $n; $t.sideText; "transparent")
			: ($prefix="smu_")
				OBJECT SET RGB COLORS(*; $n; $t.sideMuted; "transparent")
			: ($prefix="tx_")
				OBJECT SET RGB COLORS(*; $n; $t.ink; "transparent")
			: ($prefix="mu_")
				OBJECT SET RGB COLORS(*; $n; $t.muted; "transparent")
			: ($prefix="ac_")
				OBJECT SET RGB COLORS(*; $n; $t.accent; "transparent")
			: ($prefix="lb_")
				OBJECT SET RGB COLORS(*; $n; $t.ink; $t.card)
		End case
	End for

// --------------------------------------------------------------- guided walkthrough
Function tour($step : Integer)
	var $steps : Collection:=cs.Tour.me.steps()
	If ($step<0) || ($step>=$steps.length)
		This.tourStep:=-1
		This.tourTitle:=""
		This.tourText:="Guided walkthrough ended. Press 'Guided walkthrough' to start again."
		return
	End if
	This.tourStep:=$step
	var $s : Object:=$steps[$step]
	This.tourTitle:=$s.title
	This.tourText:=$s.text
	This.go($s.page)

// --------------------------------------------------------------- "Do it for me"
// Performs the current walkthrough step through the same functions the buttons call.
// Every step reports the real outcome; a refusal (step 6) is the expected result, not a failure.
Function tourDoIt()
	If (This.tourStep<0)
		This.tourText:="Press 'Guided walkthrough' first."
		return
	End if
	var $result : Text:=This.runTourStep(This.tourStep)
	This.status:=$result
	This.tourText:=cs.Tour.me.steps()[This.tourStep].text+"\r\rDone: "+$result

Function runTourStep($step : Integer) : Text
	Case of
		: ($step=1)
			This.searchText:="passata"
			This.reloadProducts()
			This.product:=(This.products.length>0) ? This.products[0] : Null
			This.reloadLots()
			return "Found "+String(This.products.length)+" product(s) for 'passata'; "+String(This.lots.length)+" lot(s) listed."
		: ($step=2)
			This.product:=(This.products.length>0) ? This.products[0] : Null
			This.enrichSelectedProduct()
			return "Open Food Facts lookup run for "+This.product.name+": "+Substring(This.productInfo; 1; 160)
		: ($step=3)
			This.ddCProduct:=This.drop(This._productNames(); "Processing tomatoes for passata")
			This.ddBuyer:=This.drop(This._buyerNames(); "Rheinland Gastro")
			This.reloadCompare()
			If (This.suppliers.length=0)
				return "No released lots to compare."
			End if
			return "Compared "+String(This.suppliers.length)+" supplier(s); top score: "+This.suppliers[0].name+" ("+String(This.suppliers[0].score)+")."
		: ($step=4)
			This.reloadSeasons()
			return "Seasonal calendar built for "+String(This.calendar.length)+" product(s)."
		: ($step=5)
			This.selectOrderNumber("ORD-2026-0004")
			This.orderAction("allocate")
			return This.actionMessage
		: ($step=6)
			This.selectOrderNumber("ORD-2026-0002")
			This.issueForSelectedOrder("traceability-certificate")
			This.document:=This.documents[0]
			This.selectedDocID:=This.document.id
			This.exportSelectedDocument()
			return This.pdfMessage
		: ($step=7)
			This.ddTheme:=This.drop(["light"; "dark"]; "dark")
			This.saveSettings()
			return This.settingsMessage
		Else
			return "This step has no automated action."
	End case

Function selectOrderNumber($orderNo : Text)
	This.reloadOrders()
	var $row : Object
	For each ($row; This.orders)
		If ($row.orderNo=$orderNo)
			This.order:=$row
			This.selectedOrderID:=$row.id
		End if
	End for each
	This.reloadOrderDetail()

// --------------------------------------------------------------- test mode (GUI driver)
// Runs only when the driver has written Evidence/gui/script.json. Each command calls the same function
// that a button or list click calls (clicked, go, tour, runTourStep). A "shot" command writes a marker and
// waits until the driver has captured the window and removed the marker. It is not a mouse or keyboard test.
Function guiStart()
	If (Not(File("/PACKAGE/Evidence/gui/script.json").exists))
		return
	End if
	This.guiScript:=JSON Parse(File("/PACKAGE/Evidence/gui/script.json").getText())
	This.guiStep:=0
	This.guiMarker:=""
	This.exportFolder:=Folder("/PACKAGE/Evidence/gui/pdf")
	SET TIMER(30)

Function guiTick()
	If (This.guiScript=Null)
		SET TIMER(0)
		return
	End if
	If (This.guiMarker#"") && (File(String(This.guiMarker)).exists)
		return
	End if
	This.guiMarker:=""
	If (This.guiStep>=This.guiScript.length)
		SET TIMER(0)
		File("/PACKAGE/Evidence/gui/script.done").setText("finished at step "+String(This.guiStep)+"\n")
		return
	End if
	var $cmd : Text:=String(This.guiScript[This.guiStep])
	This.guiStep:=This.guiStep+1
	This.guiRun($cmd)

Function guiRun($cmd : Text)
	var $parts : Collection:=Split string($cmd; ":")
	var $arg : Text:=(($parts.length>1) ? String($parts[1]) : "")
	Case of
		: ($parts[0]="page")
			This.go(Num($arg))
		: ($parts[0]="theme")
			This.theme:=$arg
			This.ddTheme:=This.drop(["light"; "dark"]; $arg)
			This.applyTheme()
		: ($parts[0]="click")
			This.clicked($arg)
		: ($parts[0]="select")
			This.selectOrderNumber($arg)
		: ($parts[0]="product")
			This.searchText:=$arg
			This.reloadProducts()
			This.product:=(This.products.length>0) ? This.products[0] : Null
			This.reloadLots()
		: ($parts[0]="docfirst")
			This.reloadDocuments()
			This.document:=This.documents[0]
			This.selectedDocID:=This.document.id
			This.reloadDocumentDetail()
		: ($parts[0]="tour")
			This.tour(Num($arg))
		: ($parts[0]="shot")
			Folder("/PACKAGE/Evidence/gui/markers").create()
			This.guiMarker:="/PACKAGE/Evidence/gui/markers/"+$arg+".ready"
			File(String(This.guiMarker)).setText($arg+"\n")
	End case

