# 3D Model Viewer (Flutter + Three.js)

Interactive Flutter application that embeds a Three.js scene inside a `WebView` to preview remote 3D assets with orbit controls, camera dolly, and BLoC-driven state management.

## App Preview
<p align="center">
  <img src="assets/images/Screenshot_20251110-230047.png" alt="Splash & Loader" width="200" />
  <img src="assets/images/Screenshot_20251110-230058.png" alt="Manual Controls" width="200" />
  <img src="assets/images/Screenshot_20251110-230109.png" alt="Caching Status" width="200" />
  <img src="assets/images/Screenshot_20251110-230125.png" alt="Formats Showcase" width="200" />
</p>

## Features
- Load `.gltf`, `.glb`, `.dae` (Collada), and `.fbx` assets from any HTTPS endpoint.
- Caches downloaded models on-device (temporary directory) and reuses them for subsequent loads.
- JavaScript-side loader overlay with graceful error reporting back to Flutter.
- Adjustable rotation (X/Y/Z) and zoom sliders wired to the viewer through BLoC events.
- Orbit controls with damping, ambient + directional lighting, and auto-normalized model scaling.

## Requirements
- Flutter 3.9.2+
- Android Studio / Xcode for device targets
- Android SDK & platform tools
- A device/simulator capable of running Flutter apps

## Getting Started
1. Install Flutter and confirm `flutter doctor` passes.
2. Clone or copy this project to a path **without spaces** (e.g. `C:\FlutterProjects\model_app`).
3. Fetch dependencies:
   ```bash
   flutter pub get
   ```

### Running the app
```bash
flutter run
```
By default the home screen provides a sample glTF URL. Replace it with your server URL and tap **Load** to download/cache/display the model.

### Loading custom models
- The URL must point directly to a `.gltf`, `.glb`, `.dae`, or `.fbx` file and be accessible over HTTPS.
- For `.gltf`/`.dae`, prefer self-contained assets (embedded buffers/textures). External references are not currently bundled into the cache.
- Large binary models can take a few seconds to base64-encode before they reach the WebView; the in-web loader overlay and Flutter SnackBars keep you informed.

## Architecture Overview
- **Flutter UI** (`lib/features/model_viewer/presentation/pages`) renders the WebView, URL input, and control sliders.
- **BLoC layer** (`presentation/bloc`) validates requests, exposes loading / loaded / error states, and mirrors control values.
- **Caching service** (`lib/features/model_viewer/data/model_cache_service.dart`) downloads models once, writes them to `getTemporaryDirectory()/model_cache`, and returns the cached file path with metadata.
- **Three.js bridge** (`assets/js/model_viewer.html`) powers rendering, handles inline model payloads, exposes orbit controls, and reports loader status/errors back to Flutter through a JavaScript channel.

## Caching Strategy
- Each URL is SHA-1 hashed to produce a deterministic file name with the original extension.
- On load:
  1. The BLoC asks the cache service for the model.
  2. If cached, the file path is returned immediately; otherwise it is downloaded and persisted.
  3. The WebView receives a base64 payload of the cached bytes and parses it with the correct Three.js loader.
- Cached files live in the OS temporary directory. Clearing app data or running `flutter clean` may remove them.

## Troubleshooting
- **Gradle cannot create directories with spaces**: move the project to a path without spaces or use `subst` to map a temporary drive letter before running `flutter run`.
- **Model loads forever / spinner stuck**: ensure the URL responds with the correct MIME type and that the asset is self-contained (no external textures for now).
- **Viewer errors**: look for SnackBars emitted by the viewer (e.g., unsupported format, corrupted file). Use `flutter run -v` for verbose logs.

## Future Enhancements
- Serve cached files directly via a local HTTP server to avoid base64 overhead.
- Bundle external texture/bin resources referenced by `.gltf` or `.dae`.
- Add unit tests around the cache service and loader error handling.
