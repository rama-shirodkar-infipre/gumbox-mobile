# Gumbox Mobile

Flutter monorepo containing the **Customer** (`customer/`) and **Vendor** (`vendor/`) mobile apps backed by the shared `packages/gumbox_ui` package.

The UI matches the `Gumbox_UI_Source` design system and screens (exact palette, typography, 17 custom vector icons, sticky brand bar + `?` Page Help, 4-tab bottom navigation, and bottom-sheet flows).

## Structure

- `customer/` — Gumbox Customer app (`GumboxApp(isVendor: false)`)
- `vendor/` — Gumbox Vendor app (`GumboxApp(isVendor: true)`)
- `packages/gumbox_ui/` — Shared design tokens, icons, models, REST API client (`gumbox-be` `/api/v1`), state store, and all Customer & Vendor screens/bottom sheets.

## Run

```bash
cd customer # or cd vendor
flutter pub get
flutter run
```

To point at a custom Laravel backend URL (defaults to `http://192.168.1.34:8001/api/v1` — overrideable via the **API base URL** field on the Live API sign-in tab or `--dart-define`):

```bash
flutter run --dart-define=GUMBOX_API_URL=http://192.168.1.34:8001/api/v1
```

Each sign-in screen includes a **Demo mode** / **Live API** switcher:
- **Demo mode**: Uses the exact prototype sample data (`vedcustomer@gmail.com` / `vedvendor@gmail.com`, password `Admin@123`) so every screen and bottom sheet works offline.
- **Live API**: Connects directly to the Sanctum-authenticated endpoints in `C:\wamp64\www\gumbox-be`.
