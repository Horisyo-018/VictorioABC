import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../core/config/app_strings.dart';
import '../../core/services/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/clinical_tag.dart';
import '../../core/widgets/ios_motion.dart';
import '../../core/widgets/vabc_card.dart';

/// Pushes the RA 10173 Privacy Policy route with iOS transition.
Future<void> openPrivacyPolicyScreen(BuildContext context) {
  return Navigator.of(context).push<void>(
    CupertinoPageRoute<void>(
      builder: (_) => const PrivacyPolicyScreen(),
    ),
  );
}

/// Opens the RA 10173 Privacy Policy in-app without discarding sign-up form input.
Future<void> showPrivacyPolicySheet(BuildContext context) {
  return showVabcSheet<void>(
    context: context,
    builder: (sheetCtx) {
      final s = VabcStrings.of(sheetCtx);
      return SafeArea(
        child: _LegalSheetContainer(
          title: s.privacySheetTitle,
          subtitle: s.privacySheetSubtitle,
          bannerTitle: s.privacyBannerTitle,
          bannerBody: s.privacyBannerBody,
          sections: s.privacySections,
        ),
      );
    },
  );
}

/// Opens Terms of Service in-app without discarding sign-up form input.
Future<void> showTermsOfServiceSheet(BuildContext context) {
  return showVabcSheet<void>(
    context: context,
    builder: (sheetCtx) {
      final s = VabcStrings.of(sheetCtx);
      return SafeArea(
        child: _LegalSheetContainer(
          title: s.termsOfService,
          subtitle: s.termsSheetSubtitle,
          bannerTitle: s.termsBannerTitle,
          bannerBody: s.termsBannerBody,
          sections: s.termsSections,
        ),
      );
    },
  );
}

/// Opens Accessibility & Support contact sheet (Profile bottom legal link).
Future<void> showAccessibilitySupportSheet(BuildContext context) {
  return showVabcSheet<void>(
    context: context,
    builder: (_) => const _AccessibilitySupportSheet(),
  );
}

/// Opens independent Notification & Marketing consent toggles (Profile Settings).
Future<void> showNotificationPreferencesSheet(
  BuildContext context,
  VabcAppState state,
) {
  return showVabcSheet<void>(
    context: context,
    builder: (_) => ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final p = VabcColors.of(context);
        final s = state.strings;

        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                VabcSheetChrome(
                  title: s.notifSheetTitle,
                  subtitle: s.notifSheetSubtitle,
                ),
                const SizedBox(height: 14),
                VabcCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: <Widget>[
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: <Widget>[
                            VabcTintedIconBox(
                              icon: CupertinoIcons.bell_fill,
                              size: 34,
                              radius: 9,
                              backgroundColor: p.ceruleanSoft,
                              iconColor: p.ceruleanText,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    s.pepDoseReminders,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    s.pepDoseRemindersSub,
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            CupertinoSwitch(
                              value: state.pepRemindersEnabled,
                              activeTrackColor: VabcColors.cerulean,
                              inactiveTrackColor: p.surfaceSubtle,
                              onChanged: state.togglePepReminders,
                            ),
                          ],
                        ),
                      ),
                      const Divider(indent: 60),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: <Widget>[
                            VabcTintedIconBox(
                              icon: CupertinoIcons.mail,
                              size: 34,
                              radius: 9,
                              backgroundColor: p.navySoft,
                              iconColor: p.navyText,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    s.promoUpdates,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    s.promoUpdatesSub,
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            CupertinoSwitch(
                              value: state.marketingOptIn,
                              activeTrackColor: VabcColors.cerulean,
                              inactiveTrackColor: p.surfaceSubtle,
                              onChanged: state.toggleMarketingOptIn,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

/// Mandatory in-app Account Deletion flow required by App Store & Google Play.
Future<void> showDeleteAccountSheet(
  BuildContext context,
  VabcAppState state,
) {
  return showVabcSheet<void>(
    context: context,
    builder: (_) => _DeleteAccountSheet(state: state),
  );
}

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);
    final topPad = MediaQuery.paddingOf(context).top;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(56),
        child: VabcFrostedBar(
          opacity: 0.86,
          blurSigma: 22,
          border: Border(
            bottom: BorderSide(
              color: p.border.withValues(alpha: 0.65),
              width: 0.5,
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: AppBar(
              title: Text(s.privacySheetTitle),
              centerTitle: true,
              backgroundColor: Colors.transparent,
            ),
          ),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, topPad + 70, 16, 28),
        children: <Widget>[
          AccentInfoStrip(
            accentColor: p.navyText,
            backgroundColor: p.navySoft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  s.privacyBannerTitle,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: p.navyText,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  s.privacyBannerBody,
                  style: TextStyle(fontSize: 13, color: p.heading),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          VabcSectionHeader(title: s.clinicalPrivacyStandards),
          ...s.privacySections.map(
            (sec) => _PolicySection(title: sec.$1, body: sec.$2),
          ),
        ],
      ),
    );
  }
}

class _LegalSheetContainer extends StatelessWidget {
  const _LegalSheetContainer({
    required this.title,
    required this.subtitle,
    required this.bannerTitle,
    required this.bannerBody,
    required this.sections,
  });

  final String title;
  final String subtitle;
  final String bannerTitle;
  final String bannerBody;
  final List<(String, String)> sections;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.82,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 12, 8),
            child: VabcSheetChrome(title: title, subtitle: subtitle),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              children: <Widget>[
                AccentInfoStrip(
                  accentColor: p.navyText,
                  backgroundColor: p.navySoft,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        bannerTitle,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: p.navyText,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        bannerBody,
                        style: TextStyle(
                          fontSize: 13,
                          color: p.heading,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                ...sections.map((s) => _PolicySection(title: s.$1, body: s.$2)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PolicySection extends StatelessWidget {
  const _PolicySection({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: VabcCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(
              body,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontSize: 13.5,
                    height: 1.45,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AccessibilitySupportSheet extends StatefulWidget {
  const _AccessibilitySupportSheet();

  @override
  State<_AccessibilitySupportSheet> createState() =>
      _AccessibilitySupportSheetState();
}

class _AccessibilitySupportSheetState
    extends State<_AccessibilitySupportSheet> {
  final _messageCtrl = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _messageCtrl.dispose();
    super.dispose();
  }

  void _submitSupport() {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);
    if (_messageCtrl.text.trim().isEmpty) {
      setState(() {
        _errorText = s.supportEmptyError;
      });
      return;
    }
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: p.snackBarBg,
        content: Text(s.supportSentToast),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(16, 12, 16, 24 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            VabcSheetChrome(
              title: s.accessibilitySupport,
              subtitle: s.supportSubtitle,
            ),
            const SizedBox(height: 12),
            VabcCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    s.patientSupportDesk,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Email: support@victorioabc.ph\nPhone: 0993 326 9641 (Open Daily · 8:00 AM – 5:00 PM)\nMain Desk: Baliwag, Bulacan',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          fontSize: 13.5,
                          height: 1.45,
                        ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _messageCtrl,
                    maxLines: 3,
                    onChanged: (_) {
                      if (_errorText != null) setState(() => _errorText = null);
                    },
                    decoration: InputDecoration(
                      labelText: s.supportIssueLabel,
                      hintText: s.supportIssueHint,
                    ),
                  ),
                  if (_errorText != null) ...<Widget>[
                    const SizedBox(height: 8),
                    Semantics(
                      liveRegion: true,
                      child: AccentInfoStrip(
                        accentColor: p.cat3Fg,
                        backgroundColor: p.cat3Bg,
                        child: Row(
                          children: <Widget>[
                            Icon(
                              Icons.error_outline_rounded,
                              size: 18,
                              color: p.cat3Fg,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _errorText ?? '',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: p.cat3Fg,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  TactileButton(
                    child: ElevatedButton.icon(
                      onPressed: _submitSupport,
                      icon: const Icon(CupertinoIcons.paperplane_fill, size: 17),
                      label: Text(s.sendSupportNote),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DeleteAccountSheet extends StatefulWidget {
  const _DeleteAccountSheet({required this.state});

  final VabcAppState state;

  @override
  State<_DeleteAccountSheet> createState() => _DeleteAccountSheetState();
}

class _DeleteAccountSheetState extends State<_DeleteAccountSheet> {
  final _confirmCtrl = TextEditingController();
  String? _errorText;
  bool _isDeleting = false;

  @override
  void dispose() {
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _confirmDelete() async {
    if (_isDeleting) return;
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);
    if (_confirmCtrl.text.trim().toUpperCase() != 'DELETE') {
      setState(() {
        _errorText = s.deleteEmptyError;
      });
      return;
    }
    setState(() {
      _isDeleting = true;
      _errorText = null;
    });
    final ok = await widget.state.deleteAccount();
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: p.snackBarBg,
          content: Text(s.accountDeletedToast),
        ),
      );
    } else {
      setState(() {
        _isDeleting = false;
        _errorText =
            widget.state.lastDeleteError ?? 'Unable to delete account right now.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(16, 12, 16, 24 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            VabcSheetChrome(
              title: s.deleteAccount,
              subtitle: s.deleteAccountSubtitle,
            ),
            const SizedBox(height: 12),
            AccentInfoStrip(
              accentColor: p.cat3Fg,
              backgroundColor: p.cat3Bg,
              child: Text(
                s.deleteAccountWarning,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: p.cat3Fg,
                ),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _confirmCtrl,
              textCapitalization: TextCapitalization.characters,
              onChanged: (_) {
                if (_errorText != null) setState(() => _errorText = null);
              },
              decoration: InputDecoration(
                labelText: s.typeDeleteConfirm,
                hintText: 'DELETE',
              ),
            ),
            if (_errorText != null) ...<Widget>[
              const SizedBox(height: 8),
              Semantics(
                liveRegion: true,
                child: AccentInfoStrip(
                  accentColor: p.cat3Fg,
                  backgroundColor: p.cat3Bg,
                  child: Row(
                    children: <Widget>[
                      Icon(
                        Icons.error_outline_rounded,
                        size: 18,
                        color: p.cat3Fg,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorText ?? '',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: p.cat3Fg,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),
            TactileButton(
              heavyHaptic: true,
              child: ElevatedButton.icon(
                onPressed: _isDeleting ? null : _confirmDelete,
                style: ElevatedButton.styleFrom(
                  backgroundColor: VabcColors.cat3Fg,
                  foregroundColor: Colors.white,
                ),
                icon: _isDeleting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(CupertinoIcons.trash),
                label: Text(s.deleteConfirmBtn),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
