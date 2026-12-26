# External API integrations

All calls use the built-in `4D.HTTPRequest` (GET, 20 s timeout) through `cs.Feeds.fetch`. Every response is cached in `ApiCache` with its retrieval time. A failed call returns an explicit message. A stale cached copy is used only when labelled as cached.

| Source | Endpoint | Used for | Cache | Fallback |
|---|---|---|---|---|
| Open Food Facts | `https://world.openfoodfacts.org/api/v2/product/{gtin}.json` | Barcode enrichment: name, brand (only if empty), Nutri-Score, retrieval time | 7 days | Cached copy; otherwise "unavailable" |
| Open-Meteo | `https://api.open-meteo.com/v1/forecast` (daily max/min temperature, precipitation, 7 days) | Forecast for a supplier region | 3 hours | Cached copy; otherwise "unavailable" |
| Frankfurter | `https://api.frankfurter.dev/v1/latest?base=EUR&symbols=…` (ECB reference rates) | FX snapshot at order confirmation; dashboard rates | 6 hours; history kept in ExchangeRate | Cached copy marked stale |

Recorded responses used as parser fixtures (`Resources/fixtures/`): one Frankfurter response, one Open Food Facts product (Passata di Pomodoro, GTIN 8005110630408), one Open-Meteo forecast for Westland. The acceptance tests parse these offline. Live calls are also made in the tests; a failed live call fails the test.

Open Food Facts asks clients to identify themselves; the User-Agent is `4D-Provenance-Demo/1.0 (desktop demonstration)`. No personal data is sent.
