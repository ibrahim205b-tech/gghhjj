# الاختبارات — Tests

```bash
cd hajji_expenses
flutter test                                   # 41 tests
flutter test tool/screenshots_test.dart --update-goldens   # screenshots in docs/hajji/screenshots
```
All tests use throw-away in-memory (or temporary-file) SQLite databases with test data only.

| Requested scenario | Test | Result |
|---|---|---|
| 1. Register an expense while online | `records amount, automatic date/time…`; widget `register an expense from a category button` | ✅ |
| 2. Register while offline | Same tests: no network code is involved in registration (offline-first by design) | ✅ |
| 3. Multiple expenses | `multiple expenses and daily totals` | ✅ |
| 4. Restart and verify persistence | `data survives closing and reopening the database` (real file) | ✅ |
| 5. Daily totals | `multiple expenses and daily totals`, `estimated balance and expense ratio` | ✅ |
| 6. Edit and cancel | `admin edit keeps original timestamp…` | ✅ |
| 7. Daily PDF report | `Arabic receipt and daily report PDFs…` | ✅ (also rendered and reviewed visually) |
| 8. CSV export | `CSV export escapes commas and has a BOM` | ✅ |
| 9. WhatsApp sharing | `WhatsApp message contains all required fields` (message content). Opening WhatsApp itself needs a real phone | ✅ / needs device |
| 10. Unavailable printers | `unavailable printers give clear Arabic errors` | ✅ |
| 11. Backup and restore | `backup verifies checksum and restores identical data…` | ✅ |

Workers & shifts (v1.1): once-per-shift handover, idempotent tap, reset by manager only, cancelled payment frees the worker, DB unique index, wage changes apply to future only, **upgrade of an existing v1 database without data loss**, backup/restore of workers and shifts, and the full widget flow (تسليم → تم التسليم → تصفير).

Also covered: Iraqi money formatting and Arabic-digit input, Baghdad midnight boundary, PIN rules/hashing/lockout, duplicate submission, invalid amounts, DB-level protection (no delete, immutable origin fields, immutable audit log), category lifecycle, employee permission limits, last-admin protection, day lock/reopen with audit, ESC/POS encodings (raster bands, column mode), first-run setup, PIN screen, every tab on phone and tablet sizes.

Bugs found by tests/screenshots and fixed: in-memory DB sharing between tests; stat tiles overflowing with large fonts; invisible employee name on the PIN screen; misleading negative balance shown before sales were entered; mirrored parentheses in the PDF footnote.

Not verifiable here (needs hardware/accounts): installing on a physical phone, real WhatsApp opening, physical Bluetooth/LAN thermal printers, WhatsApp Cloud API delivery.
