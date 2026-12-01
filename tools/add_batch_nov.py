"""Adds the November question batch: 60 Kerala PSC questions and a hand-written Kids set.

    python tools/add_batch_nov.py

Kerala goes into assets/q/states.json (ids state:kl:50..), kids into assets/q/kids.json. Re-running is
safe: ids that already exist are skipped. Every correct answer is option index 0 here; the app
shuffles options when it shows a question.
"""
import json
import os

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")

# (question, [right, wrong, wrong, wrong], difficulty 1-3, explanation)
KERALA = [
    ("Which district of Kerala has the longest coastline?", ["Kannur", "Idukki", "Wayanad", "Palakkad"], 3, "Kannur has the longest coastline among Kerala's districts."),
    ("Which is the only district of Kerala without a coastline or a border with another state?", ["Kottayam", "Idukki", "Wayanad", "Palakkad"], 3, "Kottayam is landlocked within Kerala: it touches neither the sea nor another state."),
    ("How many districts does Kerala have?", ["14", "12", "16", "10"], 1, "Kerala has 14 districts; Kasaragod (1984) was the latest to be formed."),
    ("Which was the last district of Kerala to be formed (1984)?", ["Kasaragod", "Wayanad", "Pathanamthitta", "Idukki"], 2, "Kasaragod was carved out of Kannur district in 1984."),
    ("Which is the smallest district of Kerala by area?", ["Alappuzha", "Kollam", "Kasaragod", "Kottayam"], 2, "Alappuzha is Kerala's smallest district by area."),
    ("Which district of Kerala has the highest population?", ["Malappuram", "Thiruvananthapuram", "Ernakulam", "Kozhikode"], 2, "Malappuram is Kerala's most populous district (Census 2011)."),
    ("Which pass is the widest gap in the Western Ghats, linking Kerala and Tamil Nadu?", ["Palakkad Gap", "Thal Ghat", "Bhor Ghat", "Shencottah Gap"], 2, "The Palakkad Gap is about 30 to 40 km wide."),
    ("Bharathapuzha is also known by which name?", ["Nila", "Pamba", "Chaliyar", "Kabini"], 1, "Bharathapuzha, Kerala's second-longest river, is also called the Nila."),
    ("Which river is called the 'Dakshina Bhageerathi'?", ["Pamba", "Periyar", "Chaliyar", "Bharathapuzha"], 3, "The Pamba, linked with Sabarimala, is called Dakshina Bhageerathi."),
    ("The Idukki arch dam is built across which river?", ["Periyar", "Pamba", "Bharathapuzha", "Kabini"], 2, "The Idukki arch dam stands across the Periyar at the Kuravan and Kurathi hills."),
    ("Mullaperiyar dam is located in which district of Kerala?", ["Idukki", "Pathanamthitta", "Wayanad", "Palakkad"], 2, "Mullaperiyar is in Idukki district, though Tamil Nadu operates it."),
    ("Which is the largest wildlife sanctuary in Kerala?", ["Periyar Tiger Reserve", "Wayanad Wildlife Sanctuary", "Chinnar Wildlife Sanctuary", "Parambikulam Tiger Reserve"], 2, "Periyar in Thekkady is Kerala's largest protected wildlife area."),
    ("Which was the first wildlife sanctuary in Kerala?", ["Periyar", "Neyyar", "Thattekkad", "Chinnar"], 3, "Periyar was declared a sanctuary in 1934 as the Nellikampatti sanctuary and later expanded."),
    ("Thattekkad Bird Sanctuary is named after which ornithologist?", ["Salim Ali", "M. S. Swaminathan", "Jim Corbett", "Verghese Kurien"], 1, "It is officially the Dr. Salim Ali Bird Sanctuary."),
    ("Kerala's first bird sanctuary, Thattekkad, is in which district?", ["Ernakulam", "Kottayam", "Thrissur", "Kozhikode"], 3, "Thattekkad is near Kothamangalam in Ernakulam district."),
    ("What is the state animal of Kerala?", ["Indian elephant", "Tiger", "Nilgiri tahr", "Lion-tailed macaque"], 1, "The Indian elephant is Kerala's state animal."),
    ("What is the state fish of Kerala?", ["Pearl spot (Karimeen)", "Sardine (Mathi)", "Mackerel (Ayala)", "Tuna (Choora)"], 1, "The pearl spot, karimeen, was declared the state fish in 2010."),
    ("What is the state tree of Kerala?", ["Coconut palm", "Teak", "Rosewood", "Jackfruit tree"], 1, "The coconut palm is Kerala's state tree; the jackfruit is the state fruit."),
    ("What is the state fruit of Kerala?", ["Jackfruit", "Mango", "Banana", "Pineapple"], 1, "Jackfruit was declared Kerala's official fruit in 2018."),
    ("Which city is known as the 'Queen of the Arabian Sea'?", ["Kochi", "Kozhikode", "Kollam", "Alappuzha"], 1, "Kochi earned the name from its historic natural harbour."),
    ("Which town is called the 'Venice of the East'?", ["Alappuzha", "Kochi", "Kumarakom", "Kollam"], 1, "Alappuzha is known for its canals and backwaters."),
    ("Which city is known as the 'Cultural Capital of Kerala'?", ["Thrissur", "Kochi", "Kozhikode", "Palakkad"], 1, "Thrissur is home to Kerala Sahitya Akademi, Sangeetha Nataka Akademi and Thrissur Pooram."),
    ("Mattancherry Palace in Kochi is also known as?", ["Dutch Palace", "Portuguese Palace", "Kanakakkunnu Palace", "Hill Palace"], 2, "Built by the Portuguese around 1555, it was renovated by the Dutch and is called the Dutch Palace."),
    ("Hill Palace, the largest archaeological museum in Kerala, is at?", ["Tripunithura", "Thrissur", "Padmanabhapuram", "Kollam"], 3, "Hill Palace in Tripunithura was the seat of the Kochi royal family."),
    ("Padmanabhapuram Palace, built by the Travancore kings, is now in which state?", ["Tamil Nadu", "Kerala", "Karnataka", "Andhra Pradesh"], 2, "It lies in Kanyakumari district of Tamil Nadu but is maintained by Kerala."),
    ("Who was the ruler of Travancore known as the 'Maker of Modern Travancore'?", ["Marthanda Varma", "Swathi Thirunal", "Sree Chithira Thirunal", "Dharma Raja"], 2, "Marthanda Varma unified and expanded Travancore in the 18th century."),
    ("Which Travancore ruler was a famous composer of Carnatic music?", ["Swathi Thirunal", "Marthanda Varma", "Ayilyam Thirunal", "Sree Moolam Thirunal"], 1, "Swathi Thirunal Rama Varma composed hundreds of songs."),
    ("Thrippadidanam (1750), dedicating Travancore to Sree Padmanabha, was made by?", ["Marthanda Varma", "Dharma Raja", "Swathi Thirunal", "Velu Thampi Dalawa"], 3, "Marthanda Varma dedicated the kingdom to the deity in 1750."),
    ("The Kundara Proclamation (1809) was issued by?", ["Velu Thampi Dalawa", "Paliath Achan", "Pazhassi Raja", "Marthanda Varma"], 2, "Velu Thampi Dalawa called on people to rise against the British."),
    ("Which reformer is known for the Kallumala Samaram (stone-necklace agitation)?", ["Ayyankali", "Pandit Karuppan", "Sree Narayana Guru", "Chattampi Swamikal"], 3, "Ayyankali led protests against forcing lower-caste women to wear stone necklaces."),
    ("Ayyankali is remembered for a 'villuvandi' journey, which was?", ["A bullock-cart ride on public roads denied to his caste", "A boat race on Vembanad", "A march to Delhi", "A temple festival procession"], 2, "In 1893 he rode a bullock cart on roads barred to his community."),
    ("Who founded the Sahodara Sangham and coined 'No caste, no religion, no God for man'?", ["Sahodaran Ayyappan", "Sree Narayana Guru", "K. Kelappan", "Vagbhatananda"], 2, "Sahodaran Ayyappan, a disciple of Sree Narayana Guru, reworded his teacher's message."),
    ("At which place did Sree Narayana Guru consecrate a Shiva idol in 1888?", ["Aruvippuram", "Sivagiri", "Varkala", "Chempazhanthy"], 2, "The Aruvippuram consecration challenged caste rules on who could consecrate idols."),
    ("Sivagiri, linked with Sree Narayana Guru, is at?", ["Varkala", "Aluva", "Aruvippuram", "Kollam"], 2, "Sivagiri Mutt at Varkala is where the Guru attained samadhi."),
    ("Where was Sree Narayana Guru born?", ["Chempazhanthy", "Varkala", "Aruvippuram", "Kannur"], 3, "He was born at Chempazhanthy near Thiruvananthapuram in 1856."),
    ("Who was known as 'Kerala Gandhi'?", ["K. Kelappan", "A. K. Gopalan", "T. K. Madhavan", "K. P. Kesava Menon"], 1, "K. Kelappan led the Guruvayur Satyagraha and the salt march at Payyanur."),
    ("Where was salt satyagraha held in Kerala in 1930?", ["Payyanur", "Kozhikode", "Kochi", "Kollam"], 2, "K. Kelappan led the salt march to Payyanur."),
    ("Who led the Vaikom Satyagraha's 'Savarna Jatha' to Thiruvananthapuram?", ["Mannathu Padmanabhan", "K. Kelappan", "T. K. Madhavan", "Sree Narayana Guru"], 3, "Mannathu Padmanabhan led the upper-caste march supporting the Vaikom Satyagraha."),
    ("The Paliyam Satyagraha (1947-48) was about?", ["Right to walk on roads near the Paliyam palace", "Temple entry at Guruvayur", "Salt tax", "Land reforms"], 3, "It demanded access to roads near the Paliath Achan's residence."),
    ("Punnapra-Vayalar uprising (1946) took place in which present-day district?", ["Alappuzha", "Kannur", "Thrissur", "Kollam"], 2, "Punnapra and Vayalar are in Alappuzha district."),
    ("Kayyur riot (1941) took place in which present-day district?", ["Kasaragod", "Kannur", "Kozhikode", "Wayanad"], 3, "Kayyur is in Kasaragod district."),
    ("Who was the first President of the Kerala Pradesh Congress Committee formed in 1921?", ["K. Madhavan Nair", "K. Kelappan", "Mannathu Padmanabhan", "T. K. Madhavan"], 3, "K. Madhavan Nair was KPCC's first president."),
    ("Who wrote the sandesa kavya 'Mayura Sandesam'?", ["Kerala Varma Valiya Koil Thampuran", "Kumaran Asan", "Vallathol", "Ulloor"], 3, "Kerala Varma Valiya Koil Thampuran is called the Kerala Kalidasa."),
    ("Who were the three modern poets ('Kavithrayam') of Malayalam?", ["Kumaran Asan, Vallathol, Ulloor", "Ezhuthachan, Cherussery, Kunchan Nambiar", "Changampuzha, Edappally, Vailoppilli", "ONV, Sugathakumari, Akkitham"], 2, "Asan, Vallathol and Ulloor shaped modern Malayalam poetry."),
    ("Who wrote 'Pathummayude Aadu' and 'Balyakalasakhi'?", ["Vaikom Muhammad Basheer", "Thakazhi", "S. K. Pottekkatt", "Uroob"], 1, "Basheer, the 'Beypore Sultan', wrote both."),
    ("Which Malayalam writer is called the 'Beypore Sultan'?", ["Vaikom Muhammad Basheer", "S. K. Pottekkatt", "M. T. Vasudevan Nair", "Thakazhi"], 1, "Basheer lived at Beypore near Kozhikode."),
    ("Who wrote 'Oru Desathinte Katha', which won the Jnanpith Award?", ["S. K. Pottekkatt", "Thakazhi", "M. T. Vasudevan Nair", "O. V. Vijayan"], 2, "S. K. Pottekkatt received the Jnanpith in 1980."),
    ("Who wrote 'Khasakkinte Itihasam'?", ["O. V. Vijayan", "M. Mukundan", "Uroob", "Basheer"], 2, "O. V. Vijayan's 1969 novel is set in the village of Khasak."),
    ("Which Malayali writer won the Booker Prize (1997) for 'The God of Small Things'?", ["Arundhati Roy", "Kamala Das", "Anita Nair", "Benyamin"], 1, "Arundhati Roy grew up in Aymanam, Kottayam."),
    ("'Aadujeevitham' (Goat Days), about a migrant worker in Saudi Arabia, was written by?", ["Benyamin", "M. Mukundan", "K. R. Meera", "Basheer"], 2, "Benyamin's novel won the Kerala Sahitya Akademi Award."),
    ("Who wrote Malayalam's first travelogue, 'Varthamanappusthakam'?", ["Paremmakkal Thoma Kathanar", "Arnos Pathiri", "Hermann Gundert", "Chandu Menon"], 3, "Paremmakkal Thoma Kathanar wrote it in the 1780s."),
    ("Who compiled the first Malayalam-English dictionary (1872)?", ["Hermann Gundert", "Benjamin Bailey", "Arnos Pathiri", "Kerala Varma"], 2, "Hermann Gundert's dictionary is still a reference."),
    ("Which was the first newspaper in Malayalam (1847)?", ["Rajyasamacharam", "Deepika", "Malayala Manorama", "Mathrubhumi"], 3, "Hermann Gundert started Rajyasamacharam at Thalassery."),
    ("Which group dance is performed by women in a circle during the Thiruvathira festival?", ["Thiruvathirakali", "Kathakali", "Theyyam", "Padayani"], 2, "Thiruvathirakali is also called Kaikottikali."),
    ("Padayani, a ritual art with huge painted masks, is mainly associated with which district?", ["Pathanamthitta", "Kannur", "Thrissur", "Wayanad"], 3, "Padayani is performed in central Travancore, especially Pathanamthitta."),
    ("Kalaripayattu is a traditional form of?", ["Martial art", "Dance", "Boat race", "Mural painting"], 1, "Kalaripayattu is among the oldest martial arts still practised."),
    ("Aranmula Kannadi, with a GI tag, is a?", ["Metal mirror", "Snake boat", "Brass lamp", "Coir mat"], 2, "It is a hand-made metal-alloy mirror from Aranmula."),
    ("Kerala's Kudumbashree mission works mainly on?", ["Poverty reduction through women's groups", "Road building", "Tourism promotion", "Fishing licences"], 1, "Kudumbashree, launched in 1998, organises women's neighbourhood groups."),
]

# (question, [right, wrong, wrong, wrong], level 1 = ages 5-7, 2 = ages 8-11, topic, explanation)
KIDS = [
    ("How many legs does a spider have?", ["8", "6", "4", "10"], 1, "Animals", "Spiders have 8 legs. Insects have 6."),
    ("How many legs does an insect have?", ["6", "8", "4", "2"], 1, "Animals", "All insects have 6 legs."),
    ("Which animal is called the king of the jungle?", ["Lion", "Elephant", "Tiger", "Bear"], 1, "Animals", "The lion is often called the king of the jungle."),
    ("Which is the largest animal in the world?", ["Blue whale", "Elephant", "Giraffe", "Shark"], 1, "Animals", "The blue whale is the biggest animal ever known."),
    ("Which is the tallest animal?", ["Giraffe", "Elephant", "Camel", "Horse"], 1, "Animals", "A giraffe can be over 5 metres tall."),
    ("Which animal is known as the ship of the desert?", ["Camel", "Horse", "Elephant", "Donkey"], 1, "Animals", "Camels can walk a long way in the desert without water."),
    ("A baby cat is called a?", ["Kitten", "Puppy", "Calf", "Cub"], 1, "Animals", "A baby cat is a kitten."),
    ("A baby dog is called a?", ["Puppy", "Kitten", "Lamb", "Foal"], 1, "Animals", "A baby dog is a puppy."),
    ("A baby cow is called a?", ["Calf", "Kid", "Cub", "Chick"], 1, "Animals", "A baby cow is a calf."),
    ("Which animal gives us wool?", ["Sheep", "Cow", "Hen", "Goat"], 1, "Animals", "Sheep give us wool for warm clothes."),
    ("Which bird cannot fly?", ["Penguin", "Parrot", "Crow", "Sparrow"], 1, "Animals", "Penguins swim instead of flying."),
    ("Where does a bee live?", ["Hive", "Nest", "Den", "Burrow"], 1, "Animals", "Bees live in a hive."),
    ("Where does a lion live?", ["Den", "Hive", "Nest", "Stable"], 2, "Animals", "A lion's home is called a den."),
    ("Which animal has a trunk?", ["Elephant", "Rhino", "Hippo", "Horse"], 1, "Animals", "An elephant uses its trunk to drink and pick things up."),
    ("Frogs can live on land and in?", ["Water", "Trees only", "Sand only", "Snow only"], 1, "Animals", "Frogs are amphibians: they live on land and in water."),
    ("What is the national animal of India?", ["Tiger", "Lion", "Elephant", "Peacock"], 1, "India", "The Bengal tiger is India's national animal."),
    ("What is the national bird of India?", ["Peacock", "Parrot", "Sparrow", "Pigeon"], 1, "India", "The peacock is India's national bird."),
    ("What is the national flower of India?", ["Lotus", "Rose", "Sunflower", "Jasmine"], 1, "India", "The lotus is India's national flower."),
    ("What is the national fruit of India?", ["Mango", "Apple", "Banana", "Grapes"], 1, "India", "The mango is India's national fruit."),
    ("What is the capital of India?", ["New Delhi", "Mumbai", "Kolkata", "Chennai"], 1, "India", "New Delhi is the capital of India."),
    ("How many colours are in India's national flag?", ["3", "2", "4", "5"], 1, "India", "Saffron, white and green, with a blue wheel in the middle."),
    ("What is in the middle of India's flag?", ["Ashoka Chakra", "A star", "A lion", "A lotus"], 1, "India", "The Ashoka Chakra is a blue wheel with 24 spokes."),
    ("Who is called the Father of the Nation in India?", ["Mahatma Gandhi", "Jawaharlal Nehru", "Bhagat Singh", "B. R. Ambedkar"], 1, "India", "Mahatma Gandhi led India's freedom struggle with non-violence."),
    ("When is India's Independence Day?", ["15 August", "26 January", "2 October", "14 November"], 1, "India", "India became independent on 15 August 1947."),
    ("When is Children's Day celebrated in India?", ["14 November", "15 August", "5 September", "2 October"], 1, "India", "It is the birthday of Jawaharlal Nehru, who loved children."),
    ("When is Republic Day in India?", ["26 January", "15 August", "2 October", "1 May"], 2, "India", "India's Constitution came into force on 26 January 1950."),
    ("Which is the longest river in India?", ["Ganga", "Yamuna", "Godavari", "Narmada"], 2, "India", "The Ganga is India's longest river."),
    ("The Taj Mahal is in which city?", ["Agra", "Delhi", "Jaipur", "Mumbai"], 1, "India", "The Taj Mahal stands in Agra on the Yamuna river."),
    ("Which is the closest star to Earth?", ["The Sun", "The Moon", "Mars", "The Pole Star"], 2, "Space", "The Sun is a star, and it is the closest one to us."),
    ("Which planet do we live on?", ["Earth", "Mars", "Jupiter", "Venus"], 1, "Space", "We live on planet Earth."),
    ("Which is the biggest planet?", ["Jupiter", "Earth", "Mars", "Saturn"], 1, "Space", "Jupiter is the largest planet in our solar system."),
    ("Which planet is called the red planet?", ["Mars", "Venus", "Jupiter", "Mercury"], 1, "Space", "Mars looks red because of rusty dust."),
    ("Which planet has big rings?", ["Saturn", "Earth", "Mars", "Mercury"], 1, "Space", "Saturn's rings are made of ice and rock."),
    ("How many planets are in our solar system?", ["8", "9", "7", "10"], 1, "Space", "Mercury, Venus, Earth, Mars, Jupiter, Saturn, Uranus and Neptune."),
    ("Which planet is closest to the Sun?", ["Mercury", "Venus", "Earth", "Mars"], 2, "Space", "Mercury is the closest planet to the Sun."),
    ("What does the Moon go around?", ["Earth", "Sun", "Mars", "Jupiter"], 2, "Space", "The Moon orbits the Earth about once a month."),
    ("Who was the first Indian to go to space?", ["Rakesh Sharma", "Kalpana Chawla", "A. P. J. Abdul Kalam", "Sunita Williams"], 2, "Space", "Rakesh Sharma flew to space in 1984."),
    ("How many days are there in a week?", ["7", "5", "6", "8"], 1, "Time", "Monday to Sunday makes 7 days."),
    ("How many months are there in a year?", ["12", "10", "11", "13"], 1, "Time", "January to December makes 12 months."),
    ("How many hours are there in a day?", ["24", "12", "20", "30"], 1, "Time", "A full day has 24 hours."),
    ("How many minutes are there in an hour?", ["60", "100", "30", "24"], 1, "Time", "One hour has 60 minutes."),
    ("Which month comes after March?", ["April", "May", "February", "June"], 1, "Time", "January, February, March, April."),
    ("Which day comes after Friday?", ["Saturday", "Thursday", "Sunday", "Monday"], 1, "Time", "Friday is followed by Saturday."),
    ("How many days are there in a leap year?", ["366", "365", "364", "360"], 2, "Time", "A leap year has an extra day, 29 February."),
    ("Which month has the fewest days?", ["February", "April", "June", "November"], 2, "Time", "February has 28 days, or 29 in a leap year."),
    ("What colour do you get by mixing blue and yellow?", ["Green", "Purple", "Orange", "Brown"], 1, "Colours", "Blue and yellow make green."),
    ("What colour do you get by mixing red and yellow?", ["Orange", "Green", "Purple", "Pink"], 1, "Colours", "Red and yellow make orange."),
    ("What colour do you get by mixing red and blue?", ["Purple", "Green", "Orange", "Yellow"], 1, "Colours", "Red and blue make purple."),
    ("How many colours are in a rainbow?", ["7", "5", "6", "9"], 1, "Colours", "Violet, indigo, blue, green, yellow, orange and red."),
    ("What colour is a ripe banana?", ["Yellow", "Blue", "Red", "Purple"], 1, "Colours", "Ripe bananas are yellow."),
    ("How many sides does a triangle have?", ["3", "4", "5", "6"], 1, "Shapes", "Tri means three: a triangle has 3 sides."),
    ("How many sides does a square have?", ["4", "3", "5", "6"], 1, "Shapes", "A square has 4 equal sides."),
    ("Which shape has no corners?", ["Circle", "Square", "Triangle", "Rectangle"], 1, "Shapes", "A circle is round and has no corners."),
    ("How many sides does a hexagon have?", ["6", "5", "8", "7"], 2, "Shapes", "Hex means six."),
    ("How many sides does a pentagon have?", ["5", "6", "4", "8"], 2, "Shapes", "Penta means five."),
    ("What is the opposite of 'hot'?", ["Cold", "Warm", "Big", "Fast"], 1, "English", "Hot and cold are opposites."),
    ("What is the opposite of 'big'?", ["Small", "Tall", "Long", "Wide"], 1, "English", "Big and small are opposites."),
    ("What is the opposite of 'happy'?", ["Sad", "Glad", "Kind", "Funny"], 1, "English", "Happy and sad are opposites."),
    ("What is the opposite of 'day'?", ["Night", "Morning", "Noon", "Sun"], 1, "English", "Day and night are opposites."),
    ("Which word rhymes with 'cat'?", ["Hat", "Dog", "Cup", "Sun"], 1, "English", "Cat and hat end with the same sound."),
    ("Which word rhymes with 'ball'?", ["Tall", "Bat", "Bell", "Bowl"], 1, "English", "Ball and tall end with the same sound."),
    ("Which of these is a vowel?", ["A", "B", "C", "D"], 1, "English", "The vowels are A, E, I, O and U."),
    ("How many letters are in the English alphabet?", ["26", "24", "25", "28"], 1, "English", "A to Z makes 26 letters."),
    ("Which is the correct spelling?", ["Elephant", "Elefant", "Elephent", "Eliphant"], 2, "English", "E-L-E-P-H-A-N-T."),
    ("Which is the correct spelling?", ["Beautiful", "Beautyful", "Beutiful", "Beautifull"], 2, "English", "B-E-A-U-T-I-F-U-L."),
    ("Which is the correct spelling?", ["Friend", "Freind", "Frend", "Friand"], 2, "English", "Remember: 'i before e' in friend."),
    ("What is the plural of 'child'?", ["Children", "Childs", "Childes", "Childrens"], 2, "English", "One child, many children."),
    ("What is the plural of 'mouse'?", ["Mice", "Mouses", "Meese", "Mices"], 2, "English", "One mouse, many mice."),
    ("Which word is a naming word (noun)?", ["Table", "Run", "Quickly", "Blue"], 2, "English", "A noun names a person, place or thing."),
    ("Which word is an action word (verb)?", ["Jump", "Chair", "Happy", "Green"], 2, "English", "A verb tells us what someone does."),
    ("Which word describes something (adjective)?", ["Tall", "Sing", "Book", "Slowly"], 2, "English", "An adjective describes a noun, like a tall tree."),
    ("Choose the right word: 'She ___ to school every day.'", ["goes", "go", "going", "gone"], 2, "English", "With she, he or it we say 'goes'."),
    ("Choose the right word: 'I have ___ apple.'", ["an", "a", "two", "many"], 2, "English", "We use 'an' before a vowel sound."),
    ("What do plants need to make food?", ["Sunlight", "Darkness", "Milk", "Sand only"], 1, "Science", "Plants use sunlight, water and air to make food."),
    ("Which part of the plant is under the soil?", ["Root", "Leaf", "Flower", "Fruit"], 1, "Science", "Roots hold the plant and drink water."),
    ("What do we breathe in to stay alive?", ["Oxygen", "Smoke", "Water", "Sand"], 2, "Science", "Our body needs oxygen from the air."),
    ("Water turns into ice when it is very?", ["Cold", "Hot", "Windy", "Dark"], 1, "Science", "Water freezes into ice at 0 degrees Celsius."),
    ("Which body part do we use to see?", ["Eyes", "Ears", "Nose", "Hands"], 1, "Science", "We see with our eyes."),
    ("Which body part do we use to hear?", ["Ears", "Eyes", "Tongue", "Feet"], 1, "Science", "We hear with our ears."),
    ("How many bones does an adult human have?", ["206", "106", "306", "26"], 2, "Science", "An adult skeleton has 206 bones."),
    ("Which organ pumps blood around the body?", ["Heart", "Brain", "Lungs", "Stomach"], 2, "Science", "The heart pumps blood all day and night."),
    ("Which organ helps us breathe?", ["Lungs", "Heart", "Liver", "Kidneys"], 2, "Science", "Our lungs take in air."),
    ("What gives us light during the day?", ["The Sun", "The Moon", "Stars", "Clouds"], 1, "Science", "Daylight comes from the Sun."),
    ("Rain falls from?", ["Clouds", "Trees", "Mountains", "Rivers"], 1, "Science", "Clouds are made of tiny water drops that fall as rain."),
    ("A magnet pulls things made of?", ["Iron", "Wood", "Plastic", "Paper"], 2, "Science", "Magnets attract iron and steel."),
    ("What is the boiling point of water?", ["100 °C", "50 °C", "0 °C", "200 °C"], 2, "Science", "Water boils at 100 degrees Celsius at sea level."),
    ("Which of these is a fruit?", ["Apple", "Carrot", "Potato", "Onion"], 1, "Food", "An apple is a fruit; the others are vegetables."),
    ("Which of these is a vegetable?", ["Carrot", "Mango", "Banana", "Grapes"], 1, "Food", "A carrot is a vegetable."),
    ("Milk gives us which nutrient for strong bones?", ["Calcium", "Sugar", "Salt", "Oil"], 2, "Food", "Calcium in milk helps bones and teeth."),
    ("Which food is a good source of protein?", ["Dal (lentils)", "Sugar", "Chips", "Cold drink"], 2, "Food", "Dal, eggs and beans give us protein."),
    ("Which is the hottest season in India?", ["Summer", "Winter", "Monsoon", "Spring"], 1, "Nature", "Summer is the hottest season."),
    ("In which season does it rain the most in India?", ["Monsoon", "Summer", "Winter", "Spring"], 1, "Nature", "The monsoon brings heavy rain."),
    ("Which is the largest ocean?", ["Pacific Ocean", "Indian Ocean", "Atlantic Ocean", "Arctic Ocean"], 2, "Nature", "The Pacific is the biggest ocean on Earth."),
    ("Which is the highest mountain in the world?", ["Mount Everest", "K2", "Kanchenjunga", "Mount Kilimanjaro"], 2, "Nature", "Mount Everest is about 8,849 metres tall."),
    ("Which is the largest desert in India?", ["Thar Desert", "Sahara Desert", "Gobi Desert", "Kalahari Desert"], 2, "Nature", "The Thar Desert is in Rajasthan."),
    ("How many continents are there?", ["7", "5", "6", "8"], 2, "Nature", "Asia, Africa, North America, South America, Antarctica, Europe and Australia."),
    ("Which continent do we live on in India?", ["Asia", "Africa", "Europe", "Australia"], 1, "Nature", "India is in Asia."),
    ("Who invented the light bulb (made a practical one)?", ["Thomas Edison", "Isaac Newton", "Albert Einstein", "Alexander Graham Bell"], 2, "People", "Thomas Edison made a long-lasting light bulb in 1879."),
    ("Who invented the telephone?", ["Alexander Graham Bell", "Thomas Edison", "James Watt", "Wright brothers"], 2, "People", "Alexander Graham Bell patented the telephone in 1876."),
    ("Who were the first to fly an aeroplane?", ["Wright brothers", "Newton and Einstein", "Edison brothers", "Bell sisters"], 2, "People", "Orville and Wilbur Wright flew in 1903."),
    ("Who is known as the 'Missile Man of India'?", ["A. P. J. Abdul Kalam", "C. V. Raman", "Homi Bhabha", "Vikram Sarabhai"], 2, "People", "Dr Kalam led India's missile programme and became President."),
    ("Which sport is played with a bat and a ball and has 11 players each side?", ["Cricket", "Football", "Hockey", "Tennis"], 1, "Sports", "Cricket teams have 11 players."),
    ("In which sport do you score a goal by kicking a ball into a net?", ["Football", "Cricket", "Badminton", "Chess"], 1, "Sports", "Footballers kick the ball into the goal."),
    ("Which game is played on a board with 64 squares?", ["Chess", "Ludo", "Carrom", "Snakes and ladders"], 2, "Sports", "A chessboard has 8 rows of 8 squares."),
    ("What is the national game of India often said to be?", ["Hockey", "Cricket", "Kabaddi", "Football"], 2, "Sports", "Hockey is commonly called India's national game, though none is officially named."),
    ("How many players are on a football team on the field?", ["11", "9", "7", "15"], 2, "Sports", "Each team has 11 players on the field."),
    ("Which is a safe thing to do before crossing a road?", ["Look left and right", "Run fast without looking", "Close your eyes", "Play on the road"], 1, "Safety", "Always stop and look both ways first."),
    ("What does a red traffic light mean?", ["Stop", "Go", "Go faster", "Turn around"], 1, "Safety", "Red means stop; green means go."),
    ("What does a green traffic light mean?", ["Go", "Stop", "Wait forever", "Honk"], 1, "Safety", "Green means it is safe to go."),
    ("If a stranger online asks for your address, you should?", ["Not tell them and tell a parent", "Tell them", "Send a photo", "Meet them"], 1, "Safety", "Never share personal details online. Tell a grown-up."),
    ("Which number is the biggest?", ["99", "89", "98", "79"], 1, "Numbers", "99 is the largest of these."),
    ("Which number comes just after 49?", ["50", "48", "40", "59"], 1, "Numbers", "49 + 1 = 50."),
    ("How many tens are there in 70?", ["7", "70", "10", "17"], 1, "Numbers", "70 is 7 tens."),
    ("Which number is even?", ["8", "7", "9", "5"], 1, "Numbers", "Even numbers can be split into two equal groups: 8 = 4 + 4."),
    ("Which number is odd?", ["9", "4", "6", "10"], 1, "Numbers", "9 cannot be split into two equal whole groups."),
    ("Half of 20 is?", ["10", "5", "15", "40"], 1, "Numbers", "20 ÷ 2 = 10."),
    ("How many paise make one rupee?", ["100", "10", "50", "1000"], 2, "Numbers", "1 rupee = 100 paise."),
    ("What is the Roman numeral for 10?", ["X", "V", "L", "I"], 2, "Numbers", "I = 1, V = 5, X = 10."),
    ("How many centimetres are in 1 metre?", ["100", "10", "1000", "50"], 2, "Numbers", "1 metre = 100 centimetres."),
    ("How many grams are in 1 kilogram?", ["1000", "100", "10", "500"], 2, "Numbers", "1 kilogram = 1000 grams."),
]


def main():
    states_path = os.path.join(ROOT, "assets", "q", "states.json")
    with open(states_path, encoding="utf-8") as f:
        states = json.load(f)
    have = {q["id"] for q in states}
    seen_q = {q["q"].strip().lower() for q in states if q["s"] == "kl"}
    next_n = 1 + max(int(q["id"].split(":")[-1]) for q in states if q["s"] == "kl")
    added = 0
    for q, opts, d, e in KERALA:
        q = q.strip()
        if q.lower() in seen_q:
            continue
        qid = f"state:kl:{next_n}"
        if qid in have:
            next_n += 1
            continue
        states.append({"id": qid, "s": "kl", "q": q, "o": opts, "a": 0, "d": d, "t": "Kerala", "e": e})
        seen_q.add(q.lower())
        next_n += 1
        added += 1
    with open(states_path, "w", encoding="utf-8") as f:
        json.dump(states, f, ensure_ascii=False, indent=1)

    kids_path = os.path.join(ROOT, "assets", "q", "kids.json")
    kids = []
    if os.path.exists(kids_path):
        with open(kids_path, encoding="utf-8") as f:
            kids = json.load(f)
    have_k = {q["id"] for q in kids}
    for i, (q, opts, d, t, e) in enumerate(KIDS):
        qid = f"kids:{i}"
        if qid in have_k:
            continue
        assert len(opts) == 4 and len(set(opts)) == 4, q
        kids.append({"id": qid, "q": q, "o": opts, "a": 0, "d": d, "t": t, "e": e})
    with open(kids_path, "w", encoding="utf-8") as f:
        json.dump(kids, f, ensure_ascii=False, indent=1)
    print(f"kerala +{added} (total {sum(1 for q in states if q['s']=='kl')}), kids {len(kids)}")


if __name__ == "__main__":
    main()
