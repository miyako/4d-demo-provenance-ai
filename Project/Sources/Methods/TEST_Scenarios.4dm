//%attributes = {"invisible":true}
// Acceptance scenarios on a fresh data file. Each check names the business rule it protects.
#DECLARE($r : Object)

// --- seeding: all-or-nothing, deterministic, idempotent
var $seed : Object:=cs.Seeder.me.run()
TEST_Check($r; "seed: one transaction creates the demonstration data"; $seed.success=True; String($seed.message))
If ($seed.success#True)
	return
End if
TEST_Check($r; "seed: 6 suppliers, 6 products, 24 lots, 6 buyers, 12 orders"; (ds.Supplier.all().length=6) && (ds.Product.all().length=6) && (ds.Lot.all().length=24) && (ds.Buyer.all().length=6) && (ds.SalesOrder.all().length=12); String(ds.SalesOrder.all().length))
TEST_Check($r; "seed: running it again changes nothing"; (cs.Seeder.me.run().skipped=True) && (ds.SalesOrder.all().length=12); "")

// --- integrity of persisted data
var $over : Integer:=0
var $lot : 4D.Entity
For each ($lot; ds.Lot.all())
	If (Num(ds.Allocation.query("lotID = :1 and status = :2"; $lot.ID; "active").sum("quantityKg"))>$lot.quantityKg)
		$over:=$over+1
	End if
End for each
TEST_Check($r; "integrity: no lot is over-allocated"; $over=0; String($over))
TEST_Check($r; "integrity: every lot has exactly one delivery record"; ds.Delivery.all().length=ds.Lot.all().length; String(ds.Delivery.all().length))
var $covered : Boolean:=True
var $o : 4D.Entity
For each ($o; ds.SalesOrder.query("status = :1 or status = :2 or status = :3"; "allocated"; "dispatched"; "closed"))
	var $ln : 4D.Entity
	For each ($ln; $o.lines)
		If (cs.AllocationService.me.allocatedKg($ln)<$ln.quantityKg)
			$covered:=False
		End if
	End for each
End for each
TEST_Check($r; "integrity: every allocated order covers each line in full"; $covered; "")

// --- calculations
var $money : cs.Money:=cs.Money.me
TEST_Check($r; "calc: haversine Amsterdam to London is about 360 km"; ($money.distanceKm(52.37; 4.9; 51.51; -0.13)>=340) && ($money.distanceKm(52.37; 4.9; 51.51; -0.13)<=380); String($money.distanceKm(52.37; 4.9; 51.51; -0.13)))
TEST_Check($r; "calc: harvest windows wrap over the new year"; cs.Sourcing.me.inWindow(12; 11; 5) && Not(cs.Sourcing.me.inWindow(7; 11; 5)) && cs.Sourcing.me.inWindow(7; 7; 8); "")
TEST_Check($r; "money: EUR formatting with thousands and cents"; $money.eur(1234.5)="€1,234.50"; $money.eur(1234.5))
TEST_Check($r; "money: buyer country selects display currency"; ($money.currencyFor("GB")="GBP") && ($money.currencyFor("DE")="EUR"); "")

// --- lifecycle: seeded states and refusals
var $expected : Collection:=[{code: "ORD-2026-0001"; status: "closed"}; {code: "ORD-2026-0002"; status: "dispatched"}; {code: "ORD-2026-0003"; status: "allocated"}; {code: "ORD-2026-0004"; status: "confirmed"}; {code: "ORD-2026-0005"; status: "draft"}; {code: "ORD-2026-0006"; status: "cancelled"}]
var $mismatch : Integer:=0
var $pair : Object
For each ($pair; $expected)
	If (ds.SalesOrder.query("orderNo = :1"; $pair.code).first().status#$pair.status)
		$mismatch:=$mismatch+1
	End if
End for each
TEST_Check($r; "lifecycle: seeded orders are in their planned states"; $mismatch=0; String($mismatch))

var $draft : 4D.Entity:=ds.SalesOrder.query("orderNo = :1"; "ORD-2026-0005").first()
var $refusedDispatch : Object:=cs.OrderService.me.dispatch($draft)
TEST_Check($r; "lifecycle: a draft cannot be dispatched"; $refusedDispatch.success=False; String($refusedDispatch.message))
TEST_Check($r; "lifecycle: refusal leaves the draft unchanged"; ds.SalesOrder.get($draft.ID).status="draft"; "")
var $cancelled : 4D.Entity:=ds.SalesOrder.query("orderNo = :1"; "ORD-2026-0006").first()
TEST_Check($r; "lifecycle: a cancelled order cannot be confirmed again"; cs.OrderService.me.confirm($cancelled).success=False; "")

// duplicate operation: the second confirmation of the same draft is refused
var $first : Object:=cs.OrderService.me.confirm($draft)
TEST_Check($r; "idempotence: first confirmation succeeds"; $first.success=True; String($first.message))
var $second : Object:=cs.OrderService.me.confirm($draft)
TEST_Check($r; "idempotence: a repeated confirmation is refused"; $second.success=False; String($second.message))

// shortfall: the order needs 9,000 kg of milling wheat that the lots cannot supply
var $allocationsBefore : Integer:=ds.Allocation.all().length
var $short : 4D.Entity:=ds.SalesOrder.query("orderNo = :1"; "ORD-2026-0004").first()
var $shortResult : Object:=cs.AllocationService.me.commit($short)
TEST_Check($r; "allocation: shortfall is refused"; $shortResult.success=False; String($shortResult.message))
TEST_Check($r; "allocation: refusal allocates nothing and changes no order"; (ds.Allocation.all().length=$allocationsBefore) && (ds.SalesOrder.get($short.ID).status="confirmed"); "")
var $plan : Object:=cs.AllocationService.me.plan($short)
TEST_Check($r; "allocation: plan reports the exact shortfall"; ($plan.feasible=False) && ($plan.shortfalls.length=1) && ($plan.shortfalls[0].shortKg>0); String($plan.shortfalls.length))

// allocation is idempotent
var $already : 4D.Entity:=ds.SalesOrder.query("orderNo = :1"; "ORD-2026-0003").first()
var $again : Object:=cs.AllocationService.me.commit($already)
TEST_Check($r; "allocation: re-allocating an allocated order is a no-op"; ($again.success=True) && ($again.alreadyDone=True) && (ds.Allocation.all().length=$allocationsBefore); "")

// a full workflow on a new order: create, confirm, allocate, cancel with reversal
var $buyer : 4D.Entity:=ds.Buyer.query("code = :1"; "BUY-DE-03").first()
var $tomato : 4D.Entity:=ds.Product.query("name = :1"; "Vine tomatoes").first()
var $created : Object:=cs.OrderService.me.create($buyer; !2027-02-01!; [{productID: $tomato.ID; quantityKg: 1000; unitPriceEUR: 2.9}])
TEST_Check($r; "order: a draft is created with its line"; $created.success=True; String($created.message))
var $fresh : 4D.Entity:=ds.SalesOrder.get($created.orderID)
var $bad : Object:=cs.OrderService.me.create($buyer; !2027-02-01!; [{productID: $tomato.ID; quantityKg: 0; unitPriceEUR: 2.9}])
TEST_Check($r; "order: a zero-quantity line is refused and nothing is saved"; $bad.success=False; String($bad.message))
TEST_Check($r; "order: refused create leaves no partial order"; ds.SalesOrder.query("buyerID = :1 and status = :2"; $buyer.ID; "draft").length=1; "")
var $fc : Object:=cs.OrderService.me.confirm($fresh)
TEST_Check($r; "order: confirmation succeeds even when no exchange rate is available"; $fc.success=True; String($fc.message))
var $ac : Object:=cs.OrderService.me.allocate($fresh)
TEST_Check($r; "allocation: 1,000 kg of vine tomatoes is allocated from released lots"; $ac.success=True; String($ac.message))
TEST_Check($r; "allocation: totals agree with the allocation records"; cs.OrderService.me.totals($fresh).allocatedKg=1000; String(cs.OrderService.me.totals($fresh).allocatedKg))
var $cx : Object:=cs.OrderService.me.cancel($fresh; "test cancellation")
TEST_Check($r; "cancellation: succeeds from allocated"; $cx.success=True; String($cx.message))
TEST_Check($r; "cancellation: allocations are reversed, not deleted"; (ds.Allocation.query("orderLine.salesOrder.ID = :1 and status = :2"; $fresh.ID; "active").length=0) && (ds.Allocation.query("orderLine.salesOrder.ID = :1 and status = :2"; $fresh.ID; "reversed").length>0); "")

// --- documents: versioned, hashed snapshots rendered to PDF
var $closed : 4D.Entity:=ds.SalesOrder.query("orderNo = :1"; "ORD-2026-0001").first()
var $doc1 : Object:=cs.DocumentService.me.issue($closed; "order-confirmation")
TEST_Check($r; "documents: order confirmation is issued"; $doc1.success=True; String($doc1.message))
var $doc2 : Object:=cs.DocumentService.me.issue($closed; "order-confirmation")
TEST_Check($r; "documents: a second issue is the next version, not an overwrite"; ($doc2.success=True) && ($doc2.version=($doc1.version+1)); String($doc2.version))
var $premature : Object:=cs.DocumentService.me.issue(ds.SalesOrder.query("orderNo = :1"; "ORD-2026-0005").first(); "allocation-note")
TEST_Check($r; "documents: a draft cannot produce an allocation note"; $premature.success=False; "")
var $rec : 4D.Entity:=ds.IssuedDocument.get($doc1.id)
TEST_Check($r; "documents: stored hash is SHA-256 (64 hex characters)"; Length($rec.contentHash)=64; String(Length($rec.contentHash)))
var $traceOrder : 4D.Entity:=ds.SalesOrder.query("orderNo = :1"; "ORD-2026-0002").first()
var $trace : Object:=cs.DocumentService.me.issue($traceOrder; "traceability-certificate")
TEST_Check($r; "documents: traceability certificate issues for a dispatched order"; $trace.success=True; String($trace.message))
var $pdf : Object:=cs.DocumentService.me.pdf(ds.IssuedDocument.get($trace.id); Folder("/PACKAGE/Evidence/pdf").file("traceability-certificate.pdf"))
TEST_Check($r; "pdf: traceability certificate exported from its snapshot"; $pdf.success=True; String($pdf.message))
TEST_Check($r; "pdf: file is non-empty"; ($pdf.success=True) && ($pdf.bytes>1000); String($pdf.bytes))
var $pdf2 : Object:=cs.DocumentService.me.pdf($rec; Folder("/PACKAGE/Evidence/pdf").file("order-confirmation.pdf"))
TEST_Check($r; "pdf: order confirmation exported"; $pdf2.success=True; String($pdf2.message))

// --- external information: real HTTP, plus parsers checked against recorded responses
var $fx : Object:=cs.FxService.me.rate("USD")
TEST_Check($r; "external: Frankfurter returns a EUR→USD rate (live or cached)"; ($fx.success=True) && ($fx.rate>0); String($fx.message))
var $off : Object:=cs.FoodFacts.me.lookup("8005110630408")
TEST_Check($r; "external: Open Food Facts answers for a barcode"; ($off.success=True) && (($off.status="found") || ($off.status="not-found")); String($off.status)+" "+String($off.message))
var $wx : Object:=cs.Weather.me.forecast(52.01; 4.22)
TEST_Check($r; "external: Open-Meteo returns seven forecast days"; ($wx.success=True) && ($wx.days.length=7); String($wx.message))
var $fixtureFx : Object:=cs.FxService.me._fromBody(File("/RESOURCES/fixtures/frankfurter_latest.json").getText(); "fixture"; "recorded"; "USD"; False; False)
TEST_Check($r; "parser: recorded Frankfurter response yields a USD rate"; ($fixtureFx.success=True) && ($fixtureFx.rate>0); "")
var $fixtureOff : Object:=JSON Parse(File("/RESOURCES/fixtures/openfoodfacts_8005110630408.json").getText())
TEST_Check($r; "parser: recorded Open Food Facts response has a product name"; ($fixtureOff.status=1) && (Length(String($fixtureOff.product.product_name))>0); "")
var $fixtureWx : Object:=JSON Parse(File("/RESOURCES/fixtures/open-meteo_westland.json").getText())
TEST_Check($r; "parser: recorded Open-Meteo response has seven daily values"; $fixtureWx.daily.time.length=7; "")

// --- preferences live outside business data
var $prefs : cs.Prefs:=cs.Prefs.me
$prefs.set("theme"; "dark")
TEST_Check($r; "preferences: a saved theme is read back"; $prefs.data().theme="dark"; "")
$prefs.set("theme"; "light")
TEST_Check($r; "preferences: defaults apply when nothing is stored"; $prefs.data().displayCurrency="EUR"; "")

// --- guided walkthrough: "Do it for me" runs each step through the same functions the buttons call
var $walk : cs.Shell:=cs.Shell.new()
$walk.exportFolder:=Folder("/PACKAGE/Evidence/pdf")
var $w1 : Text:=$walk.runTourStep(1)
TEST_Check($r; "walkthrough 1: exchange search finds passata lots"; $walk.products.length>0; $w1)
var $w2 : Text:=$walk.runTourStep(2)
TEST_Check($r; "walkthrough 2: barcode enrichment answers (real HTTP)"; Position("Open Food Facts"; $w2)>0; $w2)
var $w3 : Text:=$walk.runTourStep(3)
TEST_Check($r; "walkthrough 3: supplier comparison ranks suppliers"; $walk.suppliers.length>0; $w3)
var $w4 : Text:=$walk.runTourStep(4)
TEST_Check($r; "walkthrough 4: seasonal calendar covers six products"; $walk.calendar.length=6; $w4)
var $w5 : Text:=$walk.runTourStep(5)
TEST_Check($r; "walkthrough 5: shortfall order is refused, not allocated"; Position("Not done"; $w5)=1; $w5)
var $w6 : Text:=$walk.runTourStep(6)
TEST_Check($r; "walkthrough 6: traceability certificate issued and exported to PDF"; Position("PDF written"; $w6)>0; $w6)
var $w7 : Text:=$walk.runTourStep(7)
TEST_Check($r; "walkthrough 7: dark appearance saved to preferences"; cs.Prefs.me.data().theme="dark"; $w7)
cs.Prefs.me.set("theme"; "light")

// --- evidence for the reopen test
var $mark : Object:={orders: ds.SalesOrder.all().length; allocations: ds.Allocation.all().length; closedOrder: "ORD-2026-0001"; document: $doc1.docNo}
Folder("/PACKAGE/Evidence").create()
File("/PACKAGE/Evidence/reopen-mark.json").setText(JSON Stringify($mark; *))
