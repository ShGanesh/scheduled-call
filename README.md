# scheduled-call

A small iOS app that calls this iPhone at a chosen time: after a delay (or at a set time), the phone shows the
standard incoming-call screen (CallKit), on the lock screen too.

- Pick a delay or a time, type the name to show, tap **Schedule**.
- The app stays active in the background until then, then rings.
- Answer, decline or hang up as with any call. A log on screen records each step.

## Build

GitHub Actions builds an **unsigned** `.ipa` on every push to `main` (XcodeGen + Xcode on a macOS runner) and
attaches it to the release named `latest`. Install it with a sideloading tool that signs apps with your own
Apple ID.

## Notes

- No push notifications: the app has to stay running in the background between scheduling and ringing.
- iOS 17 or later.
