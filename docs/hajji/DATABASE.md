# قاعدة البيانات — Database (صرفيات الحجي)

SQLite file `alhajji_expenses.db` in the app's private storage. Schema: `hajji_expenses/lib/data/database.dart` (versioned migrations via `PRAGMA user_version`; never edit a released migration, append a new one).

## Conventions
- Money: `INTEGER` whole Iraqi dinars. No floating point.
- Timestamps: UTC ISO-8601 strings (`created_at`, …). Displayed in Baghdad time (fixed UTC+03:00, Iraq has no DST).
- `business_date`: the **working day** of the expense. A working day starts at `app_settings.day_start_hour` (default 6 since schema v3), so an expense at 01:30 belongs to the previous evening. Receipts still show the real calendar date and time. Changing the hour re-assigns past expenses except on locked days.
- IDs: UUID v4 text. Expenses also have a sequential `receipt_no` printed on receipts.

## Tables
| Table | Purpose | Key constraints |
|---|---|---|
| `users` | Admins and employees | `role IN ('admin','employee')`; `pin_hash` = PBKDF2-HMAC-SHA256 (120k iterations, random salt); lockout fields |
| `expense_categories` | Categories (6 defaults seeded) | unique `name`; `active` flag (disable instead of delete) |
| `expenses` | Every expense | `amount > 0`; unique `receipt_no`; unique `request_id` (duplicate-submission guard); FK to user/category; `status IN ('active','cancelled')`; triggers: **no DELETE**, and `created_at`, `created_by`, `receipt_no`, `request_id` can never change |
| `daily_sales` | Sales entered per business day | PK `business_date`; `amount >= 0` |
| `daily_closings` | Reviewed/locked days with frozen totals | PK `business_date`; `locked`; reopen fields |
| `audit_logs` | Every action with user, time, before/after JSON and reason | triggers: **no UPDATE, no DELETE** |
| `workers` (v2) | Workers and their fixed daily wage | `daily_wage > 0`; `active` flag |
| `shifts` (v2) | Wage shifts; one open at a time | unique index on the open shift; closing stores count and total |
| `app_settings` | Restaurant name, WhatsApp number, currency, auto-lock… | PK `key` |

`expenses` gained `worker_id` and `shift_id` in v2, with a unique index on `(worker_id, shift_id)` for active rows: a worker's wage can be handed over only once per shift.

Indexes: `expenses(business_date, status)`, `expenses(category_id)`, `expenses(title)`, `audit_logs(at)`, `audit_logs(entity, entity_id)`.

## Business rules enforced in code (domain/services)
- Registration: amount 1 … 1,000,000,000; date/time from the device clock; same `request_id` returns the existing row.
- Edit / cancel: admin only (or employee with an admin PIN approval), reason required, original timestamp kept, before/after stored in `audit_logs`. Cancellation is a soft status change.
- Locked day: employees cannot add/edit; admins must give a reason; closing totals are recalculated and the change is audited.
- Totals and reports exclude cancelled expenses.
- Estimated balance = sales − expenses for the day. It is labelled as an estimate everywhere, not accounting profit.
