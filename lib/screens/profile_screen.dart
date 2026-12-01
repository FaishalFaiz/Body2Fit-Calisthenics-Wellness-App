import 'package:flutter/material.dart';

import '../core/app_router.dart';
import '../core/app_state.dart';
import '../data/mock_data.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/app_badges.dart';
import '../widgets/app_buttons.dart';
import '../widgets/app_text_field.dart';
import '../widgets/avatars.dart';
import '../widgets/surface_card.dart';

/// Tab profil: identitas atlet, metrik tubuh, pengingat, dan pengaturan akun.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final UserProfile user = state.user;

    return SafeArea(
      bottom: false,
      child: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 10, 0),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'PROFIL & PENGATURAN',
                        style: AppText.eyebrow.copyWith(
                          color: AppColors.success,
                          letterSpacing: 1.1,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Akunmu',
                        style: AppText.headline.copyWith(
                          color: AppColors.onSurface,
                          fontSize: 21,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _confirmLogout(context),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.onSurfaceVariant,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    minimumSize: const Size(0, 38),
                  ),
                  icon: const Icon(Icons.logout_rounded, size: 16),
                  label: Text(
                    'Keluar',
                    style: AppText.bodySm.copyWith(
                      color: AppColors.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 24),
              children: <Widget>[
                _IdentityCard(
                  user: user,
                  onEdit: () => _editProfile(context, state),
                ),
                const SizedBox(height: 12),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Expanded(
                        child: _BodyMetric(
                          label: 'Berat Badan',
                          value: user.weightLabel,
                          unit: 'kg',
                          footer: 'Ideal',
                          footerColor: AppColors.success,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _BodyMetric(
                          label: 'Tinggi Badan',
                          value: user.heightLabel,
                          unit: 'cm',
                          footer: 'BMI: ${user.bmiLabel}',
                          footerColor: AppColors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _BodyMetric(
                          label: 'Body Fat Est.',
                          value: user.bodyFatLabel,
                          unit: '%',
                          footer: 'Atletis',
                          footerColor: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SurfaceCard(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  child: Column(
                    children: <Widget>[
                      _SettingsTile(
                        icon: Icons.notifications_active_rounded,
                        title: 'Pengingat Latihan Harian',
                        subtitle: state.remindersEnabled
                            ? 'Setiap hari · 07:00 WIB'
                            : 'Nonaktif',
                        trailing: _SettingSwitch(
                          value: state.remindersEnabled,
                          onChanged: (bool value) {
                            state.setRemindersEnabled(value);
                            _toast(
                              context,
                              value
                                  ? 'Pengingat harian diaktifkan.'
                                  : 'Pengingat harian dimatikan.',
                            );
                          },
                        ),
                      ),
                      const _TileDivider(),
                      _SettingsTile(
                        icon: Icons.dark_mode_rounded,
                        title: 'Tema Gelap',
                        subtitle: 'Selalu aktif di versi ini',
                        trailing: _SettingSwitch(
                          value: true,
                          onChanged: (_) => _toast(
                            context,
                            'Body2Fit selalu memakai tema gelap M3.',
                          ),
                        ),
                      ),
                      const _TileDivider(),
                      _SettingsTile(
                        icon: Icons.lock_reset_rounded,
                        title: 'Keamanan & Sandi Akun',
                        subtitle: 'Kata sandi, verifikasi, perangkat',
                        onTap: () => _showSecuritySheet(context),
                        trailing: const Icon(
                          Icons.chevron_right_rounded,
                          size: 19,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                      const _TileDivider(),
                      _SettingsTile(
                        icon: Icons.info_outline_rounded,
                        title: 'Tentang Body2Fit',
                        subtitle: 'Versi 1.0.0 · Data lokal',
                        onTap: () => _showAboutSheet(context),
                        trailing: const Icon(
                          Icons.chevron_right_rounded,
                          size: 19,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _toast(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final bool? exit = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Keluar dari akun?'),
          content: const Text(
            'Kamu dapat masuk kembali kapan saja. Riwayat latihan pada sesi ini '
            'tetap tersimpan di perangkat.',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: TextButton.styleFrom(foregroundColor: AppColors.primary),
              child: const Text('Keluar'),
            ),
          ],
        );
      },
    );

    if (exit == true && context.mounted) {
      Navigator.of(context).pushNamedAndRemoveUntil(AppRoutes.auth, (route) => false);
    }
  }

  Future<void> _editProfile(BuildContext context, AppState state) async {
    final UserProfile? updated = await showModalBottomSheet<UserProfile>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext sheetContext) {
        return _EditProfileSheet(user: state.user);
      },
    );

    if (updated != null && context.mounted) {
      state.updateProfile(updated);
      _toast(context, 'Profil berhasil diperbarui.');
    }
  }

  Future<void> _showSecuritySheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (BuildContext sheetContext) {
        return _SheetShell(
          title: 'Keamanan & Sandi Akun',
          icon: Icons.lock_reset_rounded,
          accent: AppColors.warning,
          children: <Widget>[
            const _InfoRow(label: 'Kata sandi terakhir diubah', value: '4 bulan lalu'),
            const _InfoRow(label: 'Verifikasi dua langkah', value: 'Aktif'),
            const _InfoRow(label: 'Perangkat masuk', value: '1 perangkat'),
            const SizedBox(height: 14),
            PrimaryButton(
              label: 'Kirim Tautan Ubah Kata Sandi',
              icon: Icons.mark_email_read_rounded,
              onPressed: () {
                Navigator.of(sheetContext).pop();
                _toast(
                  context,
                  'Tautan ubah kata sandi dikirim ke email terdaftar.',
                );
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _showAboutSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (BuildContext sheetContext) {
        return _SheetShell(
          title: 'Tentang Body2Fit',
          icon: Icons.info_outline_rounded,
          accent: AppColors.secondary,
          children: <Widget>[
            Row(
              children: <Widget>[
                const LogoBadge(size: 52),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const BrandWordmark(fontSize: 22),
                      const SizedBox(height: 3),
                      Text(
                        'Calisthenics & wellness · versi 1.0.0',
                        style: AppText.caption.copyWith(
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Latihan beban tubuh dengan panduan langkah, sesi interaktif, dan '
              'rapor progres. Seluruh data latihan disimpan lokal di perangkat '
              'dan tidak memerlukan koneksi internet.',
              style: AppText.bodySm.copyWith(
                color: AppColors.onSurfaceVariant,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 12),
            const Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                AppBadge(label: 'Data lokal', tone: BadgeTone.success),
                AppBadge(label: 'Tanpa iklan', tone: BadgeTone.primary),
                AppBadge(label: 'Material 3', tone: BadgeTone.secondary),
              ],
            ),
            const SizedBox(height: 14),
            SecondaryButton(
              label: 'Tutup',
              onPressed: () => Navigator.of(sheetContext).pop(),
            ),
          ],
        );
      },
    );
  }
}

class _IdentityCard extends StatelessWidget {
  const _IdentityCard({required this.user, required this.onEdit});

  final UserProfile user;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              InitialsAvatar(
                initials: user.initials,
                size: 62,
                editable: true,
                onEdit: onEdit,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            user.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.title.copyWith(
                              color: AppColors.onSurface,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        AppBadge(
                          label: user.tier,
                          tone: BadgeTone.primary,
                          compact: true,
                          uppercase: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      user.handle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption.copyWith(
                        color: AppColors.onSurfaceVariant,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: <Widget>[
                        Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                            color: AppColors.success,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            'Fokus: ${user.focus}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.labelSm.copyWith(
                              color: AppColors.success,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.divider),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Icon(
                Icons.format_quote_rounded,
                size: 14,
                color: AppColors.outline,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '"${user.quote}"',
                  style: AppText.caption.copyWith(
                    color: AppColors.onSurfaceVariant,
                    fontStyle: FontStyle.italic,
                    fontSize: 11,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BodyMetric extends StatelessWidget {
  const _BodyMetric({
    required this.label,
    required this.value,
    required this.unit,
    required this.footer,
    required this.footerColor,
  });

  final String label;
  final String value;
  final String unit;
  final String footer;
  final Color footerColor;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.bodySm.copyWith(
              color: AppColors.onSurfaceVariant,
              fontSize: 9.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 5),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: <Widget>[
              Flexible(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.numberSm.copyWith(
                    color: AppColors.onSurface,
                    fontSize: 18,
                  ),
                ),
              ),
              const SizedBox(width: 3),
              Text(
                unit,
                style: AppText.caption.copyWith(
                  color: AppColors.onSurfaceVariant,
                  fontSize: 9.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            footer,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.labelSm.copyWith(
              color: footerColor,
              fontSize: 8.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.trailing,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        child: Row(
          children: <Widget>[
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 17, color: AppColors.onSurfaceVariant),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.bodySm.copyWith(
                      color: AppColors.onSurface,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.labelSm.copyWith(
                      color: AppColors.onSurfaceVariant,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w400,
                      letterSpacing: 0,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            trailing,
          ],
        ),
      ),
    );
  }
}

class _SettingSwitch extends StatelessWidget {
  const _SettingSwitch({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Transform.scale(
      scale: 0.82,
      child: Switch(
        value: value,
        onChanged: onChanged,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        activeThumbColor: AppColors.onPrimary,
        activeTrackColor: AppColors.primary,
        inactiveThumbColor: AppColors.onSurfaceVariant,
        inactiveTrackColor: AppColors.surfaceContainerHighest,
      ),
    );
  }
}

class _TileDivider extends StatelessWidget {
  const _TileDivider();

  @override
  Widget build(BuildContext context) {
    return const Divider(
      height: 1,
      thickness: 1,
      indent: 55,
      endIndent: 10,
      color: AppColors.divider,
    );
  }
}

class _EditProfileSheet extends StatefulWidget {
  const _EditProfileSheet({required this.user});

  final UserProfile user;

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController =
      TextEditingController(text: widget.user.name);
  late final TextEditingController _usernameController =
      TextEditingController(text: widget.user.username);
  late final TextEditingController _focusController =
      TextEditingController(text: widget.user.focus);

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _focusController.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final String username = _usernameController.text.trim();
    Navigator.of(context).pop(
      widget.user.copyWith(
        name: _nameController.text.trim(),
        username: username.startsWith('@') ? username : '@$username',
        focus: _focusController.text.trim().isEmpty
            ? widget.user.focus
            : _focusController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return _SheetShell(
      title: 'Edit Profil Atlet',
      icon: Icons.edit_rounded,
      accent: AppColors.primary,
      children: <Widget>[
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              AppTextField(
                label: 'Nama Lengkap',
                controller: _nameController,
                prefixIcon: Icons.person_outline_rounded,
                textInputAction: TextInputAction.next,
                validator: (String? value) => (value ?? '').trim().isEmpty
                    ? 'Nama lengkap wajib diisi.'
                    : null,
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Username',
                controller: _usernameController,
                prefixIcon: Icons.alternate_email_rounded,
                textInputAction: TextInputAction.next,
                validator: (String? value) => (value ?? '').trim().isEmpty
                    ? 'Username wajib diisi.'
                    : null,
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Fokus Latihan',
                controller: _focusController,
                prefixIcon: Icons.flag_outlined,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _save(),
              ),
              const SizedBox(height: 18),
              PrimaryButton(
                label: 'Simpan Perubahan',
                icon: Icons.check_rounded,
                onPressed: _save,
              ),
              const SizedBox(height: 8),
              SecondaryButton(
                label: 'Batal',
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SheetShell extends StatelessWidget {
  const _SheetShell({
    required this.title,
    required this.icon,
    required this.accent,
    required this.children,
  });

  final String title;
  final IconData icon;
  final Color accent;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        10,
        20,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.outlineVariant,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(icon, size: 18, color: accent),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      title,
                      style: AppText.title.copyWith(
                        color: AppColors.onSurface,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    tooltip: 'Tutup',
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 19,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              label,
              style: AppText.bodySm.copyWith(
                color: AppColors.onSurfaceVariant,
                fontSize: 11.5,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            value,
            style: AppText.labelSm.copyWith(
              color: AppColors.onSurface,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}
