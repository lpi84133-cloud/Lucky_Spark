// ============================================================
// SceneAssets — asset paths used only by the online portal
// ============================================================
// The `LS_Scene_Frames` folder segment and every filename inside it
// are unique to this project (the previous portfolio-wide templated
// names `Vertical_Loading_Screen.webp` / `Horizontal_Nowifi_Screen.webp`
// etc. were replaced during the uniqification pass).
//
// Any rename here must also be reflected in `pubspec.yaml` under
// `flutter.assets` — otherwise the AssetBundle throws at runtime.
// ============================================================

class SceneAssets {
  SceneAssets._();

  static const String _root = 'assets/LS_Scene_Frames';

  static const String verticalLoading = '$_root/boot_backdrop_v.webp';
  static const String horizontalLoading = '$_root/boot_backdrop_h.webp';

  static const String verticalNoWifi = '$_root/offline_backdrop_v.webp';
  static const String horizontalNoWifi = '$_root/offline_backdrop_h.webp';

  static const String verticalNotifications = '$_root/notify_backdrop_v.webp';
  static const String horizontalNotifications = '$_root/notify_backdrop_h.webp';

  static const String gameName = '$_root/brand_logo.webp';
}
