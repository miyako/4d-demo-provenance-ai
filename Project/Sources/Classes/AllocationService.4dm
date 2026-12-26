// Allocation of lot stock to order lines. Stock is never stored as a number: it is the released lot
// quantity minus active allocations, so it cannot drift from the allocation records.
// Substitution: when a line cannot be covered from its own product, its declared substitute is used
// and each such allocation is flagged, so the trace shows what was supplied in place of the request.
singleton Class constructor()

// Free stock of a lot: released quantity less active allocations.
Function available($lot : 4D.Entity) : Real
	If ($lot.status#"released")
		return 0
	End if
	var $used : Real:=Num(ds.Allocation.query("lotID = :1 and status = :2"; $lot.ID; "active").sum("quantityKg"))
	return Round($lot.quantityKg-$used; 3)

// Kilograms of a line already covered by active allocations.
Function allocatedKg($line : 4D.Entity) : Real
	return Round(Num(ds.Allocation.query("orderLineID = :1 and status = :2"; $line.ID; "active").sum("quantityKg")); 3)

// Read-only plan: the lots that would supply each line and any shortfall. Changes nothing.
Function plan($order : 4D.Entity) : Object
	var $taken : Object:={}
	var $result : Object:={feasible: True; lines: []; shortfalls: []; requestedKg: 0}
	var $line : 4D.Entity
	For each ($line; $order.lines.orderBy("position asc"))
		var $entry : Object:={orderLineID: $line.ID; position: $line.position; productName: $line.product.name; requestedKg: $line.quantityKg; picks: []; lineRef: $line}
		var $need : Real:=Round($line.quantityKg-This.allocatedKg($line); 3)
		If ($need>0)
			$need:=This._pick($line.product; $need; $entry.picks; $taken; False; $order.requestedDate)
		End if
		If ($need>0) && ($line.substitute#Null)
			$need:=This._pick($line.substitute; $need; $entry.picks; $taken; True; $order.requestedDate)
		End if
		If ($need>0)
			$result.feasible:=False
			$result.shortfalls.push({productName: $line.product.name; shortKg: $need})
		End if
		$result.requestedKg:=$result.requestedKg+$line.quantityKg
		$result.lines.push($entry)
	End for each
	return $result

// Takes free stock from released, graded A or B lots, oldest harvest first (FIFO).
// Returns the kilograms still needed. $taken prevents one plan from promising the same stock twice.
Function _pick($product : 4D.Entity; $need : Real; $picks : Collection; $taken : Object; $substituted : Boolean; $requested : Date) : Real
	var $lots : 4D.EntitySelection:=ds.Lot.query("productID = :1 and status = :2 and harvestDate <= :3 and (grade = :4 or grade = :5)"; $product.ID; "released"; $requested; "A"; "B").orderBy("harvestDate asc, lotNo asc")
	var $lot : 4D.Entity
	For each ($lot; $lots)
		If ($need>0)
			var $key : Text:=String($lot.ID)
			var $free : Real:=This.available($lot)-Num($taken[$key])
			If ($free>0)
				var $take : Real:=Round(($free<$need) ? $free : $need; 3)
				$picks.push({lotID: $lot.ID; lotNo: $lot.lotNo; supplierName: $lot.supplier.name; harvestDate: $lot.harvestDate; grade: $lot.grade; kg: $take; substituted: $substituted; lot: $lot})
				$taken[$key]:=Num($taken[$key])+$take
				$need:=Round($need-$take; 3)
			End if
		End if
	End for each
	return $need

// Allocates the order atomically. Idempotent: an order that is already allocated is reported, not allocated twice.
Function commit($order : 4D.Entity) : Object
	return cs.Db.me.atomic(Formula(cs.AllocationService.me._commit($order)))

Function _commit($order : 4D.Entity) : Object
	$order.reload()
	If ($order.status="allocated") || ($order.status="dispatched") || ($order.status="closed")
		return {success: True; alreadyDone: True; message: $order.orderNo+" is already allocated; no change was made."}
	End if
	If ($order.status#"confirmed")
		return {success: False; message: "Only a confirmed order can be allocated; "+$order.orderNo+" is "+$order.status+"."}
	End if
	var $plan : Object:=This.plan($order)
	If (Not($plan.feasible))
		var $parts : Collection:=[]
		var $short : Object
		For each ($short; $plan.shortfalls)
			$parts.push($short.productName+" short by "+String(Round($short.shortKg; 1))+" kg")
		End for each
		return {success: False; message: "Insufficient stock for "+$order.orderNo+": "+$parts.join("; ")+". Nothing was allocated."; shortfalls: $plan.shortfalls}
	End if
	var $now : Text:=cs.Clock.me.stamp()
	var $allocatedKg : Real:=0
	var $count : Integer:=0
	var $entry : Object
	var $pick : Object
	For each ($entry; $plan.lines)
		For each ($pick; $entry.picks)
			var $a : 4D.Entity:=ds.Allocation.new()
			$a.orderLine:=$entry.lineRef
			$a.lot:=$pick.lot
			$a.quantityKg:=$pick.kg
			$a.substituted:=$pick.substituted
			$a.status:="active"
			$a.allocatedAt:=$now
			var $saved : Object:=cs.Db.me.check($a.save(); "allocation")
			If ($saved.success#True)
				return $saved
			End if
			$allocatedKg:=$allocatedKg+$pick.kg
			$count:=$count+1
		End for each
	End for each
	$order.status:="allocated"
	$order.revision:=$order.revision+1
	$order.updatedAt:=$now
	var $status : Object:=cs.Db.me.check($order.save(); "order")
	If ($status.success#True)
		return $status
	End if
	cs.Db.me.audit("SalesOrder"; $order.orderNo; "allocated"; String(Round($allocatedKg; 1))+" kg in "+String($count)+" allocation(s)")
	return {success: True; allocatedKg: Round($allocatedKg; 1); allocations: $count; message: $order.orderNo+" allocated: "+String(Round($allocatedKg; 1))+" kg in "+String($count)+" allocation(s)."}

// Reverses every active allocation of an order. Allocation rows are kept with status "reversed".
Function _release($order : 4D.Entity; $now : Text) : Integer
	var $a : 4D.Entity
	var $count : Integer:=0
	For each ($a; ds.Allocation.query("orderLine.salesOrder.ID = :1 and status = :2"; $order.ID; "active"))
		$a.status:="reversed"
		$a.reversedAt:=$now
		If (cs.Db.me.check($a.save(); "allocation reversal").success)
			$count:=$count+1
		End if
	End for each
	return $count
