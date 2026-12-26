// Second launch on the same data file: what TEST_Run committed must still be there, unchanged.
var $report : Object:={results: []; failed: 0}
var $mark : Object:=JSON Parse(File("/PACKAGE/Evidence/reopen-mark.json").getText())
TEST_Check($report; "reopen: order counts unchanged"; ds.SalesOrder.all().length=$mark.orders; String(ds.SalesOrder.all().length))
TEST_Check($report; "reopen: allocation counts unchanged"; ds.Allocation.all().length=$mark.allocations; String(ds.Allocation.all().length))
var $order : 4D.Entity:=ds.SalesOrder.query("orderNo = :1"; $mark.closedOrder).first()
TEST_Check($report; "reopen: closed order still closed"; ($order#Null) && ($order.status="closed"); $mark.closedOrder)
TEST_Check($report; "reopen: issued document still hashes to its snapshot"; ds.IssuedDocument.query("docNo = :1"; $mark.document).first().contentHash=Generate digest(ds.IssuedDocument.query("docNo = :1"; $mark.document).first().payload; SHA256 digest); $mark.document)
TEST_Check($report; "reopen: seeding again changes nothing"; cs.Seeder.me.run().skipped=True; "")
$report.total:=$report.results.length
$report.passed:=$report.total-$report.failed
File("/PACKAGE/Evidence/reopen-results.json").setText(JSON Stringify($report; *))
LOG EVENT(Into system standard outputs; "Provenance reopen: "+String($report.passed)+"/"+String($report.total)+" passed\n")
QUIT 4D(($report.failed=0) ? 0 : 1)
