import '../../models/collection/landmark_story.dart';
import 'cairo_locations.dart';

/// Member 4's historical stories for the seven landmarks in
/// [CairoLocations.all]. Written in short, simple, friendly language.
/// Keys are Member 2's location ids; names, images and addresses stay in
/// [CairoLocations].
abstract final class CairoHistory {
  static const Map<String, LandmarkStory> stories = {
    'sultan_hassan_mosque': LandmarkStory(
      locationId: 'sultan_hassan_mosque',
      era: 'Mamluk Era',
      period: '1356 – 1363 CE',
      sortYear: 1356,
      intro:
          'Imagine a building so big that the king who ordered it never got '
          'to see it finished. That is Sultan Hassan, a giant mosque and '
          'school made of stone.',
      sections: [
        StorySection(
          title: 'A king with a big plan',
          body:
              'Sultan Hassan ruled Egypt about 670 years ago. A sad sickness '
              'called the Black Death had just hit Cairo. Many rich families '
              'were gone and their money came to the king. He decided to '
              'spend it on the biggest and best building Cairo had ever seen: '
              'a mosque, a school and a royal tomb, all in one place, right '
              'in front of the Citadel.',
        ),
        StorySection(
          title: 'Four corners, four teachers',
          body:
              'Walk inside and you find an open courtyard with four huge '
              'halls around it. These halls are called iwans. Each hall was '
              'a classroom for one of the four main schools of Islamic law. '
              'Students lived in little rooms around the corners. So this '
              'mosque was also a university!',
        ),
        StorySection(
          title: 'A sad twist',
          body:
              'Building was not smooth. One minaret fell down in 1361, and '
              'many people were hurt. That same year, Sultan Hassan was '
              'removed from power and never came back. One of his helpers '
              'finished the work in 1363. The great tomb room was built for '
              'the sultan, but his body was never found. His sons were '
              'buried there instead.',
        ),
        StorySection(
          title: 'Strong like a castle',
          body:
              'The walls are so thick and tall that soldiers later used the '
              'roof as a fort to shoot at the Citadel! Today you can walk in '
              'peacefully and look up at the giant stone doorway. It is about '
              '38 metres high, as tall as a 12-floor building.',
        ),
      ],
      significance:
          'Many people say it is the most beautiful Mamluk building in '
          'Cairo. It shows how rulers used big buildings to show their '
          'power and to help people learn.',
      highlights: [
        'It was built in only seven years, which is very fast for its size.',
        'The stone doorway is about 38 metres tall.',
        'The royal tomb was built for the sultan, but he was never buried there.',
        'It has four halls so students could learn all four schools of law.',
      ],
    ),
    'saladin_citadel': LandmarkStory(
      locationId: 'saladin_citadel',
      era: 'Ayyubid to Modern Era',
      period: '1176 CE and later',
      sortYear: 1176,
      intro:
          'High on a hill above Cairo sits a giant fortress. For almost 700 '
          'years, the people who ruled Egypt lived and worked right here.',
      sections: [
        StorySection(
          title: 'A castle to keep Cairo safe',
          body:
              'Salah al-Din, also called Saladin, was a famous leader. In '
              '1176 he started building a strong fortress on a rocky hill '
              'called the Muqattam Hills. From the top, guards could see '
              'enemies coming from far away. His nephew finished the work '
              'about 30 years later.',
        ),
        StorySection(
          title: 'A city inside a castle',
          body:
              'Later, the Mamluk sultans turned it into a royal city with '
              'palaces, courts and mosques. Sultan al-Nasir Muhammad built '
              'a mosque here in 1318. Imagine living inside a walled town '
              'on top of a hill!',
        ),
        StorySection(
          title: 'The day that changed Egypt',
          body:
              'In 1811, a ruler named Muhammad Ali invited the Mamluk '
              'leaders to a big party at the Citadel. It was a trap. After '
              'that day, the Mamluks lost their power and Muhammad Ali '
              'became the strong leader of Egypt.',
        ),
        StorySection(
          title: 'The shiny mosque',
          body:
              'Muhammad Ali then built a new mosque on the highest part, '
              'between 1830 and 1848. It looks like the mosques in Istanbul, '
              'with a big silver dome and two thin, tall minarets. You can '
              'spot it from all over Cairo. The Citadel stayed the home of '
              'the government until 1874.',
        ),
      ],
      significance:
          'The Citadel shows how Egypt was ruled for hundreds of years. '
          'It is part of Historic Cairo, a World Heritage Site that the '
          'whole world wants to protect.',
      highlights: [
        'It was the home of Egypt\'s rulers for almost 700 years.',
        'It sits on a hill, so the views of Cairo are amazing.',
        'Two famous mosques are inside: al-Nasir Muhammad and Muhammad Ali.',
        'It was built to protect Cairo from enemies.',
      ],
    ),
    'al_muizz_street': LandmarkStory(
      locationId: 'al_muizz_street',
      era: 'Fatimid Era and later',
      period: '969 CE and later',
      sortYear: 969,
      intro:
          'Walk down one street and meet 1,000 years of Cairo. Al-Muizz '
          'Street is like a giant outdoor museum, and you can walk through '
          'it for free.',
      sections: [
        StorySection(
          title: 'The royal road',
          body:
              'Cairo was born in 969 CE. Its first leaders planned one long '
              'main street for parades and markets. The street was named '
              'after the caliph al-Muizz, who moved to the new city in 973. '
              'Imagine soldiers, traders and kings all passing by!',
        ),
        StorySection(
          title: 'Two gates, one street',
          body:
              'The street is about one kilometre long. It starts at a north '
              'gate called Bab al-Futuh and ends at a south gate called Bab '
              'Zuweila. In between you can see mosques, schools and '
              'hospitals built by many rulers. One of them, the Qalawun '
              'complex from 1285, even had a hospital, a school and a tomb '
              'together.',
        ),
        StorySection(
          title: 'Fountains and old homes',
          body:
              'Look closely and you will see old water fountains with '
              'little schools on top. They gave free water and lessons to '
              'children. Bayt al-Suhaymi is a rich merchant\'s house from '
              '1648. From outside it looks plain, but inside it is full of '
              'beautiful rooms.',
        ),
        StorySection(
          title: 'Saved and shiny again',
          body:
              'For years the street was dusty and forgotten. In the 2000s, '
              'workers cleaned and repaired it. Cars were kept out of the '
              'middle part, so now you can stroll safely and look at '
              'everything.',
        ),
      ],
      significance:
          'It has one of the biggest collections of medieval Islamic '
          'buildings in the world. It shows how a single street can tell '
          'the story of a whole city.',
      highlights: [
        'It was planned in 969 CE, when Cairo was first built.',
        'It is named after the caliph al-Muizz.',
        'It is about one kilometre long, from Bab al-Futuh to Bab Zuweila.',
        'Today you can walk it on foot.',
      ],
    ),
    'bab_zuweila': LandmarkStory(
      locationId: 'bab_zuweila',
      era: 'Fatimid and Mamluk Era',
      period: '1092 CE; minarets 1415–1422 CE',
      sortYear: 1092,
      intro:
          'Bab Zuweila is a giant stone gate with two tall towers on top. '
          'It is the last south gate of old Cairo, and you can climb up '
          'for a great view.',
      sections: [
        StorySection(
          title: 'The south door of the city',
          body:
              'Long ago, Cairo had walls and big gates to keep it safe. In '
              '1092, a leader named Badr al-Jamali built this gate in strong '
              'stone. It is named after the Zuwayla, a group of Berber '
              'soldiers who lived nearby.',
        ),
        StorySection(
          title: 'Where everyone gathered',
          body:
              'People, camels and parades all passed through this gate. '
              'It was also a place for big public events. In 1517, the last '
              'Mamluk sultan, Tumanbay, was hanged here after the Ottomans '
              'took over Egypt. It marked the end of an era.',
        ),
        StorySection(
          title: 'Two towers on top',
          body:
              'Between 1415 and 1422, Sultan al-Mu\'ayyad Shaykh built a '
              'mosque next to the gate. He put two slim minarets on top of '
              'the gate\'s towers. Now the old gate looks like a castle '
              'with two spears pointing at the sky.',
        ),
        StorySection(
          title: 'The gate of wishes',
          body:
              'Some people call it the gate of al-Mutawalli, after a holy '
              'man who was said to sit here. For many years, people hung '
              'cloth and pushed nails into the doors to make a wish or to '
              'ask for healing.',
        ),
      ],
      significance:
          'It is the only south gate of Fatimid Cairo that is still '
          'standing. It lets us picture how the old walled city looked and '
          'how people lived.',
      highlights: [
        'It was finished in 1092 CE.',
        'It is named after the Zuwayla Berber soldiers.',
        'You can climb the two minarets and see old Cairo from above.',
        'People once made wishes by hanging cloth on its doors.',
      ],
    ),
    'al_azhar_mosque': LandmarkStory(
      locationId: 'al_azhar_mosque',
      era: 'Fatimid Era to today',
      period: '970 – 972 CE',
      sortYear: 970,
      intro:
          'Al-Azhar is one of the first buildings of Cairo, and one of the '
          'oldest schools in the world that is still open. Students have '
          'been learning here for over 1,000 years!',
      sections: [
        StorySection(
          title: 'A new city, a new mosque',
          body:
              'A general named Jawhar al-Siqilli built Cairo in 969 CE. '
              'A year later he started this mosque. It opened for prayer '
              'in 972. Its name, al-Azhar, is linked to Fatimah al-Zahra, '
              'the Prophet Muhammad\'s daughter, whose name means "the '
              'shining one".',
        ),
        StorySection(
          title: 'From mosque to school',
          body:
              'Soon, teachers began giving lessons in the mosque, and '
              'students came to learn. Over time it grew into Al-Azhar '
              'University. Students came from many countries and sat in '
              'circles around their teachers.',
        ),
        StorySection(
          title: 'Many rulers, many styles',
          body:
              'Later rulers kept adding pieces. The Mamluks built tall '
              'minarets, like the ones of Aqbugha and Qaytbay. In the 1700s, '
              'an emir named Abd al-Rahman Katkhuda repaired and enlarged '
              'it. That is why Al-Azhar mixes many styles in one place.',
        ),
        StorySection(
          title: 'The shining courtyard',
          body:
              'The big courtyard has a bright marble floor and rows of '
              'arches around it. It is a calm place where you can imagine '
              'students sitting and reading, just like they did a thousand '
              'years ago.',
        ),
      ],
      significance:
          'Al-Azhar links the birth of Cairo to a school that is still '
          'teaching today. Its buildings show the work of many different '
          'rulers.',
      highlights: [
        'It was built in 970 CE and opened for prayer in 972 CE.',
        'It grew into one of the oldest universities in the world.',
        'Its minarets come from different centuries.',
        'Students came from all over the Muslim world.',
      ],
    ),
    'mosque_of_ibn_tulun': LandmarkStory(
      locationId: 'mosque_of_ibn_tulun',
      era: 'Tulunid Era',
      period: '876 – 879 CE',
      sortYear: 876,
      intro:
          'This is the oldest mosque in Cairo that still looks the way it '
          'did when it was built. It has a huge empty courtyard and a '
          'minaret with a spiral stair on the outside.',
      sections: [
        StorySection(
          title: 'A governor who became a ruler',
          body:
              'Ahmad ibn Tulun came to Egypt in 868 to work for the Abbasid '
              'caliph, who ruled from Iraq. Little by little, he became the '
              'real ruler of Egypt. He built a new royal city and put this '
              'great mosque at its centre. It was finished in 879.',
        ),
        StorySection(
          title: 'Bricks, not stone',
          body:
              'Most Cairo mosques are made of stone. This one is made of '
              'baked brick covered with carved plaster, like a giant '
              'sculpture. It also has pointed arches, which were very '
              'modern for that time.',
        ),
        StorySection(
          title: 'The spiral tower',
          body:
              'The minaret stands outside the main walls. You climb it by '
              'a staircase that winds around the outside, like a snail '
              'shell. The idea came from a famous mosque in Samarra, in '
              'Iraq. The top was later rebuilt in 1296 by Sultan Lajin.',
        ),
        StorySection(
          title: 'Saved from being forgotten',
          body:
              'After Ibn Tulun\'s family lost power, his royal city was '
              'abandoned, and the mosque was almost forgotten. Travellers '
              'used it as a shelter. Sultan Lajin repaired it, and many '
              'years later, experts fixed it again.',
        ),
      ],
      significance:
          'It is one of the best examples of early Islamic building in '
          'Egypt. Its huge, calm courtyard is about two football fields '
          'big.',
      highlights: [
        'It was finished in 879 CE.',
        'It is built of brick and carved plaster, not stone.',
        'Its minaret has a spiral staircase on the outside.',
        'Its courtyard is one of the biggest in Cairo.',
      ],
    ),
    'al_rifai_mosque': LandmarkStory(
      locationId: 'al_rifai_mosque',
      era: 'Khedival Era',
      period: '1869 – 1912 CE',
      sortYear: 1869,
      intro:
          'Al-Rifa\'i looks like it is 600 years old, but it is much newer! '
          'It was built to match Sultan Hassan next door, and it is the '
          'resting place of Egypt\'s last kings.',
      sections: [
        StorySection(
          title: 'A mother\'s gift',
          body:
              'In 1869, Khushyar Hanim, the mother of ruler Khedive Ismail, '
              'ordered a new mosque here. It was built on the place of '
              'older holy shrines, including the one of Sheikh Ahmad '
              'al-Rifa\'i, a wise teacher from the 12th century.',
        ),
        StorySection(
          title: 'Stop and start',
          body:
              'The architect Hussein Fahmy Pasha began the work, but money '
              'ran out and Ismail lost his throne in 1879. The building '
              'stood unfinished for years. Under Khedive Abbas II, the '
              'architect Max Herz helped complete it. It was finally '
              'finished in 1912.',
        ),
        StorySection(
          title: 'Old style, new building',
          body:
              'The builders copied the grand Mamluk style, with a huge '
              'doorway, patterned stone and tall rooms with golden '
              'ceilings. Standing face to face with Sultan Hassan, it was '
              'made to look like a perfect partner for it.',
        ),
        StorySection(
          title: 'A royal resting place',
          body:
              'Egypt\'s royal family chose this place for their tombs. '
              'Khedive Ismail, Sultan Hussein Kamel and King Fuad I are '
              'buried here. King Farouk joined them in 1965. In 1980, the '
              'Shah of Iran, who had left his country, was buried here too.',
        ),
      ],
      significance:
          'It shows how Egypt in the 1800s and 1900s loved its old '
          'buildings so much that it built a new one in the same style. '
          'It also holds the tombs of the last royal family.',
      highlights: [
        'It was started in 1869 and finished in 1912.',
        'The architects were Hussein Fahmy and Max Herz.',
        'It holds the shrine of Sheikh Ahmad al-Rifa\'i.',
        'King Farouk and Khedive Ismail are buried here.',
      ],
    ),
  };

  static LandmarkStory? byLocationId(String id) => stories[id];

  /// Locations in the order shown in the collection (Member 2's order).
  static List<String> get locationIds =>
      [for (final l in CairoLocations.all) l.id];
}
