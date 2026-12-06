import 'package:flutter/material.dart';

import '../services/app_state.dart';
import '../theme/app_colors.dart';

/// Shows a one-sentence Just-in-Time permission rationale before OS prompts.
Future<bool> ensureDemoPermission(
  BuildContext context,
  VabcAppState state,
  DemoPermission permission,
) async {
  if (state.isPermissionGranted(permission)) return true;

  final s = state.strings;
  final (title, message, icon) = switch (permission) {
    DemoPermission.camera => (
        s.allowCamera,
        s.cameraRationale,
        Icons.camera_alt_outlined,
      ),
    DemoPermission.photos => (
        s.allowPhotos,
        s.photosRationale,
        Icons.photo_library_outlined,
      ),
    DemoPermission.location => (
        s.allowLocation,
        s.locationRationale,
        Icons.location_on_outlined,
      ),
  };

  final approved = await showDialog<bool>(
    context: context,
    builder: (dialogCtx) => AlertDialog(
      icon: Icon(icon, size: 28, color: VabcColors.cerulean),
      title: Text(title),
      content: Text(
        message,
        style: Theme.of(dialogCtx).textTheme.bodyLarge?.copyWith(fontSize: 14),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(dialogCtx).pop(false),
          child: Text(s.notNow),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(dialogCtx).pop(true),
          child: Text(s.continueLabel),
        ),
      ],
    ),
  );

  if (approved == true) {
    state.grantPermission(permission);
    return true;
  }
  return false;
}
