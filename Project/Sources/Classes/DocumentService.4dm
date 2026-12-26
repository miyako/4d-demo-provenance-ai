// Business documents. Content is built from persisted records when a document is issued, then stored as an
// immutable snapshot (payload + SHA-256 digest). Reprints and PDFs render the snapshot, so a later change to
// the order never rewrites a document that was already issued. Each issue is versioned per order and kind.
singleton Class constructor()

Function kinds() : Collection
	return ["order-confirmation"; "allocation-note"; "traceability-certificate"]

Function titleOf($kind : Text) : Text
	Case of
		: ($kind="order-confirmation")
			return "Order confirmation"
		: ($kind="allocation-note")
			return "Allocation note (pick list)"
		: ($kind="traceability-certificate")
			return "Lot traceability certificate"
		Else
			return $kind
	End case

Function issue($order : 4D.Entity; $kind : Text) : Object
	return cs.Db.me.atomic(Formula(cs.DocumentService.me._issue($order; $kind)))

Function _issue($order : 4D.Entity; $kind : Text) : Object
	If (this.kinds().indexOf($kind)<0)
		return {success: False; message: "Unknown document kind "+$kind+"."}
	End if
	Case of
		: ($order.status="draft") || ($order.status="cancelled")
			return {success: False; message: $order.orderNo+" is "+$order.status+"; documents are issued for confirmed orders."}
		: (($kind="allocation-note") || ($kind="traceability-certificate")) && ($order.status="confirmed")
			return {success: False; message: $kind+" needs an allocated order; "+$order.orderNo+" is still confirmed."}
	End case
	var $number : Text:=cs.Db.me.nextCode("DOC")
	var $version : Integer:=ds.IssuedDocument.query("salesOrderID = :1 and kind = :2"; $order.ID; $kind).length+1
	var $doc : Object:=This.build($kind; $order; $number; $version)
	var $payload : Text:=JSON Stringify($doc)
	var $rec : 4D.Entity:=ds.IssuedDocument.new()
	$rec.docNo:=$number
	$rec.kind:=$kind
	$rec.salesOrder:=$order
	$rec.version:=$version
	$rec.issuedAt:=$doc.issuedAt
	$rec.payload:=$payload
	$rec.contentHash:=Generate digest($payload; SHA256 digest)
	var $status : Object:=cs.Db.me.check($rec.save(); "issued document")
	If ($status.success#True)
		return $status
	End if
	cs.Db.me.audit("IssuedDocument"; $number; "issued"; $kind+" v"+String($version)+" for "+$order.orderNo)
	return {success: True; id: $rec.ID; docNo: $number; version: $version; kind: $kind; message: $number+" issued ("+This.titleOf($kind)+", version "+String($version)+")."}

// Content model: rows are {kind: th|tr|tot|h|n; c1..c4}. The same model feeds the PDF renderer.
Function build($kind : Text; $order : 4D.Entity; $number : Text; $version : Integer) : Object
	var $buyer : 4D.Entity:=$order.buyer
	var $doc : Object:={kind: $kind; title: This.titleOf($kind); number: $number; version: $version; issuedAt: cs.Clock.me.stamp(); orderNo: $order.orderNo; orderStatus: $order.status; buyer: $buyer.name; buyerLocation: $buyer.city+", "+$buyer.country; requestedDate: cs.Clock.me.isoDate($order.requestedDate); currency: $order.currency; rows: []; notes: []; footer: "Provenance demonstration. Figures are computed from persisted records; sources are stated where external data is used."}
	Case of
		: ($kind="order-confirmation")
			This._confirmationRows($order; $doc)
		: ($kind="allocation-note")
			This._allocationRows($order; $doc)
		: ($kind="traceability-certificate")
			This._traceRows($order; $doc)
	End case
	return $doc

Function _confirmationRows($order : 4D.Entity; $doc : Object)
	var $money : cs.Money:=cs.Money.me
	$doc.rows.push({kind: "th"; c1: "Product"; c2: "Quantity"; c3: "Unit price"; c4: "Line total"})
	var $line : 4D.Entity
	var $total : Real:=0
	For each ($line; $order.lines.orderBy("position asc"))
		var $amount : Real:=Round($line.quantityKg*$line.unitPriceEUR; 2)
		$total:=$total+$amount
		$doc.rows.push({kind: "tr"; c1: $line.product.name; c2: $money.kg($line.quantityKg); c3: $money.eur($line.unitPriceEUR)+" /kg"; c4: $money.eur($amount)})
	End for each
	$doc.rows.push({kind: "tot"; c1: "Total, EUR (excl. tax)"; c2: ""; c3: ""; c4: $money.eur($total)})
	$doc.totalEUR:=Round($total; 2)
	If ($order.fxRate>0) && ($order.currency#"EUR")
		$doc.rows.push({kind: "tot"; c1: "Indicative total, "+$order.currency; c2: ""; c3: "at "+String($order.fxRate; "0.0000"); c4: $money.format(Round($total*$order.fxRate; 2); $order.currency)})
		$doc.notes.push("Indicative conversion at the rate of "+$order.fxRateDate+" from "+$order.fxSource+", retrieved when the order was confirmed.")
	Else
		$doc.notes.push("Exchange rate unavailable when confirmed: the order is priced in EUR only.")
	End if
	$doc.notes.push("Requested delivery: "+$doc.requestedDate+". Substitution applies only where the order names a substitute product.")

Function _allocationRows($order : 4D.Entity; $doc : Object)
	$doc.rows.push({kind: "th"; c1: "Line / product"; c2: "Lot"; c3: "Supplier"; c4: "Kg"})
	var $a : 4D.Entity
	var $total : Real:=0
	For each ($a; ds.Allocation.query("orderLine.salesOrder.ID = :1 and status = :2"; $order.ID; "active").orderBy("orderLine.position asc, lotID asc"))
		$total:=$total+$a.quantityKg
		var $label : Text:=String($a.orderLine.position)+". "+$a.orderLine.product.name
		If ($a.substituted)
			$label:=$label+" (substitute)"
		End if
		$doc.rows.push({kind: "tr"; c1: $label; c2: $a.lot.lotNo+" · grade "+$a.lot.grade; c3: $a.lot.supplier.name; c4: cs.Money.me.kg($a.quantityKg)})
	End for each
	$doc.rows.push({kind: "tot"; c1: "Total allocated"; c2: ""; c3: ""; c4: cs.Money.me.kg($total)})
	$doc.allocatedKg:=Round($total; 3)
	$doc.notes.push("Pick from the lots listed. Lots are released in harvest order (oldest first) within grades A and B.")

Function _traceRows($order : 4D.Entity; $doc : Object)
	var $byLot : Object:={}
	var $lotIDs : Collection:=[]
	var $a : 4D.Entity
	For each ($a; ds.Allocation.query("orderLine.salesOrder.ID = :1 and status = :2"; $order.ID; "active").orderBy("lotID asc"))
		var $key : Text:=String($a.lotID)
		If ($byLot[$key]=Null)
			$byLot[$key]:={lot: $a.lot; kg: 0; substituted: False}
			$lotIDs.push($key)
		End if
		$byLot[$key].kg:=$byLot[$key].kg+$a.quantityKg
		$byLot[$key].substituted:=$byLot[$key].substituted || $a.substituted
	End for each
	var $key2 : Text
	For each ($key2; $lotIDs)
		var $lot : 4D.Entity:=$byLot[$key2].lot
		var $delivery : 4D.Entity:=ds.Delivery.query("lotID = :1"; $lot.ID).first()
		$doc.rows.push({kind: "h"; c1: "Lot "+$lot.lotNo+" · "+$lot.product.name})
		$doc.rows.push({kind: "tr"; c1: "Supplier"; c2: $lot.supplier.name; c3: $lot.supplier.region+", "+$lot.supplier.country; c4: "Harvest "+cs.Clock.me.isoDate($lot.harvestDate)})
		$doc.rows.push({kind: "tr"; c1: "Grade / lot kg"; c2: "Grade "+$lot.grade; c3: "Allocated "+cs.Money.me.kg($byLot[$key2].kg); c4: "Cost "+cs.Money.me.eur($lot.unitCostEUR)+"/kg"})
		If ($delivery#Null)
			$doc.rows.push({kind: "tr"; c1: "Delivery record"; c2: "Received "+cs.Money.me.kg($delivery.receivedKg); c3: "Rejected "+cs.Money.me.kg($delivery.rejectedKg); c4: "On time: "+($delivery.onTime ? "yes" : "no")})
		End if
		var $gtinText : Text:=($lot.product.gtin="") ? "no barcode (fresh/bulk)" : "GTIN "+$lot.product.gtin
		var $offText : Text:=($lot.product.offStatus="") ? "not enriched" : $lot.product.offStatus
		$doc.rows.push({kind: "tr"; c1: "Product identity"; c2: $gtinText; c3: "Open Food Facts: "+$offText; c4: ($lot.product.offRetrievedAt="") ? "" : "as of "+$lot.product.offRetrievedAt})
		If ($byLot[$key2].substituted)
			$doc.notes.push("Lot "+$lot.lotNo+" was supplied as a declared substitute for the requested product.")
		End if
	End for each
	$doc.notes.push("Traceability runs from the buyer's order to each lot, its supplier and the delivery record kept by the cooperative.")

// Renders an issued document's snapshot to PDF through the native print engine.
Function pdf($record : 4D.Entity; $file : 4D.File) : Object
	var $doc : Object:=JSON Parse($record.payload)
	If (Value type($doc)#Is object)
		return {success: False; message: "The stored document cannot be read."}
	End if
	If ($file.exists)
		$file.delete()
	End if
	$file.parent.create()
	Try
		SET PRINT OPTION(Paper option; "A4")
		SET PRINT OPTION(Destination option; 3; $file.platformPath)
		var $pages : Collection:=This._paginate($doc)
		OPEN PRINTING JOB
		If (OK=0)
			return {success: False; message: "No printing job could be opened for the PDF."}
		End if
		var $n : Integer
		For ($n; 0; $pages.length-1)
			Print form("DocHead"; {title: $doc.title; number: $doc.number; meta: "Version "+String($doc.version)+" · issued "+$doc.issuedAt+" · order "+$doc.orderNo; buyer: $doc.buyer+" · "+$doc.buyerLocation; pageLabel: "Page "+String($n+1)+" of "+String($pages.length)})
			var $row : Object
			For each ($row; $pages[$n])
				Case of
					: ($row.kind="h")
						Print form("DocSection"; $row)
					: ($row.kind="n")
						Print form("DocNote"; $row)
					Else
						Print form("DocRow"; $row)
				End case
			End for each
			If ($n=($pages.length-1))
				Print form("DocNote"; {c1: $doc.footer})
				Print form("DocNote"; {c1: "Content hash (SHA-256): "+$record.contentHash})
			End if
			Print form("DocFoot"; {pageLabel: "Page "+String($n+1)+" of "+String($pages.length); docNo: $doc.number})
			If ($n<($pages.length-1))
				PAGE BREAK(>)
			End if
		End for
		CLOSE PRINTING JOB
	Catch
		return {success: False; message: "PDF export failed: "+Last errors[0].message}
	End try
	If (Not($file.exists))
		return {success: False; message: "The PDF file was not written."}
	End if
	return {success: True; pages: $pages.length; path: $file.platformPath; bytes: $file.size}

// Splits rows into pages. Notes and the final footer are kept with the last page.
Function _paginate($doc : Object) : Collection
	var $pages : Collection:=[[]]
	var $used : Integer:=150
	var $budget : Integer:=640
	var $header : Object
	var $row : Object
	For each ($row; $doc.rows)
		var $h : Integer:=20
		Case of
			: ($row.kind="th")
				$h:=22
			: ($row.kind="h")
				$h:=30
			: ($row.kind="tot")
				$h:=22
		End case
		If (($used+$h)>$budget)
			$pages.push([])
			$used:=60
			If ($row.kind="tr")
				$pages[$pages.length-1].push({kind: "th"; c1: "(continued)"; c2: ""; c3: ""; c4: ""})
				$used:=$used+22
			End if
		End if
		$pages[$pages.length-1].push($row)
		$used:=$used+$h
	End for each
	var $note : Text
	For each ($note; $doc.notes)
		If (($used+36)>$budget)
			$pages.push([])
			$used:=60
		End if
		$pages[$pages.length-1].push({kind: "n"; c1: $note})
		$used:=$used+36
	End for each
	return $pages
