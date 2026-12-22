# kakeibo_flutter

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Android実機をWSL2に接続する

FlutterアプリをAndroid実機（Galaxy S25 Ultra）で実行するための手順。

### 1. USBデバイスの確認（Windows PowerShell）

```powershell
usbipd list
```

Android端末のBUSIDを確認する。

### 2. USBデバイスをWSL2に接続（Windows PowerShell）

```powershell
usbipd attach --wsl --busid 1-5
```

※ `1-5` はBUSIDの例。実際に `usbipd list` で確認した番号を指定する。

### 3. Android端末の接続確認（WSL2）

```bash
adb devices -l
```

端末が `device` と表示されれば接続完了。

### 4. Rails APIへのポート転送（WSL2）

```bash
adb reverse tcp:3000 tcp:3000
```

Android端末からWSL2上で起動しているRails API（ポート3000）にアクセスできるようにする。

### 5. Rails APIの起動（WSL2）

```bash
cd ~/hello_app_api
bin/rails server -b 0.0.0.0 -p 3000
```

### 6. Flutterアプリの起動（別のWSL2ターミナル）

```bash
cd ~/Kakeibo_flutter
flutter run -d R5CY233GL1N
```

### 補足

WSL2やAndroid端末を再起動した場合は、USB接続とADBのポート転送を再設定する。

- Windows側：`usbipd list` → `usbipd attach`
- WSL2側：`adb devices -l` → `adb reverse`
