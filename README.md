# Paete Food Delivery — Flutter Android MVP starter

A red-and-white Flutter starter for a single Android app with Customer, Seller and Rider entry points.

## Current scope

- Flutter app shell and role-switching UI
- Supabase email/password authentication scaffold
- Customer restaurant discovery placeholder
- Seller dashboard placeholder, including seller-owned GCash details
- Rider dashboard placeholder
- Supabase SQL schema for profiles, stores, products, addresses, orders, order items, riders, deliveries and reviews
- Initial RLS policies

**This is a starter project, not a production-ready delivery platform yet.** The screens for browsing, ordering, dispatch, GPS, proof-of-payment upload, payment verification and admin operations are placeholders or database foundations. Do not accept real customer payments/orders until those workflows and security policies are implemented and tested.

## Requirements

- Flutter SDK (stable)
- Android Studio / Android SDK
- A Supabase project

## 1. Create the Supabase backend

1. Create a project at https://supabase.com.
2. Open **SQL Editor** in the Supabase dashboard.
3. Run `supabase/migrations/0001_initial_schema.sql`.
4. In **Project Settings → API**, copy the Project URL and anon/public key.
5. In Authentication settings, configure email confirmation as desired for testing.

Never put the Supabase `service_role` key in this app. The mobile app must use only the anon/public key. Keep privileged operations on a trusted server/Edge Function.

## 2. Configure and run

Generate the Android platform folder once (the starter ZIP focuses on source and backend files):

```bash
flutter create . --platforms=android
```

Then run from this folder:

```bash
flutter pub get
flutter run \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_SUPABASE_ANON_KEY
```

To build an APK:

```bash
flutter build apk --release \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_SUPABASE_ANON_KEY
```

The APK will be generated at `build/app/outputs/flutter-apk/app-release.apk`.

If no Supabase values are supplied, the app opens a setup screen.

## 3. Important product rules to implement next

- Account role must be assigned/approved by a trusted workflow. Public sign-up always creates a customer; never allow a client to self-assign admin.
- Seller GCash: each store owns its own GCash account name, number and QR. Customer submits reference number and proof; seller verifies against their own transaction before accepting/fulfilling the paid order.
- COD: collect cash on delivery and record collection/settlement status.
- Delivery: each order must use either `platform` rider dispatch or a seller's own rider. Add explicit rider acceptance and pickup/delivery confirmation.
- Nearby towns: store a municipality and delivery zone per store; calculate and display delivery fee before checkout. Do not assume all towns have the same fee.
- Order totals and prices must be validated server-side. Do not trust totals sent by the phone.
- Add admin-only approval, refund/dispute and audit workflows before public launch.

## 4. Suggested next build sequence

1. Complete registration and role approval.
2. Store onboarding and menu CRUD with image storage.
3. Customer cart, address book and checkout.
4. Server-side order creation and seller order inbox.
5. GCash proof upload and seller verification.
6. Rider dispatch (platform and seller-assigned).
7. Live location, push notifications and admin dashboard.
8. Security review and closed beta testing in Paete.

## Brand

- Primary red: `#C62828`
- Background cream: `#FFF8F2`
- Ink: `#252525`

Tagline: **Your town. Your food. Delivered.**
