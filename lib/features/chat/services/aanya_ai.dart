/// Local, on-device stand-in for the `/api/chat` streaming endpoint used by
/// the React app (which calls a hosted AI gateway with a private key). There
/// is no backend to port here, so Aanya's replies are generated from a small
/// set of warm, non-diagnostic canned answers keyed by keyword — enough to
/// preserve the chat flow, timing and UI without a network dependency.
///
/// Urgent symptoms are checked FIRST so a worrying message never gets a
/// generic "that's normal" style answer.
class AanyaAi {
  AanyaAi._();

  static const _fallback =
      "That's a thoughtful question. In general, listen to your body, stay "
      "hydrated, and keep up with your prenatal visits. If anything feels "
      "urgent or unusual, please reach out to your doctor — I'm here for "
      "gentle guidance, not diagnosis.";

  static const selfHarmReply =
      "I'm really sorry you're feeling this way, and I'm glad you told me. "
      "You don't have to go through this alone. Please reach out right now to "
      "someone you trust — your partner, a family member, a friend or your "
      "ASHA worker — and let them know how you're feeling.\n\n"
      "You can talk to a trained counsellor any time, free, on Tele-MANAS: "
      "call 14416 (or 1-800-891-4416). If you feel you might act on these "
      "thoughts or are in immediate danger, call 112 or go to the nearest "
      "hospital now. Please also tell your doctor — support during pregnancy "
      "really helps.";

  static const urgentReply =
      "What you're describing can be a sign that you need to be checked "
      "straight away. Please contact your doctor or midwife now, or go to the "
      "nearest hospital. If it's severe, getting worse, or you can't reach "
      "anyone, call emergency services immediately (112, or 108 for an "
      "ambulance in India). Please don't wait to see if it settles — it's "
      "always okay to get checked.";

  /// Thoughts of suicide or self-harm.
  static final _selfHarm = RegExp(
    r"\b(suicid\w*|kill(ing)? myself|end(ing)? (my|it all|my life)|take my (own )?life|"
    r"self[- ]?harm\w*|hurt(ing)? myself|harm(ing)? myself|cut(ting)? myself|"
    r"want(ed)? to die|wish i (was|were) dead|better off dead|"
    r"(don'?t|do not) want to (live|be alive|wake up))\b",
    caseSensitive: false,
  );

  /// Pregnancy warning signs that need same-day / emergency care.
  static final _urgent = <RegExp>[
    // Bleeding (any vaginal bleeding in pregnancy should be checked).
    RegExp(r'\b(heavy )?(bleed|bleeding|bled|haemorrhag\w*|hemorrhag\w*|blood clots?)\b', caseSensitive: false),
    // Severe pain / headache.
    RegExp(
      r'\b(severe|intense|extreme|unbearable|sharp|terrible|very bad|worst)\s+(\w+\s+){0,2}(pain|cramp\w*|headache|ache)\b',
      caseSensitive: false,
    ),
    RegExp(r"\b(headache|pain)\b[^.?!]{0,30}\b(won'?t|doesn'?t|does not|will not) (go away|stop|ease)\b",
        caseSensitive: false),
    // Vision changes.
    RegExp(r'\b(blurr?(ed|y)|double|loss of|losing) (vision|sight|eyesight)\b', caseSensitive: false),
    RegExp(r'\b(vision|eyesight) (is |has )?(blurr?(ed|y)|gone|going)\b|\bseeing (spots|stars|flashes)\b',
        caseSensitive: false),
    // Sudden swelling.
    RegExp(r'\bsudden(ly)?\s+(\w+\s+){0,2}(swell\w*|swollen|puff\w*)\b', caseSensitive: false),
    RegExp(r'\b(face|hands?|eyes?) (is |are |got |have )?(very |really )?(swollen|swelling|puffy)\b',
        caseSensitive: false),
    // Waters breaking / fluid leaking.
    RegExp(r'\b(my )?waters? (has |have )?(broke|broken|breaking|burst)\b', caseSensitive: false),
    RegExp(r'\b(leak\w*|gush\w*|trickl\w*)\b[^.?!]{0,25}\b(fluid|water|liquid)\b', caseSensitive: false),
    RegExp(r'\b(fluid|water|liquid)\b[^.?!]{0,25}\b(leak\w*|gush\w*|trickl\w*)\b', caseSensitive: false),
    // Reduced or no baby movement.
    RegExp(
      r"\b(baby|babies|bub|little one)\b[^.?!]{0,40}\b(no|not|less|fewer|reduced|decreased|slow\w*|stopped|"
      r"hasn'?t|has not|isn'?t|is not|haven'?t|have not)\b[^.?!]{0,20}\b(mov\w*|kick\w*)\b",
      caseSensitive: false,
    ),
    RegExp(
      r"\b(no|less|fewer|reduced|decreased|fewer|stopped|not feeling|can'?t feel|cannot feel)\s+(any\s+|the\s+|my\s+)?"
      r"(baby\s+)?(movements?|kicks?|kicking|moving)\b",
      caseSensitive: false,
    ),
    RegExp(r"\b(can'?t|cannot|can not) feel (my |the )?baby\b", caseSensitive: false),
    // Fever.
    RegExp(r'\b(fever\w*|high temperature|temperature of (3[89]|10[0-9])\w*)\b', caseSensitive: false),
    // Fainting / seizures.
    RegExp(r'\b(faint\w*|passed out|pass(ing)? out|blacked out|unconscious|collaps\w*)\b', caseSensitive: false),
    RegExp(r'\b(seizure\w*|convuls\w*)\b', caseSensitive: false),
  ];

  /// Canned answers keyed by whole-word patterns (so "eat" doesn't match
  /// "great"). Stems use `\w*` explicitly.
  static final List<(RegExp, String)> _canned = [
    (
      _words(['papaya', 'pineapple', 'food', 'foods', 'eat', 'eating', 'diet', 'avoid']),
      "Ripe papaya in small amounts is generally considered fine, but raw or "
          "unripe papaya is best avoided — it can contain compounds linked to "
          "contractions. As a rule of thumb, skip unpasteurized dairy, raw "
          "fish, and undercooked meat too. When in doubt, ask your doctor "
          "about your specific diet."
    ),
    (
      _words(['water', r'hydrat\w*', 'drink', 'drinking']),
      "Aim for about 8–10 glasses (roughly 2.3 litres) of water a day, a "
          "little more if it's warm or you're active. Keeping a bottle nearby "
          "and sipping through the day is gentler than large amounts at once."
    ),
    (
      _words([r'cramp\w*', 'pain', 'pains', 'ache', 'aches', 'aching']),
      "Mild, occasional cramping can be normal as your body stretches to make "
          "room for your baby. But if it's severe, comes with bleeding, or "
          "doesn't ease with rest, please contact your doctor today — better "
          "safe than sorry."
    ),
    (
      _words([r'exercis\w*', 'yoga', 'walk', 'walking', r'workouts?']),
      "Gentle movement like walking, prenatal yoga, and swimming are usually "
          "safe and can even ease back pain and improve sleep. Avoid lying "
          "flat on your back for long periods and anything with a high fall "
          "risk. Always check with your doctor for guidance specific to you."
    ),
    (
      _words(['sleep', 'sleeping', 'tired', 'fatigue', 'exhausted']),
      "Fatigue is very common, especially in the first and third trimesters. "
          "Try short naps, sleeping on your side with a pillow between your "
          "knees, and winding down screens an hour before bed. Rest really is "
          "medicine right now."
    ),
    (
      _words([r'kick\w*', r'movements?', r'baby mov\w*']),
      "Feeling regular movement is reassuring. If you notice a clear "
          "reduction in your baby's usual movements, don't wait — contact "
          "your doctor the same day to have it checked."
    ),
  ];

  static RegExp _words(List<String> patterns) =>
      RegExp('\\b(?:${patterns.join('|')})\\b', caseSensitive: false);

  /// The urgent-safety reply for [prompt], or null if nothing urgent matched.
  static String? urgentReplyFor(String prompt) {
    if (_selfHarm.hasMatch(prompt)) return selfHarmReply;
    if (_urgent.any((r) => r.hasMatch(prompt))) return urgentReply;
    return null;
  }

  static Future<String> reply(String prompt) async {
    await Future<void>.delayed(const Duration(milliseconds: 900));
    final urgent = urgentReplyFor(prompt);
    if (urgent != null) return urgent;
    for (final (pattern, answer) in _canned) {
      if (pattern.hasMatch(prompt)) return answer;
    }
    return _fallback;
  }
}
