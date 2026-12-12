import 'dart:ui' show Rect;

import '../../models/quests/quest.dart';

/// Central quest catalog for Member 3 (Quests & Challenges).
///
/// Gameplay direction: a treasure hunt, not a history exam. Most steps are
/// visual or tap-based (spot, match, pick, order, map, photo); short Quick
/// Choice questions are occasional and never require typing.
///
/// * Every quest points at one of the seven areas in `CairoLocations.all`
///   through its canonical `locationId`; no second location list exists.
/// * Every fact revealed after a step is read by index from that landmark's
///   verified `historicalFacts` (`QuestStep.factIndex`). Match/order/quiz
///   content is drawn from the same facts and descriptions. Edit those
///   facts first if content changes.
/// * Spot-the-Detail areas are 0..1 rectangles on the bundled landmark
///   illustrations. They describe what is visible in the picture, not
///   historical claims; re-check them if an image is replaced.
/// * Quest ids are kept stable from the first version so XP already
///   awarded for `quest:<id>` is never awarded twice.
abstract final class CairoQuests {
  static const List<Quest> all = [
    // ------------------------------------------------------- Sultan Hassan
    Quest(
      id: 'sultan_hassan_portal',
      locationId: 'sultan_hassan_mosque',
      title: 'The Architect\'s Eye',
      tagline: 'Read a Mamluk masterpiece like its builders did.',
      description:
          'Train your eye on the giant at the Citadel\'s foot: spot its '
          'portal, match its features, and piece together how it was built.',
      difficulty: QuestDifficulty.easy,
      xpReward: 150,
      estimatedMinutes: 10,
      steps: [
        QuestStep(
          id: 'portal_spot',
          title: 'The Grand Portal',
          clue: QuestClue(
            text: 'Every great building has a doorway that announces it.',
            hint: 'Look low and central, right beneath the dome.',
          ),
          challenge: SpotDetailChallenge(
            prompt: 'Tap where this close-up appears on the mosque.',
            image: 'assets/images/Sultan-Hassan-Mosque.png',
            targets: [Rect.fromLTRB(0.38, 0.55, 0.62, 0.85)],
          ),
          factIndex: 0,
        ),
        QuestStep(
          id: 'features_match',
          title: 'Four Schools, One Courtyard',
          clue: QuestClue(
            text: 'This mosque was built to teach, and to be seen.',
            hint: 'There are four iwans: one for each school of law.',
          ),
          challenge: MatchPairsChallenge(
            prompt: 'Match each name to what it means here.',
            pairs: [
              MatchPair('Four iwans', 'One for each Sunni school of law'),
              MatchPair('Sultan al-Nasir Hasan', 'Commissioned the mosque'),
              MatchPair('Al-Rifa\'i Mosque', 'Stands directly across from it'),
            ],
          ),
          factIndex: 1,
        ),
        QuestStep(
          id: 'build_order',
          title: 'Building Through Trouble',
          clue: QuestClue(
            text: 'Not everything went to plan while this giant rose.',
            hint: 'A minaret fell before the work was largely finished.',
          ),
          challenge: OrderChallenge(
            prompt: 'Tap these moments in the order they happened.',
            items: [
              'Sultan al-Nasir Hasan commissions the mosque',
              'A minaret collapses during construction',
              'The mosque is largely completed',
            ],
          ),
          factIndex: 2,
        ),
      ],
    ),

    // ------------------------------------------------------ Saladin Citadel
    Quest(
      id: 'citadel_seat_of_power',
      locationId: 'saladin_citadel',
      title: 'Secrets Behind the Walls',
      tagline: 'Find the fortress that ruled Egypt for centuries.',
      description:
          'Track the hilltop fortress on the map, uncover how long it held '
          'power, then capture a landmark inside its walls.',
      difficulty: QuestDifficulty.medium,
      xpReward: 200,
      estimatedMinutes: 15,
      steps: [
        QuestStep(
          id: 'find_fortress',
          title: 'The Hilltop Fortress',
          clue: QuestClue(
            text: 'Walls on a hill, keeping watch over the old city.',
            hint: 'Look for a pin beside long, low fortress walls.',
          ),
          challenge: MapHuntChallenge(
            prompt: 'Find the pin beside the fortress walls.',
            targetLocationId: 'saladin_citadel',
          ),
          factIndex: 3,
        ),
        QuestStep(
          id: 'seat_of_power',
          title: 'Seat of Power',
          clue: QuestClue(
            text: 'Rulers came and went; the Citadel stayed.',
            hint: 'Think centuries, not decades.',
          ),
          challenge: QuizChallenge(
            question: 'How long was the Citadel Egypt\'s seat of government?',
            options: ['About 70 years', 'Nearly 700 years'],
            correctIndex: 1,
          ),
          factIndex: 0,
        ),
        QuestStep(
          id: 'mosque_photo',
          title: 'A Mosque Within the Walls',
          clue: QuestClue(
            text: 'Inside the walls stands the Mosque of Muhammad Ali.',
            hint: 'Shoot from an open, public courtyard or terrace.',
          ),
          challenge: PhotoChallenge(
            instruction:
                'Capture the Mosque of Muhammad Ali from a public viewpoint.',
            lookFor: 'Frame the whole mosque from a public area',
          ),
          factIndex: 2,
        ),
      ],
    ),

    // ------------------------------------------------------ Al-Muizz Street
    Quest(
      id: 'muizz_fatimid_spine',
      locationId: 'al_muizz_street',
      title: 'The Street of Stories',
      tagline: 'Walk a thousand years down one street.',
      description:
          'Pair the street\'s stories with their places, spot the gate at '
          'its far end, and collect a façade of your own.',
      difficulty: QuestDifficulty.medium,
      xpReward: 200,
      estimatedMinutes: 20,
      steps: [
        QuestStep(
          id: 'street_match',
          title: 'Gates and Stories',
          clue: QuestClue(
            text: 'Two gates bookend this street, one at each end.',
            hint: 'Bab Zuweila guards the south.',
          ),
          challenge: MatchPairsChallenge(
            prompt: 'Match each place or number to its story.',
            pairs: [
              MatchPair('Bab al-Futuh', 'The northern gate'),
              MatchPair('Bab Zuweila', 'The southern gate'),
              MatchPair('10th century', 'When the street was laid out'),
              MatchPair('About 1 km', 'The length of the street'),
            ],
          ),
          factIndex: 1,
        ),
        QuestStep(
          id: 'gate_spot',
          title: 'The Far Gate',
          clue: QuestClue(
            text: 'Look past the lanterns to the end of the street.',
            hint: 'It glows in the distance, near the centre.',
          ),
          challenge: SpotDetailChallenge(
            prompt: 'Tap where this close-up appears in the street.',
            image: 'assets/images/Al-Muizz-Street.png',
            targets: [Rect.fromLTRB(0.42, 0.46, 0.60, 0.68)],
          ),
          factIndex: 0,
        ),
        QuestStep(
          id: 'facade_photo',
          title: 'Collect a Façade',
          clue: QuestClue(
            text: 'Medieval palaces and mosques line both sides.',
            hint: 'A carved doorway or window makes a great shot.',
          ),
          challenge: PhotoChallenge(
            instruction: 'Capture a historic façade or doorway on the street.',
            lookFor: 'Frame one building\'s entrance',
          ),
          factIndex: 2,
        ),
      ],
    ),

    // ---------------------------------------------------------- Bab Zuweila
    Quest(
      id: 'zuweila_southern_gate',
      locationId: 'bab_zuweila',
      title: 'The Gatekeeper\'s Riddle',
      tagline: 'Solve the riddle of Cairo\'s last southern gate.',
      description:
          'Pick the gate from the riddle, find its crowning minarets, and '
          'learn who gave it its name.',
      difficulty: QuestDifficulty.medium,
      xpReward: 200,
      estimatedMinutes: 10,
      prerequisiteQuestIds: ['muizz_fatimid_spine'],
      steps: [
        QuestStep(
          id: 'gate_riddle',
          title: 'The Riddle',
          clue: QuestClue(
            text: 'I am a stone gate, and two minarets crown my towers.',
            hint: 'Look for a doorway between two round towers.',
          ),
          challenge: FindClueChallenge(
            prompt: 'Which picture shows the gate from the riddle?',
            locationIds: ['saladin_citadel', 'bab_zuweila', 'al_azhar_mosque'],
            correctIndex: 1,
          ),
          factIndex: 3,
        ),
        QuestStep(
          id: 'minarets_spot',
          title: 'Crowned Towers',
          clue: QuestClue(
            text: 'A sultan placed two minarets on top of this gate.',
            hint: 'Look up, high above the towers. Either one counts.',
          ),
          challenge: SpotDetailChallenge(
            prompt: 'Tap where this close-up appears on the gate.',
            image: 'assets/images/Bab-Zuweila.png',
            targets: [
              Rect.fromLTRB(0.22, 0.03, 0.40, 0.45),
              Rect.fromLTRB(0.60, 0.03, 0.78, 0.45),
            ],
          ),
          factIndex: 2,
        ),
        QuestStep(
          id: 'gate_name',
          title: 'Whose Gate?',
          clue: QuestClue(
            text: 'Gates often take their names from the people nearby.',
            hint: 'Think of the soldiers who lived in the quarter.',
          ),
          challenge: QuizChallenge(
            question: 'Who is Bab Zuweila named after?',
            options: ['A Mamluk sultan', 'The Zuwayla Berber soldiers'],
            correctIndex: 1,
          ),
          factIndex: 0,
        ),
      ],
    ),

    // ------------------------------------------------------ Al-Azhar Mosque
    Quest(
      id: 'azhar_light_of_learning',
      locationId: 'al_azhar_mosque',
      title: 'A Place of Learning',
      tagline: 'Discover a mosque that became a university.',
      description:
          'Match the mosque\'s milestones, place it in Cairo\'s timeline, '
          'and spot the towers later rulers added.',
      difficulty: QuestDifficulty.easy,
      xpReward: 150,
      estimatedMinutes: 10,
      steps: [
        QuestStep(
          id: 'milestones_match',
          title: 'Milestones',
          clue: QuestClue(
            text: 'Founded by a commander, named in honour of a daughter.',
            hint: 'It opened for prayer two years after it was founded.',
          ),
          challenge: MatchPairsChallenge(
            prompt: 'Match each milestone to its meaning.',
            pairs: [
              MatchPair('970 CE', 'Founded by Jawhar al-Siqilli'),
              MatchPair('972 CE', 'Opened for prayer'),
              MatchPair('Fatimah al-Zahra', 'The mosque\'s namesake'),
            ],
          ),
          factIndex: 1,
        ),
        QuestStep(
          id: 'cairo_timeline',
          title: 'Cairo\'s Timeline',
          clue: QuestClue(
            text: 'Al-Azhar is old, but it is not Cairo\'s oldest landmark.',
            hint: 'Ibn Tulun came first; the Citadel came last.',
          ),
          challenge: OrderChallenge(
            prompt: 'Tap these landmarks from oldest to newest.',
            items: [
              'Mosque of Ibn Tulun',
              'Al-Azhar Mosque',
              'Bab Zuweila',
              'Saladin Citadel',
            ],
          ),
          factIndex: 0,
        ),
        QuestStep(
          id: 'minaret_spot',
          title: 'Layers of Time',
          clue: QuestClue(
            text: 'Later rulers added minarets to the Fatimid mosque.',
            hint: 'Look for the tall towers on either side. Either counts.',
          ),
          challenge: SpotDetailChallenge(
            prompt: 'Tap where this close-up appears on the mosque.',
            image: 'assets/images/Al-Azhar-Mosque.png',
            targets: [
              Rect.fromLTRB(0.20, 0.04, 0.34, 0.50),
              Rect.fromLTRB(0.66, 0.04, 0.80, 0.50),
            ],
          ),
          factIndex: 2,
        ),
      ],
    ),

    // -------------------------------------------------- Mosque of Ibn Tulun
    Quest(
      id: 'tulun_spiral_minaret',
      locationId: 'mosque_of_ibn_tulun',
      title: 'Patterns and Perspectives',
      tagline: 'Spiral up Cairo\'s oldest surviving mosque.',
      description:
          'Spot the famous spiral minaret, uncover what the walls are made '
          'of, and frame the minaret your own way.',
      difficulty: QuestDifficulty.medium,
      xpReward: 200,
      estimatedMinutes: 15,
      steps: [
        QuestStep(
          id: 'spiral_spot',
          title: 'The Spiral',
          clue: QuestClue(
            text: 'One minaret here wraps its staircase around the outside.',
            hint: 'It rises behind the arcades, right of centre.',
          ),
          challenge: SpotDetailChallenge(
            prompt: 'Tap where this close-up appears in the courtyard.',
            image: 'assets/images/Mosque-of-Ibn-Tulun.png',
            targets: [Rect.fromLTRB(0.55, 0.03, 0.74, 0.53)],
          ),
          factIndex: 2,
        ),
        QuestStep(
          id: 'materials',
          title: 'Under the Stucco',
          clue: QuestClue(
            text: 'The carvings here aren\'t cut from stone.',
            hint: 'Think of something baked in a kiln.',
          ),
          challenge: QuizChallenge(
            question: 'What lies under the carved stucco?',
            options: ['Cut stone', 'Fired brick'],
            correctIndex: 1,
          ),
          factIndex: 3,
        ),
        QuestStep(
          id: 'minaret_photo',
          title: 'Your Perspective',
          clue: QuestClue(
            text: 'Every corner of the courtyard shows the minaret anew.',
            hint: 'Step back across the courtyard to fit it all in.',
          ),
          challenge: PhotoChallenge(
            instruction: 'Capture the spiral minaret from the courtyard.',
            lookFor: 'Fit the whole spiral in frame',
          ),
          factIndex: 0,
        ),
      ],
    ),

    // ---------------------------------------------------- Al-Rifa'i Mosque
    Quest(
      id: 'rifai_royal_resting_place',
      locationId: 'al_rifai_mosque',
      title: 'Echoes in Stone',
      tagline: 'Two giants face each other across one square.',
      description:
          'Find Al-Rifa\'i\'s neighbour, match the people behind it, and '
          'observe its grand interior.',
      difficulty: QuestDifficulty.easy,
      xpReward: 150,
      estimatedMinutes: 10,
      steps: [
        QuestStep(
          id: 'neighbour_find',
          title: 'Across the Square',
          clue: QuestClue(
            text: 'Al-Rifa\'i faces a 14th-century Mamluk giant.',
            hint: 'Look for a grand arched portal beneath a dome.',
          ),
          challenge: FindClueChallenge(
            prompt: 'Which picture shows Al-Rifa\'i\'s neighbour?',
            locationIds: [
              'mosque_of_ibn_tulun',
              'sultan_hassan_mosque',
              'bab_zuweila',
            ],
            correctIndex: 1,
          ),
          factIndex: 1,
        ),
        QuestStep(
          id: 'royal_match',
          title: 'Royal Names',
          clue: QuestClue(
            text: 'A royal mother, an architect and a Sufi mystic.',
            hint: 'The mosque is named after the mystic.',
          ),
          challenge: MatchPairsChallenge(
            prompt: 'Match each person to their part in the story.',
            pairs: [
              MatchPair('Khushyar Hanim', 'Commissioned it in 1869'),
              MatchPair('Max Herz', 'Completed it in 1912'),
              MatchPair('Ahmad al-Rifa\'i', 'The Sufi mystic it\'s named for'),
            ],
          ),
          factIndex: 3,
        ),
        QuestStep(
          id: 'interior_photo',
          title: 'Observe the Grandeur',
          clue: QuestClue(
            text: 'Inside: towering marble columns and gilded ceilings.',
            hint: 'Only take photos where photography is permitted.',
          ),
          challenge: PhotoChallenge(
            instruction: 'Capture the marble columns or a gilded ceiling.',
            lookFor: 'Shoot only where photography is allowed',
          ),
          factIndex: 2,
        ),
      ],
    ),
  ];

  static Quest? byId(String id) {
    for (final q in all) {
      if (q.id == id) return q;
    }
    return null;
  }

  static List<Quest> forLocation(String locationId) =>
      List.unmodifiable(all.where((q) => q.locationId == locationId));
}
