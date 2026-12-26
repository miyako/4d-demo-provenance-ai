// Open Food Facts product lookup by GTIN/EAN barcode. Used to enrich catalogue products with brand,
// category and Nutri-Score, with the source and retrieval time stored on the product.
singleton Class constructor()

// Returns {success; status: found|not-found|not-applicable|unavailable; name; brands; categories; nutriscore; source; retrievedAt; fromCache; message}.
Function lookup($gtin : Text) : Object
	If ($gtin="")
		return {success: True; status: "not-applicable"; message: "No barcode: this product is sold loose or fresh."}
	End if
	var $source : Text:="Open Food Facts (world.openfoodfacts.org)"
	var $key : Text:="off:"+$gtin
	var $cached : Object:=cs.Cache.me.get($key; 7*86400)
	var $text : Text
	var $retrievedAt : Text
	var $fromCache : Boolean:=False
	If ($cached#Null) && ($cached.fresh)
		$text:=$cached.text
		$retrievedAt:=$cached.retrievedAt
		$fromCache:=True
	Else
		var $response : Object:=cs.Feeds.me.fetch("https://world.openfoodfacts.org/api/v2/product/"+$gtin+".json?fields=code,product_name,brands,categories,nutriscore_grade")
		If (Not($response.success))
			If ($cached#Null)
				$text:=$cached.text
				$retrievedAt:=$cached.retrievedAt
				$fromCache:=True
			Else
				return {success: False; status: "unavailable"; source: $source; message: $response.message}
			End if
		Else
			$text:=$response.text
			$retrievedAt:=cs.Clock.me.stamp()
			cs.Cache.me.put($key; $source; $text)
		End if
	End if
	var $body : Object:=JSON Parse($text)
	If (Value type($body)#Is object)
		return {success: False; status: "unavailable"; source: $source; message: "Unexpected response format."}
	End if
	If ($body.status#1) || (Value type($body.product)#Is object)
		return {success: True; status: "not-found"; source: $source; retrievedAt: $retrievedAt; fromCache: $fromCache; message: "Barcode "+$gtin+" is not in Open Food Facts."}
	End if
	var $p : Object:=$body.product
	return {success: True; status: "found"; name: String($p.product_name); brands: String($p.brands); categories: String($p.categories); nutriscore: String($p.nutriscore_grade); source: $source; retrievedAt: $retrievedAt; fromCache: $fromCache; message: ""}

// Records the lookup on the product: status, name source and retrieval time. Brand is filled only when empty.
Function enrich($product : 4D.Entity) : Object
	var $r : Object:=This.lookup(String($product.gtin))
	If ($r.success#True) || ($r.status="not-applicable")
		return $r
	End if
	return cs.Db.me.atomic(Formula(cs.FoodFacts.me._apply($product; $r)))

Function _apply($product : 4D.Entity; $r : Object) : Object
	$product.reload()
	$product.offStatus:=(($r.status="found") ? "found: "+$r.name : "not in Open Food Facts")
	$product.offRetrievedAt:=$r.retrievedAt
	If ($r.status="found")
		If (Length(String($product.brand))=0) && (Length($r.brands)>0)
			$product.brand:=$r.brands
		End if
		$product.nutriscore:=Uppercase($r.nutriscore)
	End if
	var $status : Object:=cs.Db.me.check($product.save(); "product")
	If ($status.success#True)
		return $status
	End if
	cs.Db.me.audit("Product"; $product.gtin; "enriched"; $product.offStatus+" · retrieved "+$r.retrievedAt)
	return {success: True; status: $r.status; name: $r.name; source: $r.source; retrievedAt: $r.retrievedAt; message: "Open Food Facts: "+$product.offStatus+" (retrieved "+$r.retrievedAt+")."}
