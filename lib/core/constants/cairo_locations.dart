import 'dart:ui' show Offset;

import '../../models/location.dart';

/// Centralized static location data and lookup helpers for Hidden Cairo.
abstract final class CairoLocations {
  /// Static illustrated map asset used for exploration.
  static const String mapImageAsset = 'assets/images/hidden_cairo_map.png';

  /// Normalized (0..1) landmark coordinates on [mapImageAsset].
  static const Map<String, Offset> mapPositions = <String, Offset>{
    'al_azhar_mosque': Offset(0.625, 0.165),
    'saladin_citadel': Offset(0.77, 0.275),
    'al_muizz_street': Offset(0.42, 0.375),
    'bab_zuweila': Offset(0.74, 0.465),
    'sultan_hassan_mosque': Offset(0.425, 0.56),
    'mosque_of_ibn_tulun': Offset(0.835, 0.655),
    'al_rifai_mosque': Offset(0.395, 0.78),
  };

  /// Ordered list of the seven featured Hidden Cairo landmarks.
  static const List<Location> all = <Location>[
    Location(
      id: 'sultan_hassan_mosque',
      name: 'Sultan Hassan Mosque',
      category: LocationCategory.architectural,
      description:
          'A monumental 14th-century Mamluk mosque and madrasa famed for its '
          'towering stone portal, cavernous central courtyard, and soaring '
          'proportion.',
      historicalFacts: <String>[
        'Commissioned in 1356 CE by Sultan al-Nasir Hasan and largely completed around 1363 CE.',
        'Designed with four monumental iwans around an open courtyard to teach all four Sunni schools of law.',
        'One of its original minarets collapsed in 1361 during construction, leading to changes in the final design.',
        'Stands directly across from Al-Rifa\'i Mosque at the foot of the Saladin Citadel.',
      ],
      image: 'assets/images/Sultan-Hassan-Mosque.png',
      address: 'Salah El-Din Square, El-Khalifa, Cairo',
    ),
    Location(
      id: 'saladin_citadel',
      name: 'Saladin Citadel',
      category: LocationCategory.historical,
      description:
          'A medieval Islamic hilltop fortress built to defend Cairo and '
          'long used as the seat of Egypt\'s rulers, offering sweeping views '
          'across the city.',
      historicalFacts: <String>[
        'Construction began in 1176 CE under Salah al-Din (Saladin) to unite and fortify Cairo and Fustat.',
        'Served as the center of government in Egypt for nearly 700 years across Ayyubid, Mamluk, Ottoman, and modern eras.',
        'Houses major historic monuments within its walls, including the Mosque of Muhammad Ali and the Mosque of al-Nasir Muhammad.',
        'Built on a spur of the Muqattam Hills overlooking Historic Cairo.',
      ],
      image: 'assets/images/Saladin-Citadel.png',
      address: 'Salah El-Din Al-Ayyubi Street, El-Khalifa, Cairo',
    ),
    Location(
      id: 'al_muizz_street',
      name: 'Al-Muizz Street',
      category: LocationCategory.cultural,
      description:
          'The historic main artery of Fatimid Cairo, lined with bustling '
          'workshops, medieval palaces, sabil-kuttabs, and centuries-old '
          'religious complexes.',
      historicalFacts: <String>[
        'Laid out in the 10th century as the grand ceremonial spine of Fatimid Cairo.',
        'Runs roughly one kilometer between Bab al-Futuh in the north and Bab Zuweila in the south.',
        'Contains one of the densest concentrations of medieval Islamic architecture in the world, including the Qalawun complex and Bayt al-Suhaymi.',
        'Today serves as a vibrant pedestrian heritage corridor linking Historic Cairo\'s markets and monuments.',
      ],
      image: 'assets/images/Al-Muizz-Street.png',
      address: 'Al-Muizz li-Din Allah Al-Fatimi Street, El-Gamaliya, Cairo',
    ),
    Location(
      id: 'bab_zuweila',
      name: 'Bab Zuweila',
      category: LocationCategory.historical,
      description:
          'A fortified 11th-century stone gate marking the southern threshold '
          'of medieval Cairo, crowned by twin Mamluk minarets rising above its '
          'bastions.',
      historicalFacts: <String>[
        'Completed in 1092 CE under the Fatimid vizier Badr al-Jamali as the southern gate of the walled city.',
        'Named after the Zuwayla Berber soldiers who garrisoned the surrounding quarter.',
        'In the early 15th century, Sultan al-Mu\'ayyad Shaykh built his mosque beside the gate and placed two minarets atop its towers.',
        'It is the only remaining southern gate of Fatimid Cairo.',
      ],
      image: 'assets/images/Bab-Zuweila.png',
      address: 'Southern end of Al-Muizz Street, El-Darb El-Ahmar, Cairo',
    ),
    Location(
      id: 'al_azhar_mosque',
      name: 'Al-Azhar Mosque',
      category: LocationCategory.religious,
      description:
          'One of Cairo\'s foundational mosques and a centuries-old beacon of '
          'Islamic scholarship, featuring a luminous marble courtyard framed by '
          'generations of craftsmanship.',
      historicalFacts: <String>[
        'Founded in 970 CE by Fatimid commander Jawhar al-Siqilli and opened for prayer in 972 CE.',
        'Grew into Al-Azhar University, among the oldest continuously operating centers of learning in the world.',
        'Its architecture blends original Fatimid arcades with later Mamluk and Ottoman minarets, portals, and prayer halls.',
        'Named in honor of Fatimah al-Zahra, daughter of the Prophet Muhammad.',
      ],
      image: 'assets/images/Al-Azhar-Mosque.png',
      address: 'Al-Azhar Square, El-Darb El-Ahmar, Cairo',
    ),
    Location(
      id: 'mosque_of_ibn_tulun',
      name: 'Mosque of Ibn Tulun',
      category: LocationCategory.hiddenGems,
      description:
          'A tranquil 9th-century sanctuary built of carved stucco and brick, '
          'prized for its vast sunlit courtyard and distinctive external spiral '
          'minaret.',
      historicalFacts: <String>[
        'Commissioned by Ahmad ibn Tulun and completed in 879 CE, making it the oldest mosque in Cairo surviving in its original form.',
        'Constructed from fired brick coated in finely carved gypsum stucco rather than cut stone.',
        'Its unique spiral outer-staircase minaret echoes the Great Mosque of Samarra in Iraq.',
        'Surrounded by a protective outer enclosure wall (ziyada) that shields the courtyard from street noise.',
      ],
      image: 'assets/images/Mosque-of-Ibn-Tulun.png',
      address: 'Ahmed Ibn Tulun Square, Sayyida Zeinab, Cairo',
    ),
    Location(
      id: 'al_rifai_mosque',
      name: 'Al-Rifa\'i Mosque',
      category: LocationCategory.religious,
      description:
          'A grand Neo-Mamluk royal mosque and mausoleum facing Sultan Hassan, '
          'adorned with towering marble columns, gilded ceilings, and intricate '
          'woodwork.',
      historicalFacts: <String>[
        'Commissioned in 1869 by Khushyar Hanim, mother of Khedive Ismail, and completed in 1912.',
        'Designed by Hussein Fahmy Pasha and later completed by architect Max Herz in a Neo-Mamluk revival style.',
        'Named after the medieval Sufi mystic Ahmad al-Rifa\'i, whose shrine is housed inside.',
        'Serves as the resting place for members of Egypt\'s royal family, including Khedive Ismail and King Farouk.',
      ],
      image: 'assets/images/Al-Rifai-Mosque.png',
      address: 'Midan Al-Qalaa (Citadel Square), El-Khalifa, Cairo',
    ),
  ];

  /// Returns the location matching [id], or `null` if not found.
  static Location? byId(String id) {
    for (final location in all) {
      if (location.id == id) return location;
    }
    return null;
  }

  /// Returns all locations belonging to [category].
  static List<Location> byCategory(LocationCategory category) =>
      List<Location>.unmodifiable(
        all.where((location) => location.category == category),
      );
}
