// Outbound HTTP for the external information feeds (Open Food Facts, Open-Meteo, Frankfurter).
// Every call is a real request. A failure is returned, never hidden: callers decide whether a
// cached copy may be used, and no business rule depends on the answer.
property timeout : Integer
property userAgent : Text

singleton Class constructor()
	This.timeout:=20
	This.userAgent:="4D-Provenance-Demo/1.0 (desktop demonstration)"

// Returns {success; status; text; message}. text is the raw response body, cached as received.
Function fetch($url : Text) : Object
	var $request : 4D.HTTPRequest
	Try
		var $options : Object:={method: "GET"; dataType: "text"; timeout: This.timeout; headers: {}}
		$options.headers["User-Agent"]:=This.userAgent
		$options.headers["Accept"]:="application/json"
		$request:=4D.HTTPRequest.new($url; $options).wait(This.timeout+5)
		If ($request.response=Null)
			return {success: False; status: 0; text: ""; message: "No response from "+This.host($url)+"."}
		End if
		If ($request.response.status#200)
			return {success: False; status: $request.response.status; text: ""; message: "HTTP "+String($request.response.status)+" from "+This.host($url)+": "+Substring(String($request.response.body); 1; 160)}
		End if
		return {success: True; status: 200; text: String($request.response.body); message: ""}
	Catch
		return {success: False; status: 0; text: ""; message: "Request to "+This.host($url)+" failed: "+Last errors[0].message}
	End try

Function host($url : Text) : Text
	var $parts : Collection:=Split string($url; "/")
	return ($parts.length>2) ? $parts[2] : $url
