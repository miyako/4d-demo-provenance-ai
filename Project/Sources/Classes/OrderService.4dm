// Sales order lifecycle. Every state change is one atomic operation with an audit event.
// draft → confirmed → allocated → dispatched → closed; draft/confirmed/allocated may be cancelled.
singleton Class constructor()

Function transitions() : Object
	return {draft: ["confirmed"; "cancelled"]; confirmed: ["allocated"; "cancelled"]; allocated: ["dispatched"; "cancelled"]; dispatched: ["closed"]; closed: []; cancelled: []}

// Creates a draft order with its lines. $lines: [{productID; quantityKg; unitPriceEUR; substituteProductID?}]
Function create($buyer : 4D.Entity; $requested : Date; $lines : Collection) : Object
	return cs.Db.me.atomic(Formula(cs.OrderService.me._create($buyer; $requested; $lines)))

Function _create($buyer : 4D.Entity; $requested : Date; $lines : Collection) : Object
	If ($buyer=Null)
		return {success: False; message: "Choose a buyer for the order."}
	End if
	If ($lines.length=0)
		return {success: False; message: "An order needs at least one line."}
	End if
	var $now : Text:=cs.Clock.me.stamp()
	var $order : 4D.Entity:=ds.SalesOrder.new()
	$order.orderNo:=cs.Db.me.nextCode("ORD")
	$order.buyer:=$buyer
	$order.status:="draft"
	$order.requestedDate:=$requested
	$order.currency:=cs.Money.me.currencyFor($buyer.country)
	$order.fxRate:=0
	$order.fxRateDate:=""
	$order.fxSource:=""
	$order.revision:=1
	$order.createdAt:=$now
	$order.updatedAt:=$now
	var $status : Object:=cs.Db.me.check($order.save(); "order")
	If ($status.success#True)
		return $status
	End if
	var $position : Integer:=0
	var $item : Object
	For each ($item; $lines)
		$position:=$position+1
		If (Num($item.quantityKg)<=0)
			return {success: False; message: "Line "+String($position)+": the quantity must be greater than zero."}
		End if
		If (Num($item.unitPriceEUR)<=0)
			return {success: False; message: "Line "+String($position)+": the unit price must be greater than zero."}
		End if
		var $product : 4D.Entity:=ds.Product.get(Num($item.productID))
		If ($product=Null)
			return {success: False; message: "Line "+String($position)+": unknown product."}
		End if
		var $line : 4D.Entity:=ds.OrderLine.new()
		$line.salesOrder:=$order
		$line.product:=$product
		If (Num($item.substituteProductID)>0)
			$line.substitute:=ds.Product.get(Num($item.substituteProductID))
		End if
		$line.position:=$position
		$line.quantityKg:=Round(Num($item.quantityKg); 3)
		$line.unitPriceEUR:=Round(Num($item.unitPriceEUR); 2)
		var $saved : Object:=cs.Db.me.check($line.save(); "order line")
		If ($saved.success#True)
			return $saved
		End if
	End for each
	cs.Db.me.audit("SalesOrder"; $order.orderNo; "created"; String($lines.length)+" line(s) for "+$buyer.name)
	return {success: True; orderID: $order.ID; orderNo: $order.orderNo; message: "Created draft "+$order.orderNo+"."}

// Confirmation snapshots the exchange rate for the buyer's currency. If no rate can be obtained the
// order is still confirmed in EUR: external services never block a business commitment.
Function confirm($order : 4D.Entity) : Object
	var $fx : Object:=This._rateFor($order.currency)
	return cs.Db.me.atomic(Formula(cs.OrderService.me._move($order; "confirmed"; $fx)))

Function allocate($order : 4D.Entity) : Object
	return cs.AllocationService.me.commit($order)

Function dispatch($order : 4D.Entity) : Object
	return cs.Db.me.atomic(Formula(cs.OrderService.me._move($order; "dispatched"; Null)))

Function close($order : 4D.Entity) : Object
	return cs.Db.me.atomic(Formula(cs.OrderService.me._move($order; "closed"; Null)))

Function cancel($order : 4D.Entity; $reason : Text) : Object
	return cs.Db.me.atomic(Formula(cs.OrderService.me._move($order; "cancelled"; {reason: $reason})))

Function _rateFor($currency : Text) : Object
	If ($currency="EUR")
		return {success: True; rate: 1; rateDate: cs.Clock.me.stamp(); source: "Base currency"; retrievedAt: cs.Clock.me.stamp(); fromCache: False; stale: False}
	End if
	return cs.FxService.me.rate($currency)

// Applies one lifecycle transition. Runs inside a transaction opened by the public wrapper.
Function _move($order : 4D.Entity; $to : Text; $extra : Variant) : Object
	$order.reload()
	var $previous : Text:=String($order.status)
	If (This.transitions()[$previous].indexOf($to)<0)
		return {success: False; message: "Order "+$order.orderNo+" cannot move from "+$previous+" to "+$to+"."}
	End if
	var $detail : Text:=""
	Case of
		: ($to="confirmed")
			If ($order.lines.length=0)
				return {success: False; message: "Order "+$order.orderNo+" has no lines to confirm."}
			End if
			If (Value type($extra)=Is object) && ($extra.success=True)
				$order.fxRate:=Round(Num($extra.rate); 6)
				$order.fxRateDate:=String($extra.rateDate)
				$order.fxSource:=String($extra.source)
				$detail:="rate "+String($order.fxRate)+" "+$order.currency+" ("+String($extra.source)+")"
			Else
				$order.fxRate:=0
				$order.fxRateDate:=""
				$order.fxSource:=""
				$detail:="exchange rate unavailable; confirmed in EUR"
			End if
		: ($to="cancelled")
			If ($previous="allocated")
				$detail:=String(cs.AllocationService.me._release($order; cs.Clock.me.stamp()))+" allocation(s) reversed"
			End if
			If (Value type($extra)=Is object) && (Length(String($extra.reason))>0)
				$detail:=$detail+"; reason: "+String($extra.reason)
			End if
		: ($to="dispatched")
			var $line : 4D.Entity
			For each ($line; $order.lines)
				If (cs.AllocationService.me.allocatedKg($line)<$line.quantityKg)
					return {success: False; message: "Order "+$order.orderNo+" cannot be dispatched: line "+String($line.position)+" is not fully allocated."}
				End if
			End for each
	End case
	$order.status:=$to
	$order.revision:=$order.revision+1
	$order.updatedAt:=cs.Clock.me.stamp()
	var $status : Object:=cs.Db.me.check($order.save(); "order")
	If ($status.success#True)
		return $status
	End if
	cs.Db.me.audit("SalesOrder"; $order.orderNo; $previous+" to "+$to; $detail)
	return {success: True; orderNo: $order.orderNo; from: $previous; to: $to; message: $order.orderNo+": "+$previous+" → "+$to+Choose($detail=""; ""; " ("+$detail+")")}

// Totals in EUR from the lines; the display amount uses the rate snapshot taken at confirmation.
Function totals($order : 4D.Entity) : Object
	var $subtotal : Real:=0
	var $requested : Real:=0
	var $allocated : Real:=0
	var $line : 4D.Entity
	For each ($line; $order.lines)
		$subtotal:=$subtotal+Round($line.quantityKg*$line.unitPriceEUR; 2)
		$requested:=$requested+$line.quantityKg
		$allocated:=$allocated+cs.AllocationService.me.allocatedKg($line)
	End for each
	var $display : Real:=0
	If ($order.fxRate>0) && ($order.currency#"EUR")
		$display:=Round($subtotal*$order.fxRate; 2)
	End if
	return {subtotalEUR: Round($subtotal; 2); requestedKg: Round($requested; 3); allocatedKg: Round($allocated; 3); currency: $order.currency; displayAmount: $display; fxRate: $order.fxRate; fxRateDate: $order.fxRateDate; fxSource: $order.fxSource}
