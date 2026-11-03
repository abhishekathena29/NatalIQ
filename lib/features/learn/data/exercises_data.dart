import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:natal_iq/features/learn/models/exercise.dart';
import 'package:natal_iq/features/learn/models/learn_module.dart';

/// Shown on every exercise screen.
const kExerciseSafetyNote =
    'This is general movement education, not personalised medical advice. Stop if you feel pain, dizziness, '
    'bleeding, fluid loss, chest pain, shortness of breath that feels unusual, contractions, or anything that '
    'worries you. Contact your midwife, GP, obstetrician, physiotherapist, or maternity unit for personal advice.';

const _tims = LearnSource(
  text: 'NHS TIMS. “Health & Fitness in Pregnancy.” Mild-to-moderate activity, pelvic-floor and abdominal exercise examples, and advice to start slowly if previously inactive.',
  url: 'https://www.tims.nhs.uk/health-fitness-in-pregnancy/',
);
const _niceAnc = LearnSource(
  text: 'NICE. “Antenatal care: recommendations.” Physical-activity information should be individualised, compassionate, and non-judgemental.',
  url: 'https://www.nice.org.uk/guidance/ng201/chapter/recommendations',
);
const _nicePfd = LearnSource(
  text: 'NICE. “Pelvic floor dysfunction: prevention and non-surgical management.” Encourages pelvic-floor muscle training during pregnancy and after birth.',
  url: 'https://www.nice.org.uk/guidance/ng210/chapter/Recommendations',
);
const _uclhPhysio = LearnSource(
  text: 'University College London Hospitals NHS Foundation Trust. “Postnatal physiotherapy.” Postpartum recovery, gentle exercises, and slower and quicker pelvic-floor contractions.',
  url: 'https://www.uclh.nhs.uk/our-services/find-service/womens-health-1/maternity-services/maternity-care-unit/postnatal-physiotherapy',
);
const _lanarkshire = LearnSource(
  text: 'NHS Lanarkshire. “Postnatal Recovery Advice After Vaginal Delivery.” Gentle movement, lower-abdominal activation, and pelvic tilts.',
  url: 'https://www.nhslanarkshire.scot.nhs.uk/patient-information-leaflets/maternity-physiotherapy/pil-vagdel-21-22099-l/',
);
const _nhsBody = LearnSource(
  text: 'NHS. “Your body after the birth.” Postnatal recovery and when to seek help.',
  url: 'https://www.nhs.uk/pregnancy/labour-and-birth/your-body/',
);
const _nhsePelvic = LearnSource(
  text: 'NHS England. “Implementation guidance: Perinatal pelvic health services.” Access to pelvic-floor exercise education after birth.',
  url: 'https://www.england.nhs.uk/long-read/implementation-guidance-perinatal-pelvic-health-services/',
);
const _leicester = LearnSource(
  text: 'Leicester’s Hospitals. “Exercises and advice after giving birth.” Gentle lower-abdominal activation and pelvic tilts.',
  url: 'https://yourhealth.leicestershospitals.nhs.uk/library/csi/therapies/women-s-health/687-exercises-and-advice-after-giving-birth/file',
);
const _plymouth = LearnSource(
  text: 'University Hospitals Plymouth NHS Trust. “Postnatal Exercises.” Pelvic-floor exercises, pelvic tilts, deep-abdominal exercises, walking, and gradual progression.',
  url: 'https://www.plymouthhospitals.nhs.uk/display-pil/pil-postnatal-exercises-4413',
);
const _uclhAdvice = LearnSource(
  text: 'UCLH. “Advice and exercise following childbirth.” Gradually increasing daily walking from around five minutes; swimming after bleeding stops and wounds heal.',
  url: 'https://www.uclh.nhs.uk/patients-and-visitors/patient-information-pages/advice-and-exercise-following-childbirth',
);
const _mft = LearnSource(
  text: 'Manchester University NHS Foundation Trust. “Fit for the Future.” Gradual exercise tolerance-building during the first 6–8 weeks after birth.',
  url: 'https://mft.nhs.uk/app/uploads/sites/4/2026/07/241419pogpfffuture_1.pdf',
);
const _ouh = LearnSource(
  text: 'Oxford University Hospitals. “Returning to exercise and sport after childbirth.” Gradual progression; avoiding running or impact sport until at least 12 weeks postpartum.',
  url: 'https://www.ouh.nhs.uk/media/43daol3i/109181exercise.pdf',
);

/// Prenatal and postnatal movement, from the Natal IQ "mother-based
/// exercises" research. Framed as optional, gentle, and never as a target.
const kExercises = <Exercise>[
  // ---- Prenatal ---------------------------------------------------------
  Exercise(
    id: 'gentle-walk',
    title: 'Gentle walk',
    icon: LucideIcons.footprints,
    phase: ExercisePhase.prenatal,
    summary: 'Try a comfortable-paced walk if it feels right today.',
    durationLabel: 'A few minutes still counts',
    steps: [
      'Try a comfortable-paced walk if it feels right today. Start small — a few minutes still counts.',
      'Choose a route where you can stop or turn back easily.',
      'Walk at a pace where you can still talk. Avoid overheating and sip water if you need to.',
      'If something feels wrong, stop. Rest days count too.',
    ],
    cautions: [
      'Wear comfortable footwear and clothing.',
      'Bring water if needed, and avoid overheating.',
      'If you were not active before pregnancy, start slowly and build gradually.',
    ],
    takeaway: 'Movement is optional support, not a performance goal. Rest days count too.',
    sources: [_tims, _niceAnc],
  ),
  Exercise(
    id: 'pelvic-floor-awareness',
    title: 'Pelvic-floor pause',
    icon: LucideIcons.heartPulse,
    phase: ExercisePhase.prenatal,
    summary: 'Gently squeeze and lift, keep breathing, then fully relax.',
    durationLabel: 'About a minute',
    steps: [
      'Sit or lie comfortably and breathe normally.',
      'Imagine gently lifting and squeezing the muscles that would stop you passing wind and urine. This is only an image to find the muscles — don’t practise stopping urine mid-flow.',
      'Keep breathing. Avoid holding your breath, tightening your shoulders, clenching your buttocks, or squeezing so hard it becomes uncomfortable.',
      'Now fully relax the muscles.',
      'Can’t feel the movement? That’s common. A pelvic-health physiotherapist can show you how.',
    ],
    cautions: [
      'Pelvic-floor exercises are about awareness and support, not squeezing as hard as possible.',
      'If you have pain, leaking, heaviness, or difficulty relaxing, speak to a pelvic-health physiotherapist.',
    ],
    takeaway: 'Pelvic-floor exercises are about awareness and support, not squeezing as hard as possible.',
    sources: [_nicePfd, _tims],
  ),
  Exercise(
    id: 'deep-breath-reset',
    title: 'Deep-breath reset',
    icon: LucideIcons.wind,
    phase: ExercisePhase.prenatal,
    summary: 'Breathe out and softly draw your lower tummy inward.',
    durationLabel: '60 seconds',
    steps: [
      'Get comfortable — sitting, standing, side-lying, or any position that suits you.',
      'Breathe in gently.',
      'As you breathe out, softly draw your lower tummy inward. Don’t hold your breath.',
      'Keep your shoulders and jaw relaxed, then let go. Repeat for about a minute if it feels good.',
    ],
    cautions: [
      'This is about breathing and awareness, not flattening your stomach.',
      'Stop if you feel pain, dizziness, unusual breathlessness, or pelvic pressure.',
    ],
    takeaway: 'This is a breathing-and-awareness exercise, not a body-shaping task.',
    sources: [_tims, _niceAnc],
  ),
  Exercise(
    id: 'wall-posture-reset',
    title: 'Wall-supported reset',
    icon: LucideIcons.personStanding,
    phase: ExercisePhase.prenatal,
    summary: 'Stand against a wall, breathe, gently engage, then let go.',
    durationLabel: '30 seconds',
    steps: [
      'Stand comfortably with your back near a wall and your feet a comfortable distance away.',
      'Keep your knees soft rather than locked, and your shoulders relaxed.',
      'Breathing normally, gently engage your lower tummy and pelvic floor.',
      'Then let go. There’s no need to force your back flat or hold a difficult position.',
    ],
    cautions: [
      'Stop and seek advice if you have pain, pelvic girdle pain, dizziness, or worsening back pain.',
    ],
    takeaway: 'Good posture is not about standing perfectly. It is about finding a position that feels supported.',
    sources: [_tims, _niceAnc],
  ),
  Exercise(
    id: 'side-lying-support',
    title: 'Side-lying support',
    icon: LucideIcons.bedDouble,
    phase: ExercisePhase.prenatal,
    summary: 'A calm, gentle lower-tummy exercise lying on your side.',
    durationLabel: 'A few slow breaths',
    steps: [
      'Lie on your side with your knees bent comfortably.',
      'Place one hand below your bump.',
      'Breathe in. As you breathe out, gently draw your lower tummy away from your hand toward your back.',
      'Keep breathing and keep it soft and pain-free. Relax between breaths.',
    ],
    cautions: [
      'This is not a core workout or a substitute for physiotherapy.',
      'Stop if the movement causes discomfort — no need to push through it.',
    ],
    takeaway: 'Small, comfortable movements can be enough. You do not need to push through discomfort.',
    sources: [_tims, _niceAnc],
  ),
  Exercise(
    id: 'gentle-stretch',
    title: 'Gentle stretch',
    icon: LucideIcons.flower2,
    phase: ExercisePhase.prenatal,
    summary: 'Choose one comfortable movement — or rest instead.',
    durationLabel: 'A minute or two',
    steps: [
      'Shoulder rolls: slowly roll your shoulders up, back, and down a few times.',
      'Neck release: gently tilt your ear toward one shoulder, breathe, then switch sides.',
      'Ankle circles: sitting down, slowly circle each ankle in both directions.',
      'Seated side stretch: sitting tall, reach one arm gently overhead, then switch sides.',
    ],
    cautions: [
      'Move only within comfort — stretching should feel like relief, not a test of flexibility.',
      'Avoid deep stretches, advanced poses, and balance-heavy movements, and avoid overheating.',
      'If you join a yoga or exercise class, tell the instructor you are pregnant.',
    ],
    takeaway: 'Stretching should feel like relief, not a test of flexibility.',
    sources: [_tims, _niceAnc],
  ),

  // ---- Postnatal --------------------------------------------------------
  Exercise(
    id: 'early-recovery',
    title: 'Early recovery check-in',
    icon: LucideIcons.heartHandshake,
    phase: ExercisePhase.postnatal,
    summary: 'Breathing and gentle movement, at your own pace.',
    durationLabel: 'A few minutes',
    checkInFirst: true,
    steps: [
      'Find a comfortable position — lying, sitting, or propped up.',
      'Take a few slow, relaxed breaths.',
      'If you’re comfortable and passing urine normally, gently notice your pelvic floor: a light squeeze and lift, then fully relax.',
      'Change position slowly. A short walk around your home may be enough for today.',
    ],
    cautions: [
      'Recovery timing depends on your birth, stitches, caesarean, pain, bleeding, and how you feel — there’s no single “bounce back” timeline.',
      'Always follow your own midwife, obstetrician, physiotherapist, or postnatal team’s guidance.',
    ],
    takeaway: 'Postnatal recovery is not a race. Your body deserves time and support.',
    sources: [_uclhPhysio, _lanarkshire, _nhsBody],
  ),
  Exercise(
    id: 'postnatal-pelvic-floor',
    title: 'Pelvic-floor recovery',
    icon: LucideIcons.heartPulse,
    phase: ExercisePhase.postnatal,
    summary: 'Slow and quick squeezes, relaxing fully in between.',
    durationLabel: 'A few minutes',
    checkInFirst: true,
    steps: [
      'Start lying down or sitting — it’s often easier at first. Breathe normally.',
      'Slow squeezes: gently squeeze and lift the muscles around the back and front of the pelvis, hold for a few seconds, then fully relax.',
      'Quick squeezes: squeeze and lift quickly, then let go completely. Relax fully between each one.',
      'Keep breathing throughout. As strength and comfort improve, you can try this standing.',
    ],
    cautions: [
      'Leaking, heaviness, pain, or difficulty emptying your bladder or bowel are not something you have to accept after birth — speak to your GP, midwife, health visitor, or a pelvic-health physiotherapist.',
      'If you can’t feel the muscles working, a physiotherapist can help.',
    ],
    takeaway: 'Pelvic-floor recovery is about rebuilding support and function, not rushing.',
    sources: [_nicePfd, _uclhPhysio, _nhsePelvic],
  ),
  Exercise(
    id: 'gentle-core-reconnect',
    title: 'Gentle core reconnect',
    icon: LucideIcons.wind,
    phase: ExercisePhase.postnatal,
    summary: 'Breathe out and gently draw your lower tummy inward.',
    durationLabel: '60 seconds',
    checkInFirst: true,
    steps: [
      'Lie comfortably with your knees bent.',
      'Breathe in.',
      'As you breathe out, gently draw your lower tummy inward.',
      'Keep breathing normally — don’t hold your breath or strain — then relax fully.',
    ],
    cautions: [
      'This is about recovery and everyday movement — getting out of bed, lifting, feeding — not a “flat stomach.”',
      'Stop and speak to your postnatal team or physiotherapist if you notice pain, pressure, worsening bleeding, obvious abdominal doming, or discomfort around a scar.',
    ],
    takeaway: 'Your core is more than appearance. It supports recovery and everyday movement.',
    sources: [_lanarkshire, _uclhPhysio, _leicester],
  ),
  Exercise(
    id: 'gentle-pelvic-tilt',
    title: 'Gentle pelvic tilt',
    icon: LucideIcons.activity,
    phase: ExercisePhase.postnatal,
    summary: 'A small, comfortable movement for the lower back and pelvis.',
    durationLabel: 'A few slow tilts',
    checkInFirst: true,
    steps: [
      'Lie comfortably with your knees bent, breathing normally.',
      'Breathe out, lightly draw in your lower tummy, and gently flatten your lower back into the surface beneath you.',
      'Relax back to the start. Keep the movement small and comfortable.',
    ],
    cautions: [
      'Some people prefer to wait or choose another movement, depending on pain, stitches, caesarean recovery, or advice from their care team.',
      'Stop if you feel pain, increased bleeding, pressure, dizziness, scar discomfort, or that something isn’t right.',
    ],
    takeaway: 'Small, comfortable movements are enough during recovery.',
    sources: [_lanarkshire, _leicester, _plymouth],
  ),
  Exercise(
    id: 'postnatal-walk',
    title: 'Gentle postnatal walk',
    icon: LucideIcons.footprints,
    phase: ExercisePhase.postnatal,
    summary: 'Choose what feels realistic today.',
    durationLabel: 'From around 5 minutes',
    checkInFirst: true,
    steps: [
      'Choose what feels realistic today — a few minutes indoors, or around five minutes outside.',
      'Walk at a gentle pace. A few minutes counts.',
      'Build gradually, not competitively — add a little more only when it feels comfortable.',
      'If symptoms increase during or after walking, slow down and seek advice if needed.',
    ],
    cautions: [
      'After a caesarean, significant tear, complications, pelvic pain, high blood pressure, or anaemia, your return to movement may need more individual guidance.',
      'Rest is part of recovery.',
    ],
    takeaway: 'Recovery movement should leave you feeling supported, not punished.',
    sources: [_plymouth, _uclhAdvice, _mft],
  ),
  Exercise(
    id: 'return-to-movement',
    title: 'Gradual return to movement',
    icon: LucideIcons.bike,
    phase: ExercisePhase.postnatal,
    summary: 'Low-impact options for when you feel ready.',
    durationLabel: 'When you feel ready',
    checkInFirst: true,
    steps: [
      'First, check in: have you had your postnatal check or individual advice?',
      'Does movement feel pain-free? Are bleeding, heaviness, leaking, or pelvic symptoms staying the same or improving?',
      'When you feel ready, choose a gentle option: walking a little faster, gentle yoga or Pilates, or a static bike. Swimming can wait until bleeding has stopped and wounds have healed.',
      'Running and jumping are often left until at least 12 weeks after birth and are decided individually. There is no universal “cleared at six weeks.”',
    ],
    cautions: [
      'The timing is personal. Some people start low-impact exercise around six weeks; others need longer.',
      'A pelvic-health physiotherapist can help you plan a gradual return.',
    ],
    takeaway: '“Ready” is personal. Gradual return is stronger than rushing.',
    sources: [_plymouth, _uclhAdvice, _ouh],
  ),
];

/// NHS-produced YouTube videos from the Natal IQ video research.
const kExerciseVideos = <ExerciseVideo>[
  // Prenatal
  ExerciseVideo(
    youtubeId: 'APCdcePoMik',
    title: 'Prenatal Physiotherapy: Pelvic Floor Exercises',
    provider: 'NHS Trust physiotherapy service',
    bestFor: 'Pelvic floor, back, tummy, and pelvis preparation for labour',
    phase: ExercisePhase.prenatal,
  ),
  ExerciseVideo(
    youtubeId: 'HKbau04pzck',
    title: 'Maternity Physiotherapy: Pelvic Floor, Deep Abdominal and Pelvic Tilting Exercises',
    provider: 'NHS Greater Glasgow and Clyde',
    bestFor: 'Pregnancy and postnatal pelvic floor, deep abdominal work, pelvic tilts',
    phase: ExercisePhase.prenatal,
  ),
  ExerciseVideo(
    youtubeId: 'N7gKj3jVUAk',
    title: 'Exercise in Pregnancy: Yoga',
    provider: 'NHS Gloucestershire',
    bestFor: 'Short gentle prenatal yoga introduction',
    phase: ExercisePhase.prenatal,
    pelvicFloor: false,
  ),
  ExerciseVideo(
    youtubeId: '_ndp_AlpNgc',
    title: 'Exercises for Pelvic Pain in Pregnancy',
    provider: 'North Bristol NHS Trust',
    bestFor: 'Pelvic-girdle pain, sitting-to-standing, pelvic tilts, supported squats',
    phase: ExercisePhase.prenatal,
  ),
  ExerciseVideo(
    youtubeId: '1hsD1_WZFzY',
    title: 'Pregnancy Pelvic Health Webinar',
    provider: 'Herts and West Essex LMNS',
    bestFor: 'Longer physiotherapist/midwife-led pelvic-health education',
    phase: ExercisePhase.prenatal,
  ),
  ExerciseVideo(
    youtubeId: 'Kbouf8LV6mA',
    title: 'Pregnancy-Related Pelvic Girdle Pain',
    provider: 'NHS Lanarkshire',
    bestFor: 'Pelvic pain, movement adaptations, posture, pelvic-floor information',
    phase: ExercisePhase.prenatal,
  ),
  // Postnatal
  ExerciseVideo(
    youtubeId: '8FpRdviZ_X8',
    title: 'Post-natal Exercise Class B: Pelvic Floor and Core Strengthening',
    provider: 'NHS Norfolk and Suffolk ICB',
    bestFor: '24-minute physiotherapist-led class, with options for 0–6, 6–12 and 12+ weeks after birth',
    phase: ExercisePhase.postnatal,
  ),
  ExerciseVideo(
    youtubeId: '-C-_EmxirH4',
    title: 'Postnatal Physiotherapy Advice',
    provider: 'NHS physiotherapy service',
    bestFor: 'Pelvic floor, gentle walking, postnatal recovery',
    phase: ExercisePhase.postnatal,
  ),
  ExerciseVideo(
    youtubeId: 'Cg9X3Q3hiJc',
    title: 'Physiotherapy: UCLH Maternity Discharge Videos',
    provider: 'University College London Hospitals NHS',
    bestFor: 'Pelvic floor, early recovery, walking, return to exercise',
    phase: ExercisePhase.postnatal,
  ),
  ExerciseVideo(
    youtubeId: 'alj5ARMMsw4',
    title: 'Postnatal Pelvic Health Advice',
    provider: 'Herts and West Essex LMNS',
    bestFor: 'Recovery, pelvic floor, bladder/bowel symptoms, return to exercise',
    phase: ExercisePhase.postnatal,
  ),
  // Both
  ExerciseVideo(
    youtubeId: 'bSmPmsgcq80',
    title: 'Pelvic Health: Exercises',
    provider: 'NHS South Yorkshire',
    bestFor: 'Pelvic-floor exercise technique and support pathways during pregnancy and after birth',
    phase: null,
  ),
  ExerciseVideo(
    youtubeId: '9GH10ol8rZ4',
    title: 'Pelvic Health: What to Expect at a Physiotherapy Appointment',
    provider: 'NHS South Yorkshire',
    bestFor: 'Pelvic-health physiotherapy, referrals, symptoms, and what happens in an appointment',
    phase: null,
  ),
  ExerciseVideo(
    youtubeId: 'KdN2gQX2280',
    title: 'The Pelvic Floor Muscles: Developing an Exercise Programme',
    provider: 'Oxford University Hospitals NHS',
    bestFor: 'Pelvic-floor anatomy, correct activation, prenatal and postnatal progression',
    phase: null,
  ),
  ExerciseVideo(
    youtubeId: 'd-_kOoM2PzM',
    title: 'Postnatal and Antenatal Pelvic Health Tips, Rehab and Recovery',
    provider: 'Pelvic-health physiotherapy resource',
    bestFor: 'Broader prenatal/postnatal rehab and gradual progressions',
    phase: null,
  ),
];

/// The featured playlists — four per phase, so a tired user isn't faced
/// with every video at once.
const kPregnancyPlaylist = ['APCdcePoMik', 'HKbau04pzck', 'N7gKj3jVUAk', '_ndp_AlpNgc'];
const kPostnatalPlaylist = ['8FpRdviZ_X8', 'Cg9X3Q3hiJc', 'alj5ARMMsw4', 'KdN2gQX2280'];

/// "Start here" picks: the best all-round first video, the structured
/// postnatal class, and the not-sure-where-to-start pelvic-health video.
const kStartHereVideos = ['HKbau04pzck', '8FpRdviZ_X8', 'bSmPmsgcq80'];

ExerciseVideo? videoById(String youtubeId) {
  for (final v in kExerciseVideos) {
    if (v.youtubeId == youtubeId) return v;
  }
  return null;
}

const kPrenatalVideoSafety =
    'Pregnancy movement should feel comfortable. Stop and seek advice if you have pain, dizziness, bleeding, '
    'fluid loss, contractions, unusual breathlessness, or any symptom that worries you.';
const kPostnatalVideoSafety =
    'Postnatal recovery is individual. Follow advice from your own maternity or postnatal team, especially after '
    'a caesarean birth, significant tear, complicated delivery, pelvic pain, or ongoing bleeding.';
const kPelvicFloorVideoSafety =
    'If you have leaking, heaviness, bulging, pain, difficulty emptying your bladder or bowel, or are unsure how '
    'to do the exercises, consider speaking to a pelvic-health physiotherapist.';
