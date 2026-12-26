// Guided walkthrough. Each step opens a page and names what to look for, using the seeded scenario.
// Steps reference real records (ORD-2026-0004 is the shortfall case; ORD-2026-0002 is dispatched).
singleton Class constructor()

Function steps() : Collection
	return [\
		{page: 1; title: "1. The business question"; text: "Overview answers what is open, how much is allocated and where stock is short. Every number is computed from lots, orders and allocations, not typed in."}; \
		{page: 2; title: "2. Find stock"; text: "Search products, then read the lots underneath. Free kg is released stock minus active allocations. Lot LOT-005 is on quality hold and cannot be promised."}; \
		{page: 2; title: "3. Enrich from the barcode"; text: "Select Processing tomatoes for passata and press 'Enrich from Open Food Facts'. The result, its source and the retrieval time are stored on the product."}; \
		{page: 3; title: "4. Compare suppliers"; text: "Choose a product and a buyer. Price, on-time delivery, rejection rate and distance combine into one transparent score, with the weights explained in docs/DOMAIN.md."}; \
		{page: 4; title: "5. Seasonal availability"; text: "Harvest windows wrap over the year (oranges: November to May). Each cell shows whether the product is in season and how many lots were harvested that month."}; \
		{page: 5; title: "6. Allocate with a guarantee"; text: "ORD-2026-0004 asks for 9,000 kg of milling wheat that the lots cannot supply. Press 'Allocate stock': the plan names the shortfall and nothing is changed."}; \
		{page: 6; title: "7. Documents and provenance"; text: "Select a dispatched order (ORD-2026-0002) in Orders and issue a traceability certificate. In Documents, export it to PDF: the PDF renders the stored, hashed snapshot."}; \
		{page: 7; title: "8. Preferences"; text: "Switch to dark appearance and save. Preferences are stored outside the business data, so changing them never alters an order or a document."}]
