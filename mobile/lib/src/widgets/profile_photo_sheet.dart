import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../services/api_exception.dart';
import '../state/app_state.dart';
import '../theme/workmind_theme.dart';
import 'sweet_alert.dart';
import 'user_avatar.dart';

typedef ProfilePhotoBytePicker = Future<Uint8List?> Function(ImageSource source);

/// Detects raster image MIME type from file header magic bytes.
String detectRasterMimeType(Uint8List bytes) {
  if (bytes.length >= 8 &&
      bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4E &&
      bytes[3] == 0x47) {
    return 'image/png';
  }
  if (bytes.length >= 12 &&
      bytes[0] == 0x52 &&
      bytes[1] == 0x49 &&
      bytes[2] == 0x46 &&
      bytes[3] == 0x46 &&
      bytes[8] == 0x57 &&
      bytes[9] == 0x45 &&
      bytes[10] == 0x42 &&
      bytes[11] == 0x50) {
    return 'image/webp';
  }
  if (bytes.length >= 6 &&
      bytes[0] == 0x47 &&
      bytes[1] == 0x49 &&
      bytes[2] == 0x46 &&
      bytes[3] == 0x38) {
    return 'image/gif';
  }
  return 'image/jpeg';
}

/// Interactive WorkMind modal allowing users to add, replace, or remove their
/// profile photo from the device gallery or camera.
Future<bool> showProfilePhotoOptionsModal(
  BuildContext context, {
  required AppState state,
  ProfilePhotoBytePicker? customPicker,
}) async {
  final isKm = state.isKhmer;
  String t(String en, String km) => isKm ? km : en;
  final user = state.user;
  final hasPhoto = (user?.profile.avatarUrl?.trim().isNotEmpty ?? false);

  final picker =
      customPicker ??
      (ImageSource source) async {
        final file = await ImagePicker().pickImage(
          source: source,
          maxWidth: 512,
          maxHeight: 512,
          imageQuality: 84,
        );
        if (file == null) return null;
        return file.readAsBytes();
      };

  final result = await showWorkMindModalCard<bool>(
    context,
    barrierLabel: t('Profile Photo', 'រូបភាពប្រវត្តិរូប'),
    builder: (ctx) => _ProfilePhotoModalBody(
      state: state,
      hasPhoto: hasPhoto,
      picker: picker,
      t: t,
    ),
  );
  return result == true;
}

class _ProfilePhotoModalBody extends StatefulWidget {
  const _ProfilePhotoModalBody({
    required this.state,
    required this.hasPhoto,
    required this.picker,
    required this.t,
  });

  final AppState state;
  final bool hasPhoto;
  final ProfilePhotoBytePicker picker;
  final String Function(String en, String km) t;

  @override
  State<_ProfilePhotoModalBody> createState() => _ProfilePhotoModalBodyState();
}

class _ProfilePhotoModalBodyState extends State<_ProfilePhotoModalBody> {
  bool _busy = false;
  String? _error;

  String _apiErrorMessage(ApiException error) => error.statusCode == 404
      ? widget.t(
          'Profile photos are not available on the server yet. Please try again after the server is updated.',
          'មុខងាររូបភាពប្រវត្តិរូបមិនទាន់មានលើ Server ទេ។ សូមព្យាយាមម្ដងទៀត បន្ទាប់ពី Server ត្រូវបានអាប់ដេត។',
        )
      : error.message;

  Future<void> _pickAndUpload(ImageSource source) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final bytes = await widget.picker(source);
      if (!mounted) return;
      if (bytes == null || bytes.isEmpty) {
        setState(() => _busy = false);
        return;
      }
      final mime = detectRasterMimeType(bytes);
      await widget.state.uploadProfilePhotoBytes(bytes, mimeType: mime);
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = _apiErrorMessage(e);
        });
      }
    } on PlatformException {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = widget.t(
            'Unable to access photos or camera. Check app permissions.',
            'មិនអាចចូលប្រើរូបភាព ឬកាមេរ៉ាបានទេ។ សូមពិនិត្យការអនុញ្ញាត។',
          );
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = widget.t(
            'Could not update profile photo. Please try again.',
            'មិនអាចអាប់ដេតរូបភាពប្រវត្តិរូបបានទេ។ សូមព្យាយាមម្តងទៀត។',
          );
        });
      }
    }
  }

  Future<void> _remove() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.state.removeProfilePhoto();
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = _apiErrorMessage(e);
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = widget.t(
            'Could not remove profile photo. Please try again.',
            'មិនអាចលុបរូបភាពប្រវត្តិរូបបានទេ។',
          );
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    final user = widget.state.user;

    return WorkMindModalCard(
      badgeLabel: widget.t('PROFILE PHOTO', 'រូបភាពប្រវត្តិរូប'),
      title: widget.t('Profile photo', 'រូបភាពប្រវត្តិរូប'),
      subtitle: widget.t(
        'Your photo syncs across WorkMind Mobile and Web.',
        'រូបភាពរបស់អ្នកនឹង Sync ទាំងលើ Mobile និង Web។',
      ),
      icon: CupertinoIcons.camera_fill,
      palette: WorkMindModalPalette.brand,
      maxWidth: 380,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Stack(
              alignment: Alignment.center,
              children: [
                UserAvatar(
                  name: user?.name,
                  avatarUrl: user?.profile.avatarUrl,
                  size: 76,
                  showShadow: true,
                ),
                if (_busy)
                  Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.45),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: wm.dangerBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: wm.dangerBorder),
              ),
              child: Text(
                _error!,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: wm.dangerFg,
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          _PhotoActionTile(
            key: const ValueKey('profile-photo-gallery'),
            icon: CupertinoIcons.photo_on_rectangle,
            color: wm.brandForeground,
            title: widget.t('Choose from Gallery', 'ជ្រើសរើសពីវិចិត្រសាល'),
            subtitle: widget.t(
              'Select a JPG, PNG, or WebP photo',
              'ជ្រើសរូបភាព JPG, PNG ឬ WebP',
            ),
            enabled: !_busy,
            onTap: () => _pickAndUpload(ImageSource.gallery),
          ),
          const SizedBox(height: 10),
          _PhotoActionTile(
            key: const ValueKey('profile-photo-camera'),
            icon: CupertinoIcons.camera_fill,
            color: wm.infoFg,
            title: widget.t('Take a Photo', 'ថតរូបថ្មី'),
            subtitle: widget.t(
              'Capture directly with your camera',
              'ថតរូបផ្ទាល់ជាមួយកាមេរ៉ា',
            ),
            enabled: !_busy,
            onTap: () => _pickAndUpload(ImageSource.camera),
          ),
          if (widget.hasPhoto) ...[
            const SizedBox(height: 10),
            _PhotoActionTile(
              key: const ValueKey('profile-photo-remove'),
              icon: CupertinoIcons.trash,
              color: wm.dangerFg,
              title: widget.t('Remove Photo', 'លុបរូបភាពបច្ចុប្បន្ន'),
              subtitle: widget.t(
                'Revert back to monogram initials',
                'ត្រឡប់ទៅអក្សរកាត់ឈ្មោះវិញ',
              ),
              enabled: !_busy,
              isDanger: true,
              onTap: _remove,
            ),
          ],
        ],
      ),
      footer: WorkMindSecondaryButton(
        label: widget.t('Close', 'បិទ'),
        onTap: _busy ? null : () => Navigator.of(context).pop(false),
      ),
    );
  }
}

class _PhotoActionTile extends StatelessWidget {
  const _PhotoActionTile({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.enabled,
    this.isDanger = false,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final bool enabled;
  final bool isDanger;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    return Material(
      color: isDanger ? wm.dangerBg : wm.bgSubtle,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDanger ? wm.dangerBorder : wm.border,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, size: 18, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: isDanger ? wm.dangerFg : wm.textPrimary,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: wm.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                CupertinoIcons.chevron_right,
                size: 14,
                color: isDanger ? wm.dangerFg : wm.textFaint,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
