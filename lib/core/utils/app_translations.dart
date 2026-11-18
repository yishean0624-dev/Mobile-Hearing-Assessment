import '../services/global_settings.dart';

String t(String key) =>
    AppTranslations.data[GlobalSettings.language.value]?[key] ??
    AppTranslations.data['English']![key] ??
    key;

class AppTranslations {
  static const Map<String, Map<String, String>> data = {
    'English': {
      'welcome': 'Welcome Back',
      'login': 'Login',
      'dashboard': 'Dashboard',
      'history': 'Test History',
      'profile': 'My Profile',
      'edit_profile': 'Edit Profile',
      'language': 'Language',
      'logout': 'Logout',
      'left_ear': 'Left Ear',
      'right_ear': 'Right Ear',
      'ai_confidence': 'Model confidence',
      'audiometry_report': 'Assessment report',
      'exit': 'Exit',
      'view_audiogram': 'View Report',
      'what_score_mean': 'What does this score mean?',
      'preparing': 'Preparing...',
      'playing_tone': 'Playing Tone...',
      'can_you_hear': 'Can you hear the tone?',
      'yes': 'YES',
      'no': 'NO',
      'standard_mode': 'Standard Audiometry',
      'score': 'Score',
      'good_hearing': 'Good Hearing',
      'hearing_loss': 'Hearing Loss',
      'mild': 'Mild',
      'moderate': 'Moderate',
      'severe': 'Severe',
      'practice_mode': 'Practice Mode',
      'play_sample': 'Play Sample Tone',
      'stop_sample': 'Stop Sample',
      'start_actual_test': 'I\'m Ready - Start Test',
      'listen_sample': 'Listen to a sample tone so you know what to expect.',
    },
  };
}
