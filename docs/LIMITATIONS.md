# Limitations

- **GUI not verified.** The 4D application was launched on a fresh data file, but macOS accessibility was not granted to automation, so the window was not inspected or captured. Visual layout, dark appearance and button wiring are unverified in the running application. Form objects compile; their rendering does not.
- **No runtime screenshots** were captured. The site contains no desktop screenshots.
- **Walkthrough** text is built in (`cs.Tour`) but the "Do it for me" automation is not implemented.
- **Concurrency.** Single-user design. Conflicting saves are detected only through the save status (stamp changes). There are no record locks, so two users can still interleave reads and writes.
- **Stock is computed on read.** Plans and totals are correct for one process. Under heavy concurrent allocation a plan can be stale by the time it commits; the commit then re-plans inside its transaction, but this has not been load-tested.
- **Synthetic data.** Suppliers, buyers, lots, deliveries and orders are invented and deterministic. Only three products carry real GTINs; the rest are fresh produce with no barcode.
- **Seeded orders have no FX snapshot.** The seed confirms offline, so those orders show EUR only. Live confirmation snapshots the rate when the network answers.
- **Documents.** Three types are implemented. PDF output uses the native print engine. The visual design has not been reviewed against the printed page beyond the rendered check of two PDFs.
- **Feeds are read-only** and enrich data; no business rule depends on them.
- **Deferred.** Hero animations, saved searches UI, dashboards with charts, multilingual UI, and an Astro deployment.
- **OpenRouter** was not available (missing API key), so no generated graphics or copy were produced.
