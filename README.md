# Gumbox Mobile

Flutter monorepo containing the **Customer** (`customer/`) and **Vendor** (`vendor/`) mobile apps backed by the shared `packages/gumbox_ui` package, connected directly to the live Laravel API (`C:\wamp64\www\gumbox-be`).

All dummy and demo data has been removed — both apps communicate exclusively with the live `/api/v1` endpoints.

## Structure

- `customer/` — Gumbox Customer app (`GumboxApp(isVendor: false)`)
- `vendor/` — Gumbox Vendor app (`GumboxApp(isVendor: true)`)
- `packages/gumbox_ui/` — Shared design tokens, 17 custom SVG icons, models, REST API client (`50/50` Customer & Vendor endpoints wired), modular state store, and all Customer & Vendor screens/bottom sheets.

## Run

```bash
# Customer app
cd customer
flutter pub get
flutter run

# Vendor app
cd vendor
flutter pub get
flutter run
```

Default backend URL: `http://192.168.1.34:8001/api/v1` (editable right on the sign-in screen with a **Test** button, or override with `--dart-define=GUMBOX_API_URL=...`).

### Test Accounts
- **Customer**: `vedcustomer@gmail.com` / `Admin@123`
- **Vendor**: `vedvendor@gmail.com` / `Admin@123`
