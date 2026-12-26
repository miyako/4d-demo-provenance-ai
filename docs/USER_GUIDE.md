# User guide

## First launch
1. Open `Project/Provenance.4DProject` in 4D 21.3 LTS or later.
2. Run the project. On an empty data file, the application creates the synthetic demonstration data once. On later launches it changes nothing.

## Pages
- **Overview**: open orders, allocated kg, free stock and exceptions (infeasible confirmed orders plus quarantined lots). The exchange and weather panel fetches live rates and forecasts with **Refresh external feeds**.
- **Exchange**: search products by text or category. Select a product to see its lots, its open demand, and its barcode status. **Enrich from Open Food Facts** stores the lookup on the product. **Compare suppliers** jumps to the comparison.
- **Suppliers**: choose a product and a buyer. Suppliers are ranked by score. **Seven-day forecast** shows the supplier region's weather.
- **Seasons**: harvest windows and lots harvested per month.
- **Orders**: select an order. Buttons: New sample order, Confirm, Allocate stock, Dispatch, Close, Cancel order, and the three document types. The plan panel shows which lots would supply each line and any shortfall.
- **Documents**: issued documents with version and hash. **Export selected document to PDF** writes to a `Provenance PDFs` folder on the Desktop.
- **Settings**: appearance (light or dark), start page, display currency. Saved to your preferences folder.

## Typical flow
1. Overview → note the open orders and exceptions.
2. Exchange → search "tomato" → select a product → read its lots.
3. Orders → select ORD-2026-0004 → Allocate stock → read the shortfall.
4. Orders → select ORD-2026-0002 → Issue traceability certificate.
5. Documents → select it → Export to PDF.

## Guided walkthrough
Use **Guided walkthrough** in the sidebar. Next and Back move through eight steps, each opening the relevant page.

## Errors
Every refused action says what was refused and why, and nothing is changed. Feed errors are shown on the Overview and never block an order.

## Reset
Demonstration data is not reset from the UI. To start again, delete the data file and launch with the create-data option.
