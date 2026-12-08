import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:natal_iq/core/services/external_links.dart';
import 'package:natal_iq/core/theme/app_theme.dart';
import 'package:natal_iq/features/hospitals/models/saved_hospital.dart';
import 'package:natal_iq/features/hospitals/services/hospital_storage.dart';

/// The "if movements are reduced, stopped, or changed, call now" safety card,
/// with a one-tap call to the user's saved maternity unit (or a way to find
/// one). Used on weekly baby development cards and the symptom check.
class MaternityContactCard extends StatefulWidget {
  final String message;
  const MaternityContactCard({super.key, required this.message});

  @override
  State<MaternityContactCard> createState() => _MaternityContactCardState();
}

class _MaternityContactCardState extends State<MaternityContactCard> {
  SavedHospital? _unit;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final unit = await HospitalStorage.myUnit();
    if (mounted) setState(() => _unit = unit);
  }

  @override
  Widget build(BuildContext context) {
    final unit = _unit;
    final canCall = unit != null && unit.phone.isNotEmpty;
    final needsPhone = unit != null && unit.phone.isEmpty;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.destructive.withValues(alpha: 0.08),
        border: Border.all(color: AppColors.destructive.withValues(alpha: 0.3)),
        borderRadius: BorderRadius.circular(AppRadius.x2l),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(LucideIcons.heartPulse, size: 16, color: AppColors.destructive),
              const SizedBox(width: 8),
              Expanded(child: Text(widget.message, style: sansFont(fontSize: 13, height: 1.5))),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: canCall
                      ? () => ExternalLinks.call(context, unit.phone)
                      : () async {
                          await context.push('/hospitals');
                          if (mounted) _load();
                        },
                  icon: Icon(canCall ? LucideIcons.phone : LucideIcons.plus, size: 16),
                  label: Text(
                    canCall ? 'Call maternity unit' : (needsPhone ? 'Add phone number' : 'Save maternity unit'),
                    textAlign: TextAlign.center,
                    style: sansFont(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.primaryForeground,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.lg)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => ExternalLinks.mapsSearch(context, 'maternity hospital near me'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    side: const BorderSide(color: AppColors.border),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.lg)),
                  ),
                  child: Text('Find maternity care', textAlign: TextAlign.center, style: sansFont(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.foreground)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
