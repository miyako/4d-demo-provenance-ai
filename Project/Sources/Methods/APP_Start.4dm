// Opens the application shell in its own process. Demonstration data is created only in an empty data file.
var $name : Text:=Current process name
If ($name#"Provenance")
	var $id : Integer:=New process("APP_Start"; 0; "Provenance"; *)
	BRING TO FRONT($id)
	return
End if
SET MENU BAR(1)
var $result : Object:=cs.Seeder.me.run()
If (Not($result.success))
	ALERT("The demonstration data could not be created:\n"+$result.message)
	return
End if
var $window : Integer:=Open form window("Shell"; Plain form window; Horizontally centered; Vertically centered)
DIALOG("Shell"; cs.Shell.new())
CLOSE WINDOW($window)
