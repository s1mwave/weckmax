# komet_crypto (Flutter)

`dart:ffi` bindings for the C core in the repository root. The native library is
compiled from `../../CMakeLists.txt` (Android, Linux, Windows) or from the
forwarder files in `ios/Classes` and `macos/Classes` (CocoaPods). On the web
every call throws `KometCryptoException(CryptoStatus.unavailable)`.

Add to an app:

```yaml
komet_crypto:
  git:
    url: https://github.com/KometTeam/komet-crypto-core.git
    path: flutter/komet_crypto
    ref: <commit>
```

Tests run against the host build of the core: `make shared` in the repository
root, then `flutter test` here.
