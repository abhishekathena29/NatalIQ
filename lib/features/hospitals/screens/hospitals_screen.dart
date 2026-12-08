import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:natal_iq/core/services/external_links.dart';
import 'package:natal_iq/core/theme/app_theme.dart';
import 'package:natal_iq/core/widgets/common.dart';
import 'package:natal_iq/core/widgets/mobile_shell.dart';
import 'package:natal_iq/features/hospitals/models/saved_hospital.dart';
import 'package:natal_iq/features/hospitals/services/hospital_storage.dart';

/// Google Maps searches for the kinds of care people look for most. Maps
/// supplies the listings, reviews, phone numbers and directions.
const kNearbyCareSearches = [
  (label: 'Maternity hospitals', note: 'Labour wards & maternity units', query: 'maternity hospital near me', icon: LucideIcons.hospital),
  (
    label: 'Obstetricians & gynaecologists',
    note: 'Pregnancy specialists',
    query: 'obstetrician gynaecologist near me',
    icon: LucideIcons.stethoscope,
  ),
  (label: '24-hour emergency', note: 'Open now, any time', query: '24 hour emergency hospital near me', icon: LucideIcons.siren),
  (
    label: 'Scan & ultrasound centres',
    note: 'Dating and anomaly scans',
    query: 'pregnancy ultrasound scan centre near me',
    icon: LucideIcons.scanHeart,
  ),
  (
    label: 'Pelvic-health physiotherapy',
    note: 'Pregnancy & after birth',
    query: 'pelvic health physiotherapist near me',
    icon: LucideIcons.activity,
  ),
];

/// The care directory that replaced "Doctors & experts": the user's own
/// maternity unit, nearby searches that open in Google Maps, and a personal
/// list of saved hospitals.
class HospitalsScreen extends StatefulWidget {
  const HospitalsScreen({super.key});

  @override
  State<HospitalsScreen> createState() => _HospitalsScreenState();
}

class _HospitalsScreenState extends State<HospitalsScreen> {
  List<SavedHospital>? _saved;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final saved = await HospitalStorage.load();
    if (mounted) setState(() => _saved = saved);
  }

  Future<void> _openEditor({SavedHospital? existing, bool asMyUnit = false}) async {
    final result = await showModalBottomSheet<_EditorResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => _HospitalEditor(existing: existing, asMyUnit: asMyUnit),
    );
    if (result == null || !mounted) return;
    try {
      if (result.delete && existing != null) {
        await HospitalStorage.delete(existing.id);
      } else if (result.hospital != null) {
        await HospitalStorage.upsert(result.hospital!);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Couldn't save your changes. Please try again.")));
      }
    }
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final saved = _saved;
    SavedHospital? myUnit;
    for (final h in saved ?? const <SavedHospital>[]) {
      if (h.isMyUnit) myUnit = h;
    }
    final others = (saved ?? const <SavedHospital>[]).where((h) => !h.isMyUnit).toList();

    return MobileShell(
      title: 'Hospitals & care',
      subtitle: 'Find care nearby on Google Maps',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionLabel('Your maternity unit', padding: const EdgeInsets.only(bottom: 8)),
            if (saved == null)
              const SizedBox(height: 80)
            else if (myUnit == null)
              AppCard(
                onTap: () => _openEditor(asMyUnit: true),
                child: Row(
                  children: [
                    const ToneIconTile(icon: LucideIcons.phoneCall, tone: AppTone.blush),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Save your maternity unit', style: sansFont(fontSize: 14, fontWeight: FontWeight.w700)),
                          Text(
                            "Keep their number one tap away — for movement changes or any worry.",
                            style: sansFont(fontSize: 12, color: AppColors.mutedForeground, height: 1.4),
                          ),
                        ],
                      ),
                    ),
                    const Icon(LucideIcons.plus, color: AppColors.primary),
                  ],
                ),
              )
            else
              _HospitalCard(
                hospital: myUnit,
                highlighted: true,
                onEdit: () => _openEditor(existing: myUnit),
              ),
            const SizedBox(height: 24),
            SectionLabel('Find care nearby', padding: const EdgeInsets.only(bottom: 8)),
            Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: AppColors.card,
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(AppRadius.x2l),
              ),
              child: Column(
                children: [
                  for (int i = 0; i < kNearbyCareSearches.length; i++) ...[
                    if (i > 0) const Divider(height: 1, color: AppColors.border),
                    InkWell(
                      onTap: () => ExternalLinks.mapsSearch(context, kNearbyCareSearches[i].query),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        child: Row(
                          children: [
                            ToneIconTile(icon: kNearbyCareSearches[i].icon, tone: AppTone.sage, size: 36, iconSize: 16),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(kNearbyCareSearches[i].label, style: sansFont(fontSize: 14, fontWeight: FontWeight.w700)),
                                  Text(kNearbyCareSearches[i].note, style: sansFont(fontSize: 11, color: AppColors.mutedForeground)),
                                ],
                              ),
                            ),
                            const Icon(LucideIcons.externalLink, size: 16, color: AppColors.mutedForeground),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Opens Google Maps, where you can see reviews, opening hours, phone numbers and directions.',
                style: sansFont(fontSize: 11, color: AppColors.mutedForeground, height: 1.4),
              ),
            ),
            const SizedBox(height: 24),
            SectionLabel('Your saved hospitals', padding: const EdgeInsets.only(bottom: 8)),
            for (final h in others)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _HospitalCard(
                  hospital: h,
                  onEdit: () => _openEditor(existing: h),
                ),
              ),
            InkWell(
              onTap: () => _openEditor(),
              borderRadius: BorderRadius.circular(AppRadius.x2l),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: AppColors.card.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(AppRadius.x2l),
                  border: Border.all(color: AppColors.border, width: 2),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(LucideIcons.plus, size: 16, color: AppColors.mutedForeground),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Save a hospital or clinic',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: sansFont(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.mutedForeground),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.destructive.withValues(alpha: 0.08),
                border: Border.all(color: AppColors.destructive.withValues(alpha: 0.3)),
                borderRadius: BorderRadius.circular(AppRadius.x2l),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(LucideIcons.circleAlert, size: 16, color: AppColors.destructive),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'In an emergency, call your local emergency number straight away. Natal IQ does not verify or rate hospitals.',
                      style: sansFont(fontSize: 12, height: 1.4),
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

class _HospitalCard extends StatelessWidget {
  final SavedHospital hospital;
  final bool highlighted;
  final VoidCallback onEdit;
  const _HospitalCard({required this.hospital, required this.onEdit, this.highlighted = false});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      withShadow: highlighted,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ToneIconTile(icon: LucideIcons.hospital, tone: highlighted ? AppTone.blush : AppTone.peach),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(hospital.name, style: sansFont(fontSize: 14, fontWeight: FontWeight.w700)),
                    if (hospital.area.isNotEmpty || hospital.phone.isNotEmpty)
                      Text(
                        [hospital.area, hospital.phone].where((s) => s.isNotEmpty).join(' · '),
                        style: sansFont(fontSize: 12, color: AppColors.mutedForeground),
                      ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onEdit,
                icon: const Icon(LucideIcons.pencil, size: 16, color: AppColors.mutedForeground),
                tooltip: 'Edit',
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              if (hospital.phone.isNotEmpty) ...[
                Expanded(
                  child: _ActionButton(
                    icon: LucideIcons.phone,
                    label: 'Call',
                    filled: true,
                    onTap: () => ExternalLinks.call(context, hospital.phone),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: _ActionButton(
                  icon: LucideIcons.mapPin,
                  label: 'Open in Maps',
                  filled: hospital.phone.isEmpty,
                  onTap: () => ExternalLinks.mapsSearch(context, hospital.mapsQuery),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool filled;
  final VoidCallback onTap;
  const _ActionButton({required this.icon, required this.label, required this.filled, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: filled ? AppColors.primary : AppColors.background,
          border: filled ? null : Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: filled ? AppColors.primaryForeground : AppColors.foreground),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: sansFont(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: filled ? AppColors.primaryForeground : AppColors.foreground,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditorResult {
  final SavedHospital? hospital;
  final bool delete;
  const _EditorResult.save(this.hospital) : delete = false;
  const _EditorResult.delete() : hospital = null, delete = true;
}

class _HospitalEditor extends StatefulWidget {
  final SavedHospital? existing;
  final bool asMyUnit;
  const _HospitalEditor({this.existing, this.asMyUnit = false});

  @override
  State<_HospitalEditor> createState() => _HospitalEditorState();
}

class _HospitalEditorState extends State<_HospitalEditor> {
  late final TextEditingController _name;
  late final TextEditingController _area;
  late final TextEditingController _phone;
  late bool _isMyUnit;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name = TextEditingController(text: e?.name ?? '');
    _area = TextEditingController(text: e?.area ?? '');
    _phone = TextEditingController(text: e?.phone ?? '');
    _isMyUnit = e?.isMyUnit ?? widget.asMyUnit;
  }

  @override
  void dispose() {
    _name.dispose();
    _area.dispose();
    _phone.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    Navigator.pop(
      context,
      _EditorResult.save(
        SavedHospital(
          id: widget.existing?.id ?? HospitalStorage.newId(),
          name: name,
          area: _area.text.trim(),
          phone: _phone.text.trim(),
          isMyUnit: _isMyUnit,
        ),
      ),
    );
  }

  Future<void> _confirmRemove() async {
    final name = widget.existing?.name ?? 'this hospital';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        title: Text('Remove hospital?', style: displayFont(fontSize: 18)),
        content: Text('$name will be removed from your saved hospitals.', style: sansFont(fontSize: 13, color: AppColors.mutedForeground)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: sansFont(fontWeight: FontWeight.w700)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Remove',
              style: sansFont(fontWeight: FontWeight.w700, color: AppColors.destructive),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    Navigator.pop(context, const _EditorResult.delete());
  }

  Widget _field(String label, TextEditingController controller, String hint, {TextInputType? keyboard}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionLabel(label, padding: const EdgeInsets.only(bottom: 6)),
        Container(
          decoration: BoxDecoration(
            color: AppColors.background,
            border: Border.all(color: AppColors.border),
            borderRadius: BorderRadius.circular(AppRadius.x2l),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            controller: controller,
            keyboardType: keyboard,
            textCapitalization: keyboard == null ? TextCapitalization.words : TextCapitalization.none,
            style: sansFont(fontSize: 14),
            decoration: InputDecoration(
              border: InputBorder.none,
              hintText: hint,
              hintStyle: sansFont(fontSize: 14, color: AppColors.mutedForeground),
            ),
          ),
        ),
        const SizedBox(height: 14),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(isEdit ? 'Edit hospital' : 'Save a hospital', style: displayFont(fontSize: 20)),
              const SizedBox(height: 16),
              _field('Name', _name, 'e.g. City Maternity Hospital'),
              _field('Area or city (optional)', _area, 'Helps Maps find the right branch'),
              _field('Phone (optional)', _phone, 'e.g. maternity triage number', keyboard: TextInputType.phone),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: _isMyUnit,
                activeTrackColor: AppColors.primary,
                onChanged: (v) => setState(() => _isMyUnit = v),
                title: Text('This is my maternity unit', style: sansFont(fontSize: 14, fontWeight: FontWeight.w700)),
                subtitle: Text('Shown first, with a quick Call button', style: sansFont(fontSize: 12, color: AppColors.mutedForeground)),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  if (isEdit) ...[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _confirmRemove,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: const BorderSide(color: AppColors.border),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.x2l)),
                        ),
                        child: Text(
                          'Remove',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: sansFont(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.destructive),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    flex: isEdit ? 1 : 2,
                    child: ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _name,
                      builder: (context, value, _) => ElevatedButton(
                        onPressed: value.text.trim().isEmpty ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.primaryForeground,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.x2l)),
                        ),
                        child: Text(
                          'Save',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: sansFont(fontSize: 14, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
