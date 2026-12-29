/// What the user logged for a single day (mood, symptoms, note).
class DayLog {
  const DayLog({this.mood, this.symptoms = const {}, this.note = ''});

  final String? mood;
  final Set<String> symptoms;
  final String note;

  bool get isEmpty => mood == null && symptoms.isEmpty && note.trim().isEmpty;

  Map<String, dynamic> toJson() => {
        'mood': mood,
        'symptoms': symptoms.toList()..sort(),
        'note': note,
      };

  factory DayLog.fromJson(Map<String, dynamic> json) => DayLog(
        mood: json['mood'] as String?,
        symptoms: {
          for (final s in (json['symptoms'] as List? ?? const [])) s.toString()
        },
        note: (json['note'] as String?) ?? '',
      );
}

class MoodOption {
  const MoodOption(this.id, this.emoji, this.label);
  final String id;
  final String emoji;
  final String label;
}

class SymptomOption {
  const SymptomOption(this.id, this.emoji, this.label);
  final String id;
  final String emoji;
  final String label;
}

const moodOptions = <MoodOption>[
  MoodOption('happy', '😊', 'Happy'),
  MoodOption('calm', '😌', 'Calm'),
  MoodOption('energetic', '🤩', 'Energetic'),
  MoodOption('tired', '😴', 'Tired'),
  MoodOption('sensitive', '🥺', 'Sensitive'),
  MoodOption('anxious', '😟', 'Anxious'),
  MoodOption('irritable', '😠', 'Irritable'),
  MoodOption('sad', '😢', 'Sad'),
];

const symptomOptions = <SymptomOption>[
  SymptomOption('cramps', '🌀', 'Cramps'),
  SymptomOption('headache', '🤕', 'Headache'),
  SymptomOption('bloating', '🎈', 'Bloating'),
  SymptomOption('backache', '🦴', 'Back pain'),
  SymptomOption('tender', '💗', 'Tender breasts'),
  SymptomOption('nausea', '🤢', 'Nausea'),
  SymptomOption('acne', '🔴', 'Acne'),
  SymptomOption('cravings', '🍫', 'Cravings'),
  SymptomOption('fatigue', '🥱', 'Fatigue'),
  SymptomOption('insomnia', '🌙', 'Poor sleep'),
];

MoodOption? moodById(String? id) {
  for (final m in moodOptions) {
    if (m.id == id) return m;
  }
  return null;
}

SymptomOption? symptomById(String id) {
  for (final s in symptomOptions) {
    if (s.id == id) return s;
  }
  return null;
}
