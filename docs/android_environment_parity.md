# Android production / demo build boundary

Both variants now build the same `lib/main.dart` from one source revision. This change starts from the current production base. It does not copy the demo-only UI/features, assets, SQL, fixtures, Firebase values, or Paymob changes into production.

| Build | Package | OAuth / reset | App links | Data/services |
| --- | --- | --- | --- | --- |
| `--flavor prod` | `app.vsp.sports` | `io.supabase.fluttervsp` | `vspapp`; existing verified web host | Existing production Supabase and Firebase; existing auth and payment behavior |
| `--flavor staging` | `app.vsp.sports.designreview` | `io.supabase.fluttervsp.staging` | `vspapp.designreview`; no production web host | Existing isolated staging Supabase; no Firebase, native social auth, or Paymob until separately verified sandbox services are available |

Android refuses to initialize Supabase if the Flutter flavor and installed package do not match. Supabase overrides can only match the known public endpoint/key pair for that environment; staging also rejects supplied external-service overrides. Staging excludes the Google Services task and Firebase's automatic initialization provider. Demo invite links use the staging app scheme, not the production website. Staging builds cannot use the production signing properties. A staging test-release is opt-in and uses a debug key only; no dedicated signing has been verified. For routine review, use `flutter build apk --flavor staging --debug`.

## Rollout gates

- GitHub's normal Flutter CI builds the prod flavor. A separate PR-only job tests the configuration, builds a staging APK without app-service credentials and checks package/callbacks in its compiled manifest, and smoke-launches staging on an Android emulator. Neither job publishes or deploys. Install both on a test device and confirm independent login/reset storage, links and actual endpoints before publishing anything. Stage password-reset allowlisting must be checked in staging; social sign-in/payments remain off pending sandbox setup.
- Live Firebase setup already exists in the production workflow; there is no verified staging Firebase configuration. Don't copy production Firebase to the staging folder.
- Do not send this native change as a Shorebird patch to an older binary. Adapt the manual Shorebird workflows and validate an Android flavor-specific native release as a separate rollout gate. See [Shorebird's flavor guidance](https://docs.shorebird.dev/flavors/).
- iOS/web builds remain production-only. Separate iOS build schemes/signing and staging service identifiers are out of scope.
- Roll forward in reviewable slices: production-based UI/design system PRs; screens/assets; then feature RPCs and payments only after source/schema/sandbox parity is verified. Never copy demo media/seed rows or tracked Supabase CLI state into production.
