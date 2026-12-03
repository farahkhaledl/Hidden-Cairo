import 'cairo_locations.dart';

/// Historical mini-riddle attached to each of Member 2's 7 real Cairo landmarks.
///
/// Every question and answer is grounded directly in the landmark's authentic
/// `historicalFacts` in [CairoLocations.all].
class LandmarkRiddle {
  const LandmarkRiddle({
    required this.locationId,
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.explanation,
    this.xpReward = 100,
  });

  final String locationId;
  final String question;
  final List<String> options;
  final int correctIndex;
  final String explanation;
  final int xpReward;
}

/// Curated gameplay data (check-in XP + historical riddles) for all 7 featured
/// landmarks in [CairoLocations.all].
abstract final class CairoLandmarkQuests {
  static const int discoveryXp = 75;
  static const int favoriteXp = 25;

  static const Map<String, LandmarkRiddle> riddlesByLocationId = {
    'sultan_hassan_mosque': LandmarkRiddle(
      locationId: 'sultan_hassan_mosque',
      question:
          'Why was Sultan Hassan Mosque designed with four monumental iwans around its central courtyard?',
      options: [
        'To teach all four Sunni schools of law',
        'To align with the four cardinal Nile floodgates',
        'To house four Ottoman royal garrisons',
      ],
      correctIndex: 0,
      explanation:
          'Commissioned in 1356 CE, its four monumental iwans were built to house madrasas for all four Sunni legal schools.',
    ),
    'saladin_citadel': LandmarkRiddle(
      locationId: 'saladin_citadel',
      question:
          'On which natural hills did Salah al-Din begin building the Cairo Citadel in 1176 CE?',
      options: [
        'The Red Sea Hills',
        'A spur of the Muqattam Hills',
        'The Western Giza Plateau',
      ],
      correctIndex: 1,
      explanation:
          'Built on a strategic spur of the Muqattam Hills, the Citadel served as Egypt’s seat of government for nearly 700 years.',
    ),
    'al_muizz_street': LandmarkRiddle(
      locationId: 'al_muizz_street',
      question:
          'Between which two historic gates does the 10th-century spine of Al-Muizz Street run?',
      options: [
        'Bab al-Nasr and Bab al- Hadid',
        'Bab al-Futuh in the north and Bab Zuweila in the south',
        'Bab al-Louq and Bab al-Bahr',
      ],
      correctIndex: 1,
      explanation:
          'Al-Muizz Street stretches roughly one kilometer from Bab al-Futuh in the north down to Bab Zuweila in the south.',
    ),
    'bab_zuweila': LandmarkRiddle(
      locationId: 'bab_zuweila',
      question:
          'Who placed the famous twin minarets directly atop Bab Zuweila’s 11th-century stone bastions?',
      options: [
        'Sultan al-Mu\'ayyad Shaykh in the early 15th century',
        'Ahmad ibn Tulun in 879 CE',
        'Khedive Ismail in 1869 CE',
      ],
      correctIndex: 0,
      explanation:
          'Completed in 1092 CE under Fatimid vizier Badr al-Jamali, Bab Zuweila later received its iconic twin minarets from Sultan al-Mu\'ayyad Shaykh.',
    ),
    'al_azhar_mosque': LandmarkRiddle(
      locationId: 'al_azhar_mosque',
      question:
          'In what year was Al-Azhar Mosque founded by Fatimid commander Jawhar al-Siqilli?',
      options: [
        '879 CE',
        '970 CE',
        '1356 CE',
      ],
      correctIndex: 1,
      explanation:
          'Founded in 970 CE and opened for prayer in 972 CE, Al-Azhar grew into one of the world’s oldest continuously operating universities.',
    ),
    'mosque_of_ibn_tulun': LandmarkRiddle(
      locationId: 'mosque_of_ibn_tulun',
      question:
          'What architectural feature makes the 879 CE Mosque of Ibn Tulun unique in Cairo?',
      options: [
        'Its external spiral-staircase minaret inspired by Samarra',
        'Twin Neo-Mamluk marble domes',
        'Underground Roman cistern columns',
      ],
      correctIndex: 0,
      explanation:
          'Built of fired brick and carved gypsum stucco, Ibn Tulun is Cairo’s oldest surviving intact mosque and features a famous spiral outer-staircase minaret.',
    ),
    'al_rifai_mosque': LandmarkRiddle(
      locationId: 'al_rifai_mosque',
      question:
          'Which architectural style defines Al-Rifa\'i Mosque, completed in 1912 across from Sultan Hassan?',
      options: [
        'Fatimid mud-brick minimalism',
        'Neo-Mamluk revival style',
        'Andalusian horseshoe-arch style',
      ],
      correctIndex: 1,
      explanation:
          'Commissioned in 1869 by Khushyar Hanim and completed by Max Herz in 1912, Al-Rifa\'i was designed in grand Neo-Mamluk style to rival Sultan Hassan.',
    ),
  };

  static LandmarkRiddle? riddleFor(String locationId) =>
      riddlesByLocationId[locationId];
}

