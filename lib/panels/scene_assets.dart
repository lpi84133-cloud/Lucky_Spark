// ============================================================
// SceneAssets — asset paths used only by the online portal
// ============================================================
// The `Lucky_Spark_additional_assets` folder segment is unique to this
// project. Every rename here must be reflected in `pubspec.yaml`
// under `flutter.assets` — otherwise the AssetBundle throws at
// runtime.
// ============================================================

class SceneAssets {
  SceneAssets._();

  static const String _root = 'assets/Lucky_Spark_additional_assets';

  static const String verticalLoading = '$_root/Vertical_Loading_Screen.webp';
  static const String horizontalLoading =
      '$_root/Horizontal_Loading_Screen.webp';

  static const String verticalNoWifi = '$_root/Vertical_Nowifi_Screen.webp';
  static const String horizontalNoWifi =
      '$_root/Horizontal_Nowifi_Screen.webp';

  static const String verticalNotifications =
      '$_root/Vertical_Notifications_Screen.webp';
  static const String horizontalNotifications =
      '$_root/Horizontal_Notifications_Screen.webp';

  static const String gameName = '$_root/Game_Name.webp';
}
