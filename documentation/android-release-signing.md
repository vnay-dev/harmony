# Android release signing (first-time setup)

Google Play will not accept a production app signed with the debug keystore.
Do this once, keep the keystore safe, and never commit it.

## 1. Create an upload keystore

In a terminal, from the `android/` folder:

```bash
keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Remember the passwords and the `upload` alias.

## 2. Configure Harmony

1. Copy `android/key.properties.example` to `android/key.properties`.
2. Fill in `storePassword`, `keyPassword`, `keyAlias`, and `storeFile`.
3. Keep `upload-keystore.jks` in `android/` (already gitignored).

Example `key.properties`:

```properties
storePassword=YOUR_STORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=upload
storeFile=../upload-keystore.jks
```

## 3. Build the Play upload

```bash
flutter build appbundle --release
```

Output: `build/app/outputs/bundle/release/app-release.aab`

## 4. Back up

Store the `.jks` file and passwords in a password manager / secure backup.
Losing them makes future updates to the same Play listing much harder.
