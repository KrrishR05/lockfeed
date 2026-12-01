"""State PSC question bank: 10 well-established facts per state (history, geography, culture, institutions).

    python tools/make_states.py   -> assets/q/states.json

Each entry: (question, correct, [3 wrong options], explanation, difficulty 1-3). Keep to stable facts only
(no "largest district", no office holders that change, no recently renamed or disputed items).
"""
import json
import os

S = {
    'kl': ('Kerala', [
        ('What is the capital of Kerala?', 'Thiruvananthapuram', ['Kochi', 'Kozhikode', 'Thrissur'], 'Thiruvananthapuram is the capital; Kochi is the main port city.', 1),
        ('On which date was the state of Kerala formed?', '1 November 1956', ['15 August 1947', '26 January 1950', '1 May 1960'], 'Kerala was formed under the States Reorganisation Act on 1 November 1956 (Kerala Piravi).', 1),
        ('Which classical dance-drama of Kerala is known for elaborate face make-up and costumes?', 'Kathakali', ['Bharatanatyam', 'Odissi', 'Manipuri'], 'Kathakali tells epic stories with green-painted faces and huge skirts.', 1),
        ('Which is the longest river in Kerala?', 'Periyar', ['Bharathapuzha', 'Pamba', 'Chaliyar'], 'The Periyar is the longest river in Kerala and feeds the Idukki reservoir.', 2),
        ('Which festival is the harvest festival of Kerala, celebrated with pookalam and a grand feast?', 'Onam', ['Pongal', 'Bihu', 'Baisakhi'], 'Onam marks the homecoming of King Mahabali.', 1),
        ('Anamudi, the highest peak in South India, lies in which mountain range?', 'Western Ghats', ['Eastern Ghats', 'Nilgiri Hills only', 'Aravalli'], 'Anamudi (2,695 m) is in the Anaimalai hills of the Western Ghats in Idukki.', 2),
        ('Silent Valley National Park is located in which district of Kerala?', 'Palakkad', ['Wayanad', 'Idukki', 'Kollam'], 'Silent Valley protects tropical evergreen forest in Palakkad district.', 2),
        ('The famous Nehru Trophy snake boat race is held on which lake?', 'Punnamada Lake', ['Ashtamudi Lake', 'Sasthamkotta Lake', 'Pookode Lake'], 'It is held every August on Punnamada Lake near Alappuzha.', 2),
        ('Who was the first Chief Minister of Kerala?', 'E. M. S. Namboodiripad', ['Pattom Thanu Pillai', 'C. Achutha Menon', 'K. Karunakaran'], 'His 1957 government was one of the first elected communist governments in the world.', 2),
        ('Which is the largest lake in Kerala?', 'Vembanad Lake', ['Ashtamudi Lake', 'Periyar Lake', 'Sasthamkotta Lake'], 'Vembanad stretches across Alappuzha, Kottayam and Ernakulam.', 1),
    ]),
    'tn': ('Tamil Nadu', [
        ('What is the capital of Tamil Nadu?', 'Chennai', ['Madurai', 'Coimbatore', 'Tiruchirappalli'], 'Chennai, formerly Madras, is the capital.', 1),
        ('Which classical dance originated in Tamil Nadu?', 'Bharatanatyam', ['Kuchipudi', 'Kathakali', 'Kathak'], 'Bharatanatyam grew from the temple dance traditions of Tamil Nadu.', 1),
        ('Which harvest festival of Tamil Nadu is celebrated in mid-January?', 'Pongal', ['Onam', 'Ugadi', 'Bihu'], 'Pongal is named after the sweet rice dish boiled on the day.', 1),
        ('The Mettur Dam is built across which river?', 'Kaveri', ['Vaigai', 'Thamirabarani', 'Palar'], 'Mettur Dam on the Kaveri is one of the oldest large dams in India (1934).', 2),
        ('The Brihadisvara Temple, built by Rajaraja Chola I, is in which city?', 'Thanjavur', ['Madurai', 'Kanchipuram', 'Chidambaram'], 'It is part of the UNESCO "Great Living Chola Temples".', 1),
        ('Which dynasty built the Shore Temple at Mamallapuram?', 'Pallavas', ['Cholas', 'Pandyas', 'Cheras'], 'The Shore Temple was built under the Pallava king Narasimhavarman II.', 2),
        ('Madras State was renamed Tamil Nadu in which year?', '1969', ['1956', '1960', '1972'], 'The renaming took effect on 14 January 1969 under C. N. Annadurai.', 2),
        ('The UNESCO-listed Nilgiri Mountain Railway climbs to which hill station?', 'Udhagamandalam (Ooty)', ['Kodaikanal', 'Yercaud', 'Munnar'], 'It runs from Mettupalayam to Ooty and is part of the Mountain Railways of India site.', 2),
        ('Which is the southernmost point of mainland India?', 'Kanyakumari', ['Rameswaram', 'Thoothukudi', 'Nagapattinam'], 'Kanyakumari is where the Arabian Sea, Indian Ocean and Bay of Bengal meet.', 1),
        ('Mudumalai Tiger Reserve is located in which district of Tamil Nadu?', 'Nilgiris', ['Dindigul', 'Theni', 'Salem'], 'Mudumalai is part of the Nilgiri Biosphere Reserve.', 2),
    ]),
    'ka': ('Karnataka', [
        ('What is the capital of Karnataka?', 'Bengaluru', ['Mysuru', 'Hubballi', 'Mangaluru'], 'Bengaluru is the capital and the IT hub of India.', 1),
        ('In which year was Mysore State renamed Karnataka?', '1973', ['1956', '1960', '1981'], 'The state was renamed Karnataka on 1 November 1973.', 2),
        ('Hampi was the capital of which empire?', 'Vijayanagara Empire', ['Chalukya Empire', 'Hoysala Empire', 'Bahmani Sultanate'], 'Hampi is a UNESCO World Heritage Site on the Tungabhadra.', 1),
        ('Jog Falls is formed by which river?', 'Sharavathi', ['Kaveri', 'Krishna', 'Tungabhadra'], 'The Sharavathi plunges in four streams: Raja, Rani, Roarer and Rocket.', 2),
        ('Which traditional theatre form of coastal Karnataka combines dance, music and dialogue?', 'Yakshagana', ['Kathakali', 'Tamasha', 'Jatra'], 'Yakshagana is performed through the night, often on epic themes.', 1),
        ('The Gol Gumbaz, with its famous whispering gallery, is in which city?', 'Vijayapura (Bijapur)', ['Bidar', 'Kalaburagi', 'Hampi'], 'It is the mausoleum of Mohammed Adil Shah.', 2),
        ('Srirangapatna was the capital of which ruler?', 'Tipu Sultan', ['Krishnadevaraya', 'Pulakeshin II', 'Rani Chennamma'], 'Tipu Sultan died defending Srirangapatna in 1799.', 2),
        ('Which festival in Mysuru is famous for its procession of decorated elephants?', 'Dasara', ['Ugadi', 'Makar Sankranti', 'Hampi Utsav'], 'Mysuru Dasara is the state festival of Karnataka.', 1),
        ('Who led an early revolt against the British East India Company from Kittur in 1824?', 'Rani Chennamma', ['Rani Abbakka', 'Onake Obavva', 'Rani Lakshmibai'], 'Kittur Rani Chennamma is one of the earliest women rulers to fight the Company.', 2),
        ('Bandipur National Park is part of which biosphere reserve?', 'Nilgiri Biosphere Reserve', ['Western Ghats Biosphere Reserve', 'Agasthyamala Biosphere Reserve', 'Gulf of Mannar Biosphere Reserve'], 'Bandipur, Nagarhole, Mudumalai and Wayanad together form a large tiger landscape.', 3),
    ]),
    'ap': ('Andhra Pradesh', [
        ('Andhra State, the first state formed on a linguistic basis, was created in which year?', '1953', ['1947', '1956', '1960'], 'It was formed on 1 October 1953.', 2),
        ('Whose fast unto death led to the creation of Andhra State?', 'Potti Sriramulu', ['Tanguturi Prakasam', 'N. G. Ranga', 'Alluri Sitarama Raju'], 'Potti Sriramulu died after a 58-day fast in December 1952.', 2),
        ('Which classical dance is named after a village in Andhra Pradesh?', 'Kuchipudi', ['Odissi', 'Mohiniyattam', 'Sattriya'], 'Kuchipudi is a village in Krishna district.', 1),
        ('The Venkateswara Temple of Tirumala is near which town?', 'Tirupati', ['Srikalahasti', 'Nellore', 'Kurnool'], 'It is one of the most visited temples in the world.', 1),
        ('Which is the largest city of Andhra Pradesh?', 'Visakhapatnam', ['Vijayawada', 'Guntur', 'Tirupati'], 'Visakhapatnam is a major port and the headquarters of the Eastern Naval Command.', 1),
        ('The Srisailam Dam is built across which river?', 'Krishna', ['Godavari', 'Penna', 'Tungabhadra'], 'Srisailam is on the Krishna in the Nallamala hills.', 2),
        ('The Polavaram project is being built on which river?', 'Godavari', ['Krishna', 'Penna', 'Vamsadhara'], 'Polavaram is a multipurpose project on the Godavari.', 2),
        ("ISRO's Satish Dhawan Space Centre is on which island in Andhra Pradesh?", 'Sriharikota', ['Diviseema', 'Hope Island', 'Pulicat Island'], 'Sriharikota lies between Pulicat Lake and the Bay of Bengal.', 1),
        ('Kolleru Lake, a large freshwater lake, lies between the deltas of which two rivers?', 'Godavari and Krishna', ['Krishna and Penna', 'Godavari and Mahanadi', 'Penna and Kaveri'], 'Kolleru is an important wetland for migratory birds.', 2),
        ('Araku Valley, famous for its coffee, lies in which hill range?', 'Eastern Ghats', ['Western Ghats', 'Nallamala only', 'Satpura'], 'Araku Valley is a hill station near Visakhapatnam in the Eastern Ghats.', 2),
    ]),
    'tg': ('Telangana', [
        ('On which date was Telangana formed as a separate state?', '2 June 2014', ['1 November 1956', '15 November 2000', '1 June 2014'], 'Telangana became the 29th state of India on 2 June 2014.', 1),
        ('What is the capital of Telangana?', 'Hyderabad', ['Warangal', 'Karimnagar', 'Nizamabad'], 'Hyderabad served as a shared capital with Andhra Pradesh for a period after 2014.', 1),
        ('Who built the Charminar in 1591?', 'Muhammad Quli Qutb Shah', ['Ibrahim Qutb Shah', 'Asaf Jah I', 'Aurangzeb'], 'The Charminar was built by the fifth Qutb Shahi sultan.', 2),
        ('Bathukamma, a flower festival celebrated by women, belongs to which state?', 'Telangana', ['Karnataka', 'Odisha', 'Assam'], 'Bathukamma is the state festival of Telangana.', 1),
        ('The UNESCO-listed Ramappa Temple was built under which dynasty?', 'Kakatiyas', ['Cholas', 'Qutb Shahis', 'Chalukyas of Badami'], 'It is also called the Rudreswara Temple and was inscribed in 2021.', 2),
        ('Which city was the capital of the Kakatiya dynasty?', 'Warangal', ['Hyderabad', 'Khammam', 'Adilabad'], 'Warangal (Orugallu) has the famous Kakatiya Kala Thoranam.', 2),
        ('Which fort near Hyderabad was famous for its diamond trade?', 'Golconda Fort', ['Bhongir Fort', 'Medak Fort', 'Warangal Fort'], 'Golconda was the capital of the Qutb Shahi kingdom.', 1),
        ('Who was the first Chief Minister of Telangana?', 'K. Chandrashekar Rao', ['N. Chandrababu Naidu', 'Revanth Reddy', 'Y. S. Rajasekhara Reddy'], 'KCR led the Telangana statehood movement.', 1),
        ('Which lake in Hyderabad has a monolithic statue of the Buddha?', 'Hussain Sagar', ['Osman Sagar', 'Himayat Sagar', 'Durgam Cheruvu'], 'Hussain Sagar connects Hyderabad and Secunderabad.', 1),
        ('The Sammakka Saralamma Jatara, one of the largest tribal festivals in Asia, is held at which place?', 'Medaram', ['Bhadrachalam', 'Basar', 'Yadagirigutta'], 'It is held every two years in Mulugu district.', 3),
    ]),
    'mh': ('Maharashtra', [
        ('On which date was the state of Maharashtra formed?', '1 May 1960', ['1 November 1956', '15 August 1947', '26 January 1950'], '1 May is celebrated as Maharashtra Day.', 1),
        ('Which city is the second capital of Maharashtra, where the winter session is held?', 'Nagpur', ['Pune', 'Nashik', 'Chhatrapati Sambhajinagar'], 'The legislature holds its winter session in Nagpur.', 1),
        ('Which is the highest peak in Maharashtra?', 'Kalsubai', ['Mahabaleshwar', 'Salher', 'Torna'], 'Kalsubai (1,646 m) is in the Sahyadri range.', 2),
        ('Lavani, performed to the beat of the dholki, is a folk form of which state?', 'Maharashtra', ['Gujarat', 'Rajasthan', 'Goa'], 'Lavani is known for its powerful rhythm.', 1),
        ('In which year was Chhatrapati Shivaji Maharaj crowned at Raigad?', '1674', ['1659', '1680', '1707'], 'The coronation took place at Raigad Fort in June 1674.', 2),
        ('The Godavari river rises near which place in Maharashtra?', 'Trimbakeshwar', ['Mahabaleshwar', 'Bhimashankar', 'Kalsubai'], 'It rises at Brahmagiri near Trimbakeshwar in Nashik district.', 2),
        ('Tadoba-Andhari Tiger Reserve is in which district?', 'Chandrapur', ['Gondia', 'Amravati', 'Nandurbar'], 'It is the oldest and largest national park in Maharashtra.', 2),
        ('Lonar Lake, formed by a meteorite impact, is in which district?', 'Buldhana', ['Akola', 'Jalna', 'Washim'], 'Lonar is a saline soda lake in a basalt crater.', 2),
        ('The Ajanta and Ellora caves are near which city?', 'Chhatrapati Sambhajinagar (Aurangabad)', ['Nashik', 'Pune', 'Kolhapur'], 'Both are UNESCO World Heritage Sites.', 1),
        ('Which river is called the "Dakshin Ganga"?', 'Godavari', ['Krishna', 'Bhima', 'Tapi'], 'The Godavari is the longest river of peninsular India.', 1),
    ]),
    'gj': ('Gujarat', [
        ('What is the capital of Gujarat?', 'Gandhinagar', ['Ahmedabad', 'Surat', 'Vadodara'], 'Gandhinagar is a planned city named after Mahatma Gandhi.', 1),
        ('Gir National Park is the last home of which animal in the wild?', 'Asiatic lion', ['One-horned rhinoceros', 'Bengal tiger', 'Snow leopard'], 'Gir in Saurashtra protects the Asiatic lion.', 1),
        ('The Statue of Unity depicts which leader?', 'Sardar Vallabhbhai Patel', ['Mahatma Gandhi', 'B. R. Ambedkar', 'Subhas Chandra Bose'], 'At 182 m it is the tallest statue in the world, near Kevadia on the Narmada.', 1),
        ('Which folk dance is performed during Navratri in Gujarat?', 'Garba', ['Bhangra', 'Lavani', 'Ghoomar'], 'Garba is danced in circles around a lamp or image of the goddess.', 1),
        ('The Rann Utsav is held in which region of Gujarat?', 'Kutch', ['Saurashtra', 'Dang', 'Panchmahal'], 'It is held on the white salt desert of the Great Rann of Kutch.', 1),
        ('Rani ki Vav, a UNESCO-listed stepwell, is in which town?', 'Patan', ['Junagadh', 'Modhera', 'Dholavira'], 'It was built in memory of King Bhimdev I in the 11th century.', 2),
        ('Dholavira, a UNESCO-listed Harappan city, is located in which district?', 'Kutch', ['Ahmedabad', 'Rajkot', 'Bhavnagar'], 'Dholavira is on Khadir Bet island in the Rann of Kutch.', 2),
        ('Which Indian state has the longest coastline?', 'Gujarat', ['Andhra Pradesh', 'Tamil Nadu', 'Maharashtra'], 'Gujarat has the longest coastline of all Indian states.', 1),
        ('Gandhi\'s Salt March of 1930 ended at which coastal village in Gujarat?', 'Dandi', ['Porbandar', 'Sabarmati', 'Navsari'], 'Gandhi walked from Sabarmati Ashram to Dandi and made salt on 6 April 1930.', 1),
        ('On which date was Gujarat formed as a separate state?', '1 May 1960', ['1 November 1956', '26 January 1950', '15 August 1947'], 'Bombay State was split into Gujarat and Maharashtra.', 1),
    ]),
    'rj': ('Rajasthan', [
        ('Which is the largest state of India by area?', 'Rajasthan', ['Madhya Pradesh', 'Maharashtra', 'Uttar Pradesh'], 'Rajasthan covers about 10.4% of India\'s area.', 1),
        ('What is the capital of Rajasthan?', 'Jaipur', ['Jodhpur', 'Udaipur', 'Ajmer'], 'Jaipur is known as the Pink City.', 1),
        ('Guru Shikhar, the highest peak of the Aravalli range, is near which hill station?', 'Mount Abu', ['Kumbhalgarh', 'Ranakpur', 'Pushkar'], 'Guru Shikhar rises to 1,722 m.', 2),
        ('Ranthambore National Park, famous for tigers, is in which district?', 'Sawai Madhopur', ['Alwar', 'Bundi', 'Kota'], 'Ranthambore Fort stands inside the park.', 2),
        ('The famous Pushkar camel fair is held in which district?', 'Ajmer', ['Bikaner', 'Jaisalmer', 'Barmer'], 'Pushkar is a holy town near Ajmer.', 1),
        ('Which folk dance of Rajasthan is on the UNESCO intangible heritage list?', 'Kalbelia', ['Ghoomar', 'Garba', 'Chhau'], 'Kalbelia is performed by the snake-charmer community of the same name.', 2),
        ('The Dilwara temples, famous for marble carving, belong to which religion?', 'Jainism', ['Buddhism', 'Sikhism', 'Vaishnavism'], 'They are at Mount Abu and date from the 11th to 13th centuries.', 1),
        ('The Indira Gandhi Canal starts from which barrage?', 'Harike Barrage', ['Bhakra Barrage', 'Farakka Barrage', 'Kota Barrage'], 'Harike is at the meeting of the Sutlej and Beas in Punjab.', 3),
        ('Keoladeo National Park, a UNESCO site for birds, is in which city?', 'Bharatpur', ['Udaipur', 'Jaisalmer', 'Sikar'], 'It was formerly a duck-hunting reserve of the Bharatpur rulers.', 1),
        ('Where is the headquarters of the Rajasthan Public Service Commission?', 'Ajmer', ['Jaipur', 'Jodhpur', 'Bikaner'], 'The RPSC is based in Ajmer.', 2),
    ]),
    'up': ('Uttar Pradesh', [
        ('What is the capital of Uttar Pradesh?', 'Lucknow', ['Prayagraj', 'Kanpur', 'Varanasi'], 'Lucknow is known for its Awadhi culture and cuisine.', 1),
        ('The Triveni Sangam at Prayagraj is the meeting point of which rivers?', 'Ganga, Yamuna and Saraswati', ['Ganga, Gomti and Yamuna', 'Ganga, Ghaghara and Son', 'Yamuna, Chambal and Betwa'], 'The Saraswati is believed to flow underground.', 1),
        ('At which place near Varanasi did the Buddha give his first sermon?', 'Sarnath', ['Kushinagar', 'Shravasti', 'Kapilavastu'], 'The Dhamek Stupa marks the spot.', 1),
        ('Who built Fatehpur Sikri?', 'Akbar', ['Shah Jahan', 'Babur', 'Humayun'], 'Akbar built it as his capital in the 1570s.', 1),
        ('Who was the first Chief Minister of Uttar Pradesh?', 'Govind Ballabh Pant', ['Sampurnanand', 'Sucheta Kripalani', 'C. B. Gupta'], 'Pant later became Union Home Minister.', 2),
        ('Dudhwa National Park is located in which district?', 'Lakhimpur Kheri', ['Bahraich', 'Pilibhit', 'Sonbhadra'], 'Dudhwa is on the India-Nepal border.', 2),
        ('Which classical dance has a famous gharana named after Lucknow?', 'Kathak', ['Odissi', 'Kuchipudi', 'Manipuri'], 'The Lucknow gharana of Kathak grew in the Awadh court.', 1),
        ('Where is the headquarters of the Uttar Pradesh Public Service Commission?', 'Prayagraj', ['Lucknow', 'Kanpur', 'Agra'], 'The UPPSC is based in Prayagraj.', 2),
        ('Kushinagar, where the Buddha attained mahaparinirvana, is in which state?', 'Uttar Pradesh', ['Bihar', 'Madhya Pradesh', 'Odisha'], 'Kushinagar is in eastern Uttar Pradesh.', 2),
        ('Which city in Uttar Pradesh is known as the "City of Nawabs"?', 'Lucknow', ['Agra', 'Rampur', 'Meerut'], 'Lucknow was the capital of the Nawabs of Awadh.', 1),
    ]),
    'br': ('Bihar', [
        ('At which place in Bihar did the Buddha attain enlightenment?', 'Bodh Gaya', ['Rajgir', 'Vaishali', 'Nalanda'], 'The Mahabodhi Temple is a UNESCO World Heritage Site.', 1),
        ('The ancient city of Pataliputra is today known as?', 'Patna', ['Gaya', 'Bhagalpur', 'Muzaffarpur'], 'Pataliputra was the capital of the Mauryas and Guptas.', 1),
        ('Chhath Puja is dedicated to which deity?', 'The Sun god (Surya)', ['Lord Shiva', 'Goddess Durga', 'Lord Vishnu'], 'Devotees offer prayers to the setting and rising sun.', 1),
        ('Madhubani painting comes from which region of Bihar?', 'Mithila', ['Magadh', 'Bhojpur', 'Anga'], 'It is also called Mithila painting.', 1),
        ('In which year did Gandhi lead the Champaran Satyagraha?', '1917', ['1915', '1919', '1920'], 'It was his first satyagraha in India, for indigo farmers.', 1),
        ('Valmiki Tiger Reserve is in which district of Bihar?', 'West Champaran', ['Kaimur', 'Gaya', 'Purnia'], 'It is the only tiger reserve in Bihar.', 2),
        ('Lord Mahavira was born near which ancient city?', 'Vaishali', ['Rajgir', 'Pawapuri', 'Champa'], 'He was born at Kundagrama near Vaishali.', 2),
        ('Bihar Day is celebrated on which date?', '22 March', ['1 April', '1 May', '15 November'], 'Bihar was carved out of the Bengal Presidency on 22 March 1912.', 2),
        ('Nalanda, a UNESCO-listed ancient university, was a centre of which learning?', 'Buddhist learning', ['Jain learning only', 'Vedic rituals only', 'Islamic theology'], 'Nalanda Mahavihara flourished from the 5th to 12th centuries.', 1),
        ('Where is the headquarters of the Bihar Public Service Commission?', 'Patna', ['Gaya', 'Muzaffarpur', 'Darbhanga'], 'The BPSC is based in Patna.', 1),
    ]),
    'wb': ('West Bengal', [
        ('What is the capital of West Bengal?', 'Kolkata', ['Siliguri', 'Howrah', 'Durgapur'], 'Kolkata was the capital of British India until 1911.', 1),
        ('The Sundarbans, the largest mangrove forest in the world, are famous for which animal?', 'Royal Bengal tiger', ['Asiatic lion', 'One-horned rhinoceros', 'Snow leopard'], 'The Sundarbans lie in the Ganga-Brahmaputra delta.', 1),
        ('Which festival of West Bengal is on the UNESCO intangible heritage list?', 'Durga Puja in Kolkata', ['Poila Baishakh', 'Rath Yatra', 'Kali Puja'], 'It was inscribed in 2021.', 1),
        ('Visva-Bharati at Santiniketan was founded by?', 'Rabindranath Tagore', ['Ishwar Chandra Vidyasagar', 'Swami Vivekananda', 'Raja Ram Mohan Roy'], 'Santiniketan is a UNESCO World Heritage Site.', 1),
        ('Which is the highest peak in West Bengal?', 'Sandakphu', ['Tiger Hill', 'Phalut', 'Kanchenjunga'], 'Sandakphu (3,636 m) is on the Singalila Ridge.', 2),
        ('The Farakka Barrage is built on which river?', 'Ganga', ['Damodar', 'Teesta', 'Subarnarekha'], 'It diverts water into the Hooghly to keep Kolkata port navigable.', 2),
        ('The Howrah Bridge spans which river?', 'Hooghly', ['Damodar', 'Teesta', 'Rupnarayan'], 'It connects Howrah and Kolkata.', 1),
        ('Which UNESCO-listed railway runs in West Bengal?', 'Darjeeling Himalayan Railway', ['Kalka-Shimla Railway', 'Nilgiri Mountain Railway', 'Matheran Hill Railway'], 'Its "Toy Train" runs from New Jalpaiguri to Darjeeling.', 1),
        ('Baul is a tradition of which kind of art from Bengal?', 'Mystic folk song', ['Puppetry', 'Mask dance', 'Scroll painting'], 'Bauls are wandering minstrels.', 2),
        ('The Damodar river was once called the "Sorrow of Bengal" because of?', 'Frequent floods', ['Droughts', 'Pollution', 'Shifting deltas only'], 'The Damodar Valley Corporation was set up to control its floods.', 2),
    ]),
    'mp': ('Madhya Pradesh', [
        ('What is the capital of Madhya Pradesh?', 'Bhopal', ['Indore', 'Gwalior', 'Jabalpur'], 'Bhopal is known as the City of Lakes.', 1),
        ('The Khajuraho temples were built by which dynasty?', 'Chandelas', ['Paramaras', 'Pratiharas', 'Kalachuris'], 'They are UNESCO-listed and date from about 950 to 1050 CE.', 2),
        ('The Great Stupa at Sanchi was originally commissioned by?', 'Ashoka', ['Kanishka', 'Harsha', 'Samudragupta'], 'It was built in the 3rd century BCE.', 1),
        ('The Narmada river rises at which place?', 'Amarkantak', ['Pachmarhi', 'Mhow', 'Omkareshwar'], 'Amarkantak is on the Maikal hills.', 1),
        ('The Bhimbetka rock shelters, a UNESCO site, are known for?', 'Prehistoric rock paintings', ['Buddhist stupas', 'Mughal gardens', 'Step wells'], 'Some paintings are over 10,000 years old.', 1),
        ('Which national park in Madhya Pradesh is often linked to The Jungle Book?', 'Kanha National Park', ['Panna National Park', 'Satpura National Park', 'Bandhavgarh National Park'], 'Kanha is known for the barasingha (swamp deer).', 2),
        ('Which is the highest peak in Madhya Pradesh?', 'Dhupgarh', ['Amarkantak', 'Guru Shikhar', 'Mahendragiri'], 'Dhupgarh is near Pachmarhi in the Satpura range.', 2),
        ('The tomb of the musician Tansen is in which city?', 'Gwalior', ['Ujjain', 'Mandu', 'Orchha'], 'A music festival is held there in his memory.', 2),
        ('The Kumbh Mela in Madhya Pradesh is held at Ujjain on the banks of which river?', 'Shipra', ['Narmada', 'Chambal', 'Betwa'], 'Ujjain is one of the four Kumbh Mela sites.', 2),
        ('Where is the headquarters of the Madhya Pradesh Public Service Commission?', 'Indore', ['Bhopal', 'Jabalpur', 'Gwalior'], 'The MPPSC is based in Indore.', 2),
    ]),
    'od': ('Odisha', [
        ('What is the capital of Odisha?', 'Bhubaneswar', ['Cuttack', 'Puri', 'Sambalpur'], 'Bhubaneswar is called the Temple City of India.', 1),
        ('The Konark Sun Temple was built by which king?', 'Narasimhadeva I', ['Anantavarman Chodaganga', 'Kharavela', 'Kapilendra Deva'], 'He was a ruler of the Eastern Ganga dynasty in the 13th century.', 2),
        ('The Rath Yatra of Lord Jagannath is held in which city?', 'Puri', ['Konark', 'Cuttack', 'Berhampur'], 'Huge chariots are pulled through the streets of Puri.', 1),
        ('Which classical dance comes from Odisha?', 'Odissi', ['Kathak', 'Kuchipudi', 'Sattriya'], 'Odissi is known for its tribhangi posture.', 1),
        ('Chilika Lake is the largest lake of which type in India?', 'Brackish water lagoon', ['Freshwater lake', 'Crater lake', 'Glacial lake'], 'It is famous for Irrawaddy dolphins and migratory birds.', 1),
        ('Which ruler fought the Kalinga War around 261 BCE?', 'Ashoka', ['Chandragupta Maurya', 'Bindusara', 'Kharavela'], 'The bloodshed led Ashoka to embrace Buddhism.', 1),
        ('The Hirakud Dam is built on which river?', 'Mahanadi', ['Brahmani', 'Baitarani', 'Subarnarekha'], 'Hirakud is one of the longest earthen dams in the world.', 1),
        ('Simlipal National Park is in which district?', 'Mayurbhanj', ['Koraput', 'Kandhamal', 'Ganjam'], 'Simlipal is a tiger reserve and biosphere reserve.', 2),
        ('Utkal Divas (Odisha Day) marks the formation of Odisha as a separate province in?', '1936', ['1947', '1950', '1956'], 'Odisha became a separate province on 1 April 1936.', 2),
        ('Where is the headquarters of the Odisha Public Service Commission?', 'Cuttack', ['Bhubaneswar', 'Puri', 'Sambalpur'], 'The OPSC is based in Cuttack.', 2),
    ]),
    'pb': ('Punjab', [
        ('The Golden Temple (Harmandir Sahib) is in which city?', 'Amritsar', ['Ludhiana', 'Jalandhar', 'Patiala'], 'It is the holiest gurdwara of Sikhism.', 1),
        ('In which year did the Jallianwala Bagh massacre take place?', '1919', ['1915', '1921', '1930'], 'It happened on 13 April 1919 (Baisakhi) in Amritsar.', 1),
        ('The name "Punjab" means?', 'Land of five rivers', ['Land of wheat', 'Land of saints', 'Land of the brave'], 'Panj means five and ab means water.', 1),
        ('Which energetic folk dance of Punjab is performed at harvest time?', 'Bhangra', ['Garba', 'Bihu', 'Lavani'], 'Bhangra is danced to the beat of the dhol.', 1),
        ('Which festival marks the harvest and the Sikh new year in Punjab?', 'Vaisakhi', ['Lohri', 'Hola Mohalla', 'Teeyan'], 'Vaisakhi also commemorates the founding of the Khalsa in 1699.', 1),
        ('The Harike wetland is formed at the confluence of which two rivers?', 'Beas and Sutlej', ['Ravi and Beas', 'Sutlej and Ghaggar', 'Ravi and Chenab'], 'It is a Ramsar site and important for birds.', 2),
        ('The Attari-Wagah border ceremony takes place near which city?', 'Amritsar', ['Ferozepur', 'Pathankot', 'Gurdaspur'], 'The flag-lowering ceremony is held every evening.', 1),
        ('Where is the headquarters of the Punjab Public Service Commission?', 'Patiala', ['Chandigarh', 'Amritsar', 'Ludhiana'], 'The PPSC is based in Patiala.', 2),
        ('Which city is the shared capital of Punjab and Haryana?', 'Chandigarh', ['Ludhiana', 'Panchkula', 'Mohali'], 'Chandigarh is a Union Territory designed by Le Corbusier.', 1),
        ('Who founded the city of Amritsar?', 'Guru Ram Das', ['Guru Nanak', 'Guru Gobind Singh', 'Maharaja Ranjit Singh'], 'Guru Ram Das, the fourth Sikh Guru, founded it in the 16th century.', 2),
    ]),
    'hr': ('Haryana', [
        ('On which date was Haryana formed?', '1 November 1966', ['1 November 1956', '26 January 1950', '15 August 1966'], 'Haryana was carved out of Punjab in 1966.', 1),
        ('Which city in Haryana gave its name to three major historic battles?', 'Panipat', ['Karnal', 'Rewari', 'Hisar'], 'The battles were fought in 1526, 1556 and 1761.', 1),
        ('Kurukshetra is associated with which epic battle?', 'The Mahabharata war', ['The Ramayana war', 'The Battle of Plassey', 'The Battle of Tarain'], 'The Bhagavad Gita is set on the battlefield of Kurukshetra.', 1),
        ('The Surajkund International Crafts Mela is held in which district?', 'Faridabad', ['Gurugram', 'Rohtak', 'Ambala'], 'It is held every February.', 2),
        ('Rakhigarhi, one of the largest Harappan sites, is in which district?', 'Hisar', ['Sirsa', 'Jind', 'Bhiwani'], 'Rakhigarhi has revealed important Indus Valley finds.', 2),
        ('Sultanpur National Park, famous for birds, is in which district?', 'Gurugram', ['Panchkula', 'Karnal', 'Kaithal'], 'It is a Ramsar wetland near Delhi.', 2),
        ('Astronaut Kalpana Chawla was born in which town of Haryana?', 'Karnal', ['Hisar', 'Rohtak', 'Ambala'], 'She was the first woman of Indian origin in space.', 1),
        ('Where is the headquarters of the Haryana Public Service Commission?', 'Panchkula', ['Chandigarh', 'Rohtak', 'Karnal'], 'The HPSC is based in Panchkula.', 2),
        ('What is the state animal of Haryana?', 'Blackbuck', ['Nilgai', 'Chinkara', 'Sambar'], 'The blackbuck is protected in Haryana, and the Bishnoi tradition also guards it.', 2),
        ('The Battle of Tarain (1191 and 1192) was fought between Prithviraj Chauhan and?', 'Muhammad of Ghor', ['Mahmud of Ghazni', 'Qutb-ud-din Aibak', 'Babur'], 'Tarain is present-day Taraori in Karnal district.', 2),
    ]),
    'as': ('Assam', [
        ('What is the capital of Assam?', 'Dispur', ['Guwahati', 'Jorhat', 'Silchar'], 'Dispur is a part of Guwahati.', 1),
        ('Kaziranga National Park is famous for which animal?', 'One-horned rhinoceros', ['Asiatic lion', 'Snow leopard', 'Nilgiri tahr'], 'It holds about two-thirds of the world\'s one-horned rhinos.', 1),
        ('Which is the main festival of Assam, celebrated three times a year?', 'Bihu', ['Onam', 'Pongal', 'Lohri'], 'Rongali, Kongali and Bhogali Bihu mark the farming seasons.', 1),
        ('Majuli, one of the largest river islands, is in which river?', 'Brahmaputra', ['Barak', 'Teesta', 'Subansiri'], 'Majuli is also a centre of Vaishnavite satras.', 1),
        ('Which classical dance of India originated in the satras of Assam?', 'Sattriya', ['Manipuri', 'Odissi', 'Mohiniyattam'], 'Sattriya was introduced by Srimanta Sankardev.', 2),
        ('Digboi in Assam is known for?', 'One of the oldest oil refineries in Asia', ['The largest tea auction', 'A nuclear power plant', 'A space centre'], 'The Digboi refinery started in 1901.', 2),
        ('Which Ahom general won the Battle of Saraighat in 1671?', 'Lachit Borphukan', ['Chaolung Sukaphaa', 'Rudra Singha', 'Momai Tamuli Barbarua'], 'He defeated the Mughals on the Brahmaputra near Guwahati.', 2),
        ('Muga silk, known for its golden colour, comes from which state?', 'Assam', ['Karnataka', 'Bihar', 'Jharkhand'], 'Muga silk has a Geographical Indication tag.', 1),
        ('Manas National Park, a UNESCO site, lies on the border with which country?', 'Bhutan', ['Bangladesh', 'Myanmar', 'Nepal'], 'Manas is a tiger and elephant reserve.', 2),
        ('Where is the headquarters of the Assam Public Service Commission?', 'Guwahati', ['Dibrugarh', 'Tezpur', 'Silchar'], 'The APSC is based in Guwahati.', 1),
    ]),
    'jh': ('Jharkhand', [
        ('On which date was Jharkhand formed?', '15 November 2000', ['1 November 2000', '9 November 2000', '2 June 2014'], 'It was formed on the birth anniversary of Birsa Munda.', 1),
        ('What is the capital of Jharkhand?', 'Ranchi', ['Jamshedpur', 'Dhanbad', 'Bokaro'], 'Ranchi is known as the City of Waterfalls.', 1),
        ('Which tribal leader led the "Ulgulan" (great tumult) against the British?', 'Birsa Munda', ['Sido Murmu', 'Tilka Manjhi', 'Tana Bhagat'], 'Birsa Munda is honoured as "Dharti Aaba".', 1),
        ('Which city in Jharkhand grew around the first Tata steel plant?', 'Jamshedpur', ['Bokaro', 'Dhanbad', 'Hazaribagh'], 'Jamshedpur is named after Jamsetji Tata.', 1),
        ('Which city is known as the "Coal Capital of India"?', 'Dhanbad', ['Ranchi', 'Giridih', 'Deoghar'], 'Dhanbad sits on the Jharia coalfield.', 1),
        ('Hundru Falls is formed by which river?', 'Subarnarekha', ['Damodar', 'Koel', 'Barakar'], 'Hundru Falls is near Ranchi.', 2),
        ('Sarhul, a spring festival of the tribes of Jharkhand, celebrates?', 'The worship of nature and the sal tree', ['The monsoon harvest', 'The New Year of the Sikhs', 'A royal coronation'], 'Sarhul is celebrated when the sal trees blossom.', 2),
        ('Betla National Park is part of which tiger reserve?', 'Palamu Tiger Reserve', ['Valmiki Tiger Reserve', 'Simlipal Tiger Reserve', 'Achanakmar Tiger Reserve'], 'Palamu was one of the first nine tiger reserves under Project Tiger.', 2),
        ('Which hill station is called the "Queen of Chotanagpur"?', 'Netarhat', ['Mount Abu', 'Pachmarhi', 'Shillong'], 'Netarhat is famous for its sunrises and sunsets.', 2),
        ('Where is the headquarters of the Jharkhand Public Service Commission?', 'Ranchi', ['Dhanbad', 'Jamshedpur', 'Hazaribagh'], 'The JPSC is based in Ranchi.', 1),
    ]),
    'cg': ('Chhattisgarh', [
        ('On which date was Chhattisgarh formed?', '1 November 2000', ['15 November 2000', '9 November 2000', '1 November 1956'], 'It was carved out of Madhya Pradesh.', 1),
        ('What is the capital of Chhattisgarh?', 'Raipur', ['Bilaspur', 'Durg', 'Jagdalpur'], 'A new planned capital, Nava Raipur, is being developed nearby.', 1),
        ('Chitrakote Falls, called the "Niagara of India", is on which river?', 'Indravati', ['Mahanadi', 'Sabari', 'Hasdeo'], 'It is near Jagdalpur in Bastar.', 2),
        ('Bastar Dussehra is famous for being?', 'One of the longest festivals, lasting about 75 days', ['A boat race on the Mahanadi', 'A camel fair', 'A kite festival'], 'It honours the goddess Danteshwari.', 2),
        ('Which steel plant in Chhattisgarh was built with Soviet help?', 'Bhilai Steel Plant', ['Bokaro Steel Plant', 'Rourkela Steel Plant', 'Durgapur Steel Plant'], 'Bhilai started production in 1959.', 1),
        ('Panthi is a folk dance of which community of Chhattisgarh?', 'Satnami', ['Gond', 'Baiga', 'Muria'], 'It honours the teachings of Guru Ghasidas.', 3),
        ('Sirpur, on the banks of the Mahanadi, is known for?', 'Ancient Buddhist and Hindu monuments', ['A modern steel city', 'Tea gardens', 'A space centre'], 'The Laxman Temple at Sirpur is a fine brick temple.', 2),
        ('Kanger Valley National Park is in which region of Chhattisgarh?', 'Bastar', ['Surguja', 'Bilaspur', 'Raigarh'], 'It has the Kutumsar and Kailash limestone caves.', 2),
        ('Where is the headquarters of the Chhattisgarh Public Service Commission?', 'Raipur', ['Bilaspur', 'Durg', 'Korba'], 'The CGPSC is based in Raipur.', 1),
        ('Which saint, founder of the Satnami movement, was born in Chhattisgarh?', 'Guru Ghasidas', ['Kabir', 'Sant Ravidas', 'Chaitanya'], 'Guru Ghasidas Jayanti is celebrated on 18 December.', 2),
    ]),
    'uk': ('Uttarakhand', [
        ('On which date was Uttarakhand formed?', '9 November 2000', ['1 November 2000', '15 November 2000', '25 January 1971'], 'It was carved out of Uttar Pradesh.', 1),
        ('Which is the winter capital of Uttarakhand?', 'Dehradun', ['Gairsain', 'Nainital', 'Haridwar'], 'Gairsain is the summer capital.', 1),
        ("India's first national park, Jim Corbett, was set up in which year?", '1936', ['1947', '1952', '1973'], 'It was first named Hailey National Park.', 2),
        ('The Valley of Flowers is part of which UNESCO site?', 'Nanda Devi and Valley of Flowers National Parks', ['Great Himalayan National Park', 'Khangchendzonga National Park', 'Western Ghats'], 'It blooms with alpine flowers in the monsoon.', 1),
        ('The Ganga rises from which glacier?', 'Gangotri', ['Yamunotri', 'Pindari', 'Milam'], 'The source, Gaumukh, is at the snout of the Gangotri glacier.', 1),
        ('Which is the highest mountain located entirely within India?', 'Nanda Devi', ['Kamet', 'Trishul', 'Kangchenjunga'], 'Kangchenjunga is higher but lies on the India-Nepal border.', 2),
        ('The Chipko movement to save trees began in which state?', 'Uttarakhand', ['Himachal Pradesh', 'Karnataka', 'Odisha'], 'It started in Chamoli district in 1973.', 1),
        ('Which of these is NOT one of the Char Dham of Uttarakhand?', 'Rameswaram', ['Kedarnath', 'Badrinath', 'Yamunotri'], 'The Char Dham are Yamunotri, Gangotri, Kedarnath and Badrinath.', 1),
        ('The Tehri Dam is built on which river?', 'Bhagirathi', ['Alaknanda', 'Yamuna', 'Kali'], 'Tehri is one of the tallest dams in India.', 2),
        ('Where is the headquarters of the Uttarakhand Public Service Commission?', 'Haridwar', ['Dehradun', 'Nainital', 'Almora'], 'The UKPSC is based in Haridwar.', 2),
    ]),
    'hp': ('Himachal Pradesh', [
        ('On which date did Himachal Pradesh become a full state?', '25 January 1971', ['1 November 1966', '26 January 1950', '1 November 1956'], 'Statehood Day is celebrated on 25 January.', 2),
        ('Which is the capital of Himachal Pradesh?', 'Shimla', ['Dharamshala', 'Manali', 'Mandi'], 'Dharamshala is the winter capital.', 1),
        ('Which UNESCO-listed railway runs to Shimla?', 'Kalka-Shimla Railway', ['Darjeeling Himalayan Railway', 'Nilgiri Mountain Railway', 'Kangra Valley Railway'], 'It has over 100 tunnels.', 1),
        ('The Great Himalayan National Park, a UNESCO site, is in which district?', 'Kullu', ['Kinnaur', 'Chamba', 'Shimla'], 'It was inscribed in 2014.', 2),
        ('Which Dussehra celebration in Himachal begins when Dussehra ends elsewhere?', 'Kullu Dussehra', ['Mysuru Dasara', 'Bastar Dussehra', 'Shimla Dussehra'], 'It lasts a week in the Dhalpur maidan.', 2),
        ('The Atal Tunnel connects Manali with which valley?', 'Lahaul-Spiti', ['Kangra', 'Parvati', 'Chamba'], 'It runs under the Rohtang Pass.', 1),
        ('McLeod Ganj near Dharamshala is the home of?', 'The Dalai Lama', ['The Sikh Gurus', 'The Kullu kings', 'The Shimla Agreement'], 'It is the seat of the Tibetan government in exile.', 1),
        ('The Bhakra Dam is built on which river?', 'Sutlej', ['Beas', 'Ravi', 'Chenab'], 'Bhakra Dam is in Bilaspur district; its reservoir is Gobind Sagar.', 1),
        ('Spiti Valley is best described as?', 'A cold desert', ['A tropical rainforest', 'A mangrove delta', 'A salt marsh'], 'It lies in the rain shadow of the Himalaya.', 1),
        ('Where is the headquarters of the Himachal Pradesh Public Service Commission?', 'Shimla', ['Dharamshala', 'Mandi', 'Solan'], 'The HPPSC is based in Shimla.', 1),
    ]),
}

import sys  # noqa: E402
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from states_more import MORE  # noqa: E402
from states_more2 import MORE2  # noqa: E402
from states_more3a import MORE3A  # noqa: E402
from states_more3b import MORE3B  # noqa: E402

for batch in (MORE, MORE2, MORE3A, MORE3B):
    for code, extra in batch.items():
        S[code][1].extend(extra)

out = []
for code, (name, qs) in S.items():
    assert len(qs) >= 10, (code, len(qs))
    for i, (q, right, wrong, expl, d) in enumerate(qs):
        assert len(wrong) == 3 and right not in wrong, (code, i)
        out.append({'id': f'state:{code}:{i}', 's': code, 'q': q, 'o': [right] + wrong, 'a': 0, 'd': d, 't': name, 'e': expl})

here = os.path.dirname(os.path.abspath(__file__))
path = os.path.join(here, '..', 'assets', 'q', 'states.json')
with open(path, 'w', encoding='utf-8') as f:
    json.dump(out, f, ensure_ascii=False, indent=1)
print(len(out), 'questions for', len(S), 'states')
