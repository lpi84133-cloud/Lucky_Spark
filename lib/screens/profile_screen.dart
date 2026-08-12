import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../core/audio.dart';
import '../core/game_data.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ImagePicker _picker = ImagePicker();
  bool _busy = false;
  String? _error;

  Future<void> _pick(ImageSource source) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final XFile? file = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 88,
      );
      if (file == null) {
        setState(() => _busy = false);
        return;
      }
      // Copy into the app's own directory so the avatar survives restarts.
      final dir = await getApplicationDocumentsDirectory();
      final ext = file.path.split('.').last.toLowerCase();
      final safeExt = (ext == 'png' || ext == 'jpg' || ext == 'jpeg')
          ? ext
          : 'jpg';
      final dest = File(
          '${dir.path}/avatar_${DateTime.now().millisecondsSinceEpoch}.$safeExt');
      await dest.writeAsBytes(await file.readAsBytes(), flush: true);

      // Remove the previous avatar file if we own it.
      final old = GameData.instance.avatarPath;
      if (old != null && old != dest.path) {
        final oldFile = File(old);
        if (await oldFile.exists()) {
          await oldFile.delete();
        }
      }
      GameData.instance.setAvatar(dest.path);
      Sfx.instance.play(Sfx.reward);
    } catch (e) {
      setState(() => _error =
          'Could not load the photo. Please try another image or source.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _removePhoto() async {
    final old = GameData.instance.avatarPath;
    GameData.instance.setAvatar(null);
    if (old != null) {
      final f = File(old);
      if (await f.exists()) await f.delete();
    }
    setState(() {});
  }

  void _showPhotoOptions() {
    Sfx.instance.play(Sfx.menuOpen);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: const BoxDecoration(
            color: LsColors.bgPanel,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 18),
              Text('Profile photo',
                  style: LsText.body(18, weight: FontWeight.w900)),
              const SizedBox(height: 16),
              _sheetAction(Icons.photo_camera, 'Take a photo', () {
                Navigator.of(ctx).pop();
                _pick(ImageSource.camera);
              }),
              const SizedBox(height: 10),
              _sheetAction(Icons.photo_library, 'Choose from gallery', () {
                Navigator.of(ctx).pop();
                _pick(ImageSource.gallery);
              }),
              if (GameData.instance.avatarPath != null) ...[
                const SizedBox(height: 10),
                _sheetAction(Icons.delete_outline, 'Remove photo', () {
                  Navigator.of(ctx).pop();
                  _removePhoto();
                }, danger: true),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _sheetAction(IconData icon, String label, VoidCallback onTap,
      {bool danger = false}) {
    final color = danger ? LsColors.danger : LsColors.cyan;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.6)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 12),
            Text(label, style: LsText.body(15, weight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }

  Future<void> _editName() async {
    final controller =
        TextEditingController(text: GameData.instance.playerName);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: LsColors.bgPanel,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Player name',
            style: LsText.body(18, weight: FontWeight.w900)),
        content: TextField(
          controller: controller,
          maxLength: 16,
          style: LsText.body(16),
          decoration: InputDecoration(
            counterStyle: LsText.body(11, color: Colors.white38),
            enabledBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: Colors.white24)),
            focusedBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: LsColors.cyan)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Cancel', style: LsText.body(14, color: Colors.white60)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text),
            child: Text('Save', style: LsText.body(14, color: LsColors.gold)),
          ),
        ],
      ),
    );
    if (result != null) {
      GameData.instance.setPlayerName(result);
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = GameData.instance;
    return NeonBackground(
      scrim: 0.5,
      child: AnimatedBuilder(
        animation: data,
        builder: (context, _) {
          return Column(
            children: [
              const ScreenHeader(title: 'Profile', trailing: CoinBalance()),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(22, 8, 22, 28),
                  children: [
                    Center(
                      child: Stack(
                        alignment: Alignment.bottomRight,
                        children: [
                          AvatarCircle(size: 132, path: data.avatarPath),
                          GestureDetector(
                            onTap: _showPhotoOptions,
                            child: Container(
                              padding: const EdgeInsets.all(9),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: const LinearGradient(
                                    colors: LsColors.goldGradient),
                                border: Border.all(
                                    color: LsColors.bgDeep, width: 3),
                              ),
                              child: const Icon(Icons.photo_camera,
                                  size: 20, color: Color(0xFF3A1E00)),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (_busy)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.only(bottom: 10),
                          child: SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                                strokeWidth: 2.4, color: LsColors.gold),
                          ),
                        ),
                      ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(_error!,
                            textAlign: TextAlign.center,
                            style: LsText.body(12, color: LsColors.danger)),
                      ),
                    Center(
                      child: GestureDetector(
                        onTap: _editName,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(data.playerName, style: LsText.title(26)),
                            const SizedBox(width: 8),
                            const Icon(Icons.edit,
                                size: 18, color: Colors.white54),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    NeonButton(
                      label: 'CHANGE PHOTO',
                      icon: Icons.add_a_photo,
                      height: 52,
                      fontSize: 16,
                      onTap: _showPhotoOptions,
                    ),
                    const SizedBox(height: 20),
                    NeonPanel(
                      glow: LsColors.cyan,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Career',
                              style:
                                  LsText.body(16, weight: FontWeight.w900)),
                          const SizedBox(height: 10),
                          _row('Best distance', '${data.highDistance} m'),
                          _row('Runs completed', '${data.totalRuns}'),
                          _row('Coins earned', '${data.totalCoinsCollected}'),
                          _row('Best Spark Streak', 'x${data.bestStreak}'),
                          _row('Awards',
                              '${data.unlockedAchievements.length}/${data.achievements.length}'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Your photo and name are stored only on this device and '
                      'are never uploaded anywhere.',
                      textAlign: TextAlign.center,
                      style: LsText.body(11, color: Colors.white38),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _row(String k, String v) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(k, style: LsText.body(13, color: Colors.white60)),
          Text(v, style: LsText.body(14, weight: FontWeight.w800)),
        ],
      ),
    );
  }
}
