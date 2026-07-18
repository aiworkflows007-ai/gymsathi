/// Rathore Fitness workout engine.
///
/// Generates each member's daily workout from their goal + fitness level
/// (auto mode). The gym owner can override any day with a custom plan,
/// which always takes priority over the auto plan.
library;

class WorkoutEngine {
  WorkoutEngine._();

  // ── Motivation lines (rotates daily per member) ──────────────────────────
  static const List<String> motivationLines = [
    'Kal nahi, AAJ! Your future body is built today 💪',
    'One workout closer to your goal 🔥',
    'Discipline beats motivation. Show up!',
    'Sweat now, shine later ✨',
    'Your only competition is yesterday\'s you.',
    'Champions train. Excuses don\'t lift weights!',
    'Body banana hai? Toh bahane chhodo, gym chalo! 🏋️',
    'Small steps daily = big results yearly.',
    'The hardest lift is lifting yourself off the couch.',
    'Rest is earned. Go earn it today!',
  ];

  static String motivationFor(DateTime date, [String seed = '']) {
    final index =
        (date.day + date.month + seed.hashCode.abs()) % motivationLines.length;
    return motivationLines[index];
  }

  // ── Workout images per focus area ────────────────────────────────────────
  static const Map<String, String> focusImages = {
    'chest':
        'https://images.unsplash.com/photo-1581009146145-b5ef050c2e1e?w=800&q=60',
    'back':
        'https://images.unsplash.com/photo-1603287681836-b174ce5074c2?w=800&q=60',
    'legs':
        'https://images.unsplash.com/photo-1574680096145-d05b474e2155?w=800&q=60',
    'shoulders':
        'https://images.unsplash.com/photo-1532029837206-abbe2b7620e3?w=800&q=60',
    'arms':
        'https://images.unsplash.com/photo-1571019614242-c5c5dee9f50b?w=800&q=60',
    'cardio':
        'https://images.unsplash.com/photo-1538805060514-97d9cc17730c?w=800&q=60',
    'hiit':
        'https://images.unsplash.com/photo-1549719386-74dfcbf7dbed?w=800&q=60',
    'core':
        'https://images.unsplash.com/photo-1544367567-0f2fcb009e0b?w=800&q=60',
    'full_body':
        'https://images.unsplash.com/photo-1517836357463-d25dfeac3438?w=800&q=60',
    'rest':
        'https://images.unsplash.com/photo-1506126613408-eca07ce68773?w=800&q=60',
  };

  static String imageFor(String focus) =>
      focusImages[focus] ?? focusImages['full_body']!;

  static const Map<String, String> focusLabels = {
    'chest': 'Chest & Triceps',
    'back': 'Back & Biceps',
    'legs': 'Legs & Glutes',
    'shoulders': 'Shoulders & Traps',
    'arms': 'Arms',
    'cardio': 'Cardio & Endurance',
    'hiit': 'HIIT & Fat Burn',
    'core': 'Core & Abs',
    'full_body': 'Full Body',
    'rest': 'Rest & Recovery',
  };

  static const List<String> goals = [
    'weight_loss',
    'muscle_gain',
    'strength',
    'general_fitness',
  ];

  static const Map<String, String> goalLabels = {
    'weight_loss': 'Weight Loss',
    'muscle_gain': 'Muscle Gain',
    'strength': 'Strength',
    'general_fitness': 'General Fitness',
  };

  static const List<String> levels = [
    'beginner',
    'intermediate',
    'advanced',
  ];

  // ── Weekly splits per goal (Mon=1 … Sun=7) ───────────────────────────────
  static const Map<String, List<String>> _weeklySplit = {
    'muscle_gain': ['chest', 'back', 'legs', 'shoulders', 'arms', 'core', 'rest'],
    'weight_loss': ['cardio', 'full_body', 'hiit', 'core', 'cardio', 'full_body', 'rest'],
    'strength': ['chest', 'legs', 'rest', 'back', 'shoulders', 'core', 'rest'],
    'general_fitness': ['full_body', 'cardio', 'core', 'full_body', 'hiit', 'legs', 'rest'],
  };

  static const Map<String, List<Map<String, String>>> _exercises = {
    'chest': [
      {'name': 'Bench Press', 'detail': '4 sets × 8-12 reps'},
      {'name': 'Incline Dumbbell Press', 'detail': '3 sets × 10-12 reps'},
      {'name': 'Chest Fly (Machine/Cable)', 'detail': '3 sets × 12-15 reps'},
      {'name': 'Push-ups', 'detail': '3 sets × till failure'},
      {'name': 'Tricep Pushdown', 'detail': '3 sets × 12-15 reps'},
    ],
    'back': [
      {'name': 'Lat Pulldown', 'detail': '4 sets × 10-12 reps'},
      {'name': 'Seated Cable Row', 'detail': '3 sets × 10-12 reps'},
      {'name': 'One-Arm Dumbbell Row', 'detail': '3 sets × 10 reps each'},
      {'name': 'Barbell Curl', 'detail': '3 sets × 10-12 reps'},
      {'name': 'Hammer Curl', 'detail': '3 sets × 12 reps'},
    ],
    'legs': [
      {'name': 'Squats', 'detail': '4 sets × 8-12 reps'},
      {'name': 'Leg Press', 'detail': '3 sets × 10-12 reps'},
      {'name': 'Walking Lunges', 'detail': '3 sets × 12 steps each leg'},
      {'name': 'Leg Curl', 'detail': '3 sets × 12-15 reps'},
      {'name': 'Standing Calf Raise', 'detail': '4 sets × 15-20 reps'},
    ],
    'shoulders': [
      {'name': 'Overhead Press', 'detail': '4 sets × 8-10 reps'},
      {'name': 'Lateral Raise', 'detail': '3 sets × 12-15 reps'},
      {'name': 'Front Raise', 'detail': '3 sets × 12 reps'},
      {'name': 'Rear Delt Fly', 'detail': '3 sets × 15 reps'},
      {'name': 'Shrugs', 'detail': '3 sets × 12-15 reps'},
    ],
    'arms': [
      {'name': 'Close-Grip Bench Press', 'detail': '3 sets × 8-10 reps'},
      {'name': 'Preacher Curl', 'detail': '3 sets × 10-12 reps'},
      {'name': 'Skull Crushers', 'detail': '3 sets × 10-12 reps'},
      {'name': 'Concentration Curl', 'detail': '3 sets × 12 reps each'},
      {'name': 'Dips', 'detail': '3 sets × till failure'},
    ],
    'cardio': [
      {'name': 'Treadmill (Brisk Walk/Jog)', 'detail': '25-30 minutes'},
      {'name': 'Cycling', 'detail': '15 minutes moderate pace'},
      {'name': 'Stair Climber', 'detail': '10 minutes'},
      {'name': 'Cool-down Stretching', 'detail': '10 minutes'},
    ],
    'hiit': [
      {'name': 'Jumping Jacks', 'detail': '45 sec on / 15 sec rest × 4'},
      {'name': 'Burpees', 'detail': '30 sec on / 30 sec rest × 4'},
      {'name': 'Mountain Climbers', 'detail': '45 sec on / 15 sec rest × 4'},
      {'name': 'High Knees', 'detail': '45 sec on / 15 sec rest × 4'},
      {'name': 'Battle Ropes / Skipping', 'detail': '5 rounds × 30 sec'},
    ],
    'core': [
      {'name': 'Plank', 'detail': '3 rounds × 45-60 sec'},
      {'name': 'Crunches', 'detail': '3 sets × 20 reps'},
      {'name': 'Leg Raises', 'detail': '3 sets × 15 reps'},
      {'name': 'Russian Twists', 'detail': '3 sets × 20 reps'},
      {'name': 'Side Plank', 'detail': '3 rounds × 30 sec each side'},
    ],
    'full_body': [
      {'name': 'Squats', 'detail': '3 sets × 12 reps'},
      {'name': 'Push-ups', 'detail': '3 sets × 12-15 reps'},
      {'name': 'Lat Pulldown', 'detail': '3 sets × 12 reps'},
      {'name': 'Dumbbell Shoulder Press', 'detail': '3 sets × 10-12 reps'},
      {'name': 'Plank', 'detail': '3 rounds × 45 sec'},
    ],
    'rest': [
      {'name': 'Light Stretching / Yoga', 'detail': '15-20 minutes'},
      {'name': 'Walk', 'detail': '20-30 minutes easy pace'},
      {'name': 'Hydration + Sleep', 'detail': 'Recovery is where muscle grows!'},
    ],
  };

  /// Difficulty note appended per level.
  static const Map<String, String> _levelNote = {
    'beginner': 'Start light, focus on form. Rest 60-90 sec between sets.',
    'intermediate': 'Moderate weights, controlled reps. Rest 45-60 sec.',
    'advanced': 'Push close to failure on last sets. Rest 30-45 sec.',
  };

  /// Exercise list for a focus area (used by owner overrides).
  static List<Map<String, String>> exercisesFor(String focus) =>
      List<Map<String, String>>.from(_exercises[focus] ?? const []);

  /// Auto plan for a member on a given date.
  static Map<String, dynamic> autoPlan({
    required String goal,
    required String level,
    required DateTime date,
  }) {
    final split = _weeklySplit[goal] ?? _weeklySplit['general_fitness']!;
    final focus = split[(date.weekday - 1) % 7];
    return {
      'title': focusLabels[focus] ?? 'Workout',
      'focus': focus,
      'exercises': _exercises[focus] ?? [],
      'image_url': imageFor(focus),
      'note': _levelNote[level] ?? '',
      'source': 'auto',
    };
  }
}
