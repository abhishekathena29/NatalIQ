import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:natal_iq/core/theme/app_theme.dart';

/// Icon and colour for each Learn module, shared by the Learn grid and the
/// illustrated header on every lesson so long reads open with a picture
/// instead of a wall of text.
const kModuleVisuals = <String, ({IconData icon, AppTone tone})>{
  'nutrition': (icon: LucideIcons.apple, tone: AppTone.sage),
  'conditions': (icon: LucideIcons.heartPulse, tone: AppTone.blush),
  'baby-development': (icon: LucideIcons.baby, tone: AppTone.peach),
  'wellbeing': (icon: LucideIcons.brain, tone: AppTone.sage),
  'doctor-visits': (icon: LucideIcons.shield, tone: AppTone.blush),
  'myths': (icon: LucideIcons.sparkles, tone: AppTone.peach),
};

({IconData icon, AppTone tone}) visualsForModule(String moduleId) =>
    kModuleVisuals[moduleId] ?? (icon: LucideIcons.bookOpen, tone: AppTone.peach);
