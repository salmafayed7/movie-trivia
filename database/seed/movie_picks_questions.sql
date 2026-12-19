-- Questions about the movies the team picked (273 questions, 91 titles).
-- Written by Claude from memory: spot-check before the demo, especially 2025-2026 films.
-- Load INSTEAD of import_questions.py. Safe to re-run.
--   psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f database/seed/movie_picks_questions.sql

SET client_encoding = 'UTF8';
BEGIN;

-- Spider-Man: Brand New Day
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('97295317019f6cb4acaab1f9afb3a815e4a4bf73', 'Entertainment: Film', 'easy', 'Who plays Peter Parker in Spider-Man: Brand New Day?', 'Tom Holland', ARRAY['Andrew Garfield', 'Tobey Maguire', 'Timothée Chalamet']),
  ('86e0632afc337e2a3a7b6026d228a6e387c82cf8', 'Entertainment: Film', 'medium', 'Which actor appears as the Punisher in Spider-Man: Brand New Day?', 'Jon Bernthal', ARRAY['Thomas Jane', 'Charlie Cox', 'Josh Brolin']),
  ('549bffa833985dce80034087c773aa46ad8eac9f', 'Entertainment: Film', 'hard', 'Who directed Spider-Man: Brand New Day?', 'Destin Daniel Cretton', ARRAY['Jon Watts', 'Sam Raimi', 'Taika Waititi'])
ON CONFLICT (external_hash) DO NOTHING;

-- Project Hail Mary
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('c213ccb7a7fb394a92756bba8d60d30cbcc60499', 'Entertainment: Film', 'easy', 'Which actor stars as Ryland Grace in Project Hail Mary?', 'Ryan Gosling', ARRAY['Ryan Reynolds', 'Chris Pratt', 'Matt Damon']),
  ('e01bca7d5f997d78dd0787447e7db81c4e8594af', 'Entertainment: Film', 'medium', 'In Project Hail Mary, what does Grace call his alien friend?', 'Rocky', ARRAY['Stony', 'Sparky', 'Buddy']),
  ('5cd8a78caab27be80628b1e2d72b93fa0cab020e', 'Entertainment: Film', 'hard', 'Who wrote the novel Project Hail Mary is based on?', 'Andy Weir', ARRAY['Blake Crouch', 'Ernest Cline', 'Liu Cixin'])
ON CONFLICT (external_hash) DO NOTHING;

-- The Devil Wears Prada 2
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('752e8991482d239c71732d129b2513d448881330', 'Entertainment: Film', 'easy', 'Which actress returns as Miranda Priestly in The Devil Wears Prada 2?', 'Meryl Streep', ARRAY['Glenn Close', 'Helen Mirren', 'Diane Keaton']),
  ('8f3aa4ccddcc44e9f87d4921dc976289b251a0e6', 'Entertainment: Film', 'medium', 'Which actress returns as Emily Charlton in The Devil Wears Prada 2?', 'Emily Blunt', ARRAY['Emily Mortimer', 'Emma Stone', 'Rachel McAdams']),
  ('6ede2177c4f9f51f59fc8f2ec836bd3a7f92d64e', 'Entertainment: Film', 'hard', 'Who directed both The Devil Wears Prada and its sequel?', 'David Frankel', ARRAY['Nancy Meyers', 'Paul Feig', 'Rob Marshall'])
ON CONFLICT (external_hash) DO NOTHING;

-- The Odyssey
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('979d68036db03a5e9c9cf94899ecf87fc4f3bd15', 'Entertainment: Film', 'easy', 'Who directed the 2026 film The Odyssey?', 'Christopher Nolan', ARRAY['Ridley Scott', 'Denis Villeneuve', 'Peter Jackson']),
  ('02290b238b6b75d39345c9eca30b67dca9e46ade', 'Entertainment: Film', 'medium', 'Who plays Odysseus in the 2026 film The Odyssey?', 'Matt Damon', ARRAY['Brad Pitt', 'Christian Bale', 'Cillian Murphy']),
  ('c9539106a03e391aff3f4b7c73eab5b736274066', 'Entertainment: Film', 'hard', 'Who plays Penelope in the 2026 film The Odyssey?', 'Anne Hathaway', ARRAY['Zendaya', 'Charlize Theron', 'Lupita Nyong''o'])
ON CONFLICT (external_hash) DO NOTHING;

-- The Hunger Games: Sunrise on the Reaping
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('879b330814190f6e357ccd86fadfbb96d6c10273', 'Entertainment: Film', 'easy', 'Which character is the focus of The Hunger Games: Sunrise on the Reaping?', 'Haymitch Abernathy', ARRAY['Finnick Odair', 'Coriolanus Snow', 'Peeta Mellark']),
  ('25f9e3a5e934aee2a4e7d96eed9123f57552fea6', 'Entertainment: Film', 'medium', 'Which Hunger Games are shown in Sunrise on the Reaping?', 'The 50th', ARRAY['The 10th', 'The 25th', 'The 65th']),
  ('8af00b73b912fba7954368c52a3044d9e500fada', 'Entertainment: Film', 'hard', 'Who plays the young Haymitch in Sunrise on the Reaping?', 'Joseph Zada', ARRAY['Tom Blyth', 'Josh Hutcherson', 'Sam Claflin'])
ON CONFLICT (external_hash) DO NOTHING;

-- Supergirl
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('30e1d0047cda98744f4ff99ada14b6dd5254b176', 'Entertainment: Film', 'easy', 'What is Supergirl''s Kryptonian name?', 'Kara Zor-El', ARRAY['Lara Lor-Van', 'Kal-El', 'Lyta-Zod']),
  ('852cdcad6c04b8f5b8ee96e460d0a0c60e8487cc', 'Entertainment: Film', 'medium', 'Who plays Kara in the 2026 film Supergirl?', 'Milly Alcock', ARRAY['Sasha Calle', 'Melissa Benoist', 'Jenna Ortega']),
  ('363906b3f2c650a19bd911a044ace972b4b95eb1', 'Entertainment: Film', 'hard', 'Which actor plays Lobo in the 2026 film Supergirl?', 'Jason Momoa', ARRAY['Dave Bautista', 'Alan Ritchson', 'John Cena'])
ON CONFLICT (external_hash) DO NOTHING;

-- Zootopia 2
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('10585860c9f54863408f80c9ad88532a74b53101', 'Entertainment: Film', 'easy', 'What kind of animal is Judy Hopps in Zootopia 2?', 'A rabbit', ARRAY['A fox', 'A sloth', 'A mouse']),
  ('7ea85b51fdc7aa5d14b8f348752349e9066555fa', 'Entertainment: Film', 'medium', 'What kind of animal is Gary, the newcomer voiced by Ke Huy Quan in Zootopia 2?', 'A snake', ARRAY['A lizard', 'A turtle', 'A frog']),
  ('a4f5033fa8f505848e1b3467c22a07e62e9b9e0f', 'Entertainment: Film', 'hard', 'Who voices Nick Wilde in Zootopia 2?', 'Jason Bateman', ARRAY['Ryan Reynolds', 'Paul Rudd', 'Jason Sudeikis'])
ON CONFLICT (external_hash) DO NOTHING;

-- Lilo & Stitch
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('3aac0ef8955aab8c21c942c4e206ebf545ecfc59', 'Entertainment: Film', 'easy', 'On which Hawaiian island is Lilo & Stitch mainly set?', 'Kauai', ARRAY['Oahu', 'Maui', 'Molokai']),
  ('f6f695dd9793db0b22e0a8dc79fbb04bf7968fca', 'Entertainment: Film', 'medium', 'What experiment number is Stitch?', '626', ARRAY['262', '621', '662']),
  ('da28f02626415981d8c223375329ba1645a67ba2', 'Entertainment: Film', 'hard', 'Who has voiced Stitch in both the animated and 2025 live-action Lilo & Stitch?', 'Chris Sanders', ARRAY['Frank Welker', 'Dee Bradley Baker', 'Tom Kenny'])
ON CONFLICT (external_hash) DO NOTHING;

-- Superman (2025)
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('3d383231b04945df4b5c7f3523a9b172ec56c11c', 'Entertainment: Film', 'easy', 'What is the name of Superman''s dog in the 2025 film Superman?', 'Krypto', ARRAY['Ace', 'Comet', 'Rex']),
  ('c3dabe76164bd850c8568ea75359c110536b68d1', 'Entertainment: Film', 'medium', 'Who plays Superman in the 2025 film?', 'David Corenswet', ARRAY['Henry Cavill', 'Nicholas Hoult', 'Brandon Routh']),
  ('17cdee6edc82ae508b8edc8f5a2f41800ad53efc', 'Entertainment: Film', 'hard', 'Who plays Lex Luthor in the 2025 film Superman?', 'Nicholas Hoult', ARRAY['Jesse Eisenberg', 'Bill Skarsgård', 'Michael Shannon'])
ON CONFLICT (external_hash) DO NOTHING;

-- Wicked: For Good
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('7b8e80597051c6f7acc741e15e2ffc70d46c82e1', 'Entertainment: Film', 'easy', 'Who plays Glinda in Wicked: For Good?', 'Ariana Grande', ARRAY['Dove Cameron', 'Sabrina Carpenter', 'Amanda Seyfried']),
  ('0b6082f831ca8eda6c2d3e1e5d997e2c7144bd75', 'Entertainment: Film', 'medium', 'Which actor plays Fiyero in Wicked: For Good?', 'Jonathan Bailey', ARRAY['Ethan Slater', 'Ansel Elgort', 'Nicholas Galitzine']),
  ('057e34c79cc5336f1eb8bbb0a06c13509c0be634', 'Entertainment: Film', 'hard', 'Who plays the Wizard in Wicked: For Good?', 'Jeff Goldblum', ARRAY['Steve Martin', 'Christoph Waltz', 'Stanley Tucci'])
ON CONFLICT (external_hash) DO NOTHING;

-- The Fantastic Four: First Steps
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('77310ba6fa69bf6dbd089022f6a619f2a1e4c840', 'Entertainment: Film', 'easy', 'Which of these is a member of the Fantastic Four?', 'The Thing', ARRAY['The Hulk', 'The Falcon', 'The Flash']),
  ('d2cac76236dd55b0541487e91f419f7bf36e68c9', 'Entertainment: Film', 'medium', 'Who plays Reed Richards in The Fantastic Four: First Steps?', 'Pedro Pascal', ARRAY['John Krasinski', 'Adam Driver', 'Miles Teller']),
  ('e6dd7d48567a5afbb32c1bd625aece1ecf064265', 'Entertainment: Film', 'hard', 'Who plays the Silver Surfer in The Fantastic Four: First Steps?', 'Julia Garner', ARRAY['Anya Taylor-Joy', 'Florence Pugh', 'Vanessa Kirby'])
ON CONFLICT (external_hash) DO NOTHING;

-- How to Train Your Dragon
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('2548da3f54e09194df6b6cd1ed6146f5e4c0ade0', 'Entertainment: Film', 'easy', 'What is the name of Hiccup''s dragon in How to Train Your Dragon?', 'Toothless', ARRAY['Stormfly', 'Meatlug', 'Hookfang']),
  ('a804af24f6ea19bb64ec01f02bba0d4af2623517', 'Entertainment: Film', 'medium', 'What kind of dragon is Toothless?', 'Night Fury', ARRAY['Deadly Nadder', 'Gronckle', 'Monstrous Nightmare']),
  ('7258a0f468d2a2b6a15820b2efb6be60170e5732', 'Entertainment: Film', 'hard', 'Which actor plays Stoick in both the animated films and the 2025 remake of How to Train Your Dragon?', 'Gerard Butler', ARRAY['Craig Ferguson', 'Liam Neeson', 'Brendan Gleeson'])
ON CONFLICT (external_hash) DO NOTHING;

-- Barbie
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('f870e421c4ca39cc311c7c85406a303a419e38a1', 'Entertainment: Film', 'easy', 'Who plays Ken opposite Margot Robbie in Barbie?', 'Ryan Gosling', ARRAY['Chris Evans', 'Zac Efron', 'Austin Butler']),
  ('f2fbe96ae4c41855182d00ec3e0f0debe1f0f877', 'Entertainment: Film', 'medium', 'Who directed Barbie?', 'Greta Gerwig', ARRAY['Sofia Coppola', 'Olivia Wilde', 'Emerald Fennell']),
  ('0cd24a79dd4e0dfc27502cc2fe39ec0da6e0e3ee', 'Entertainment: Film', 'hard', 'What is the name of Ken''s song in Barbie?', 'I''m Just Ken', ARRAY['Ken You Believe It', 'Plastic Heart', 'Beach Off'])
ON CONFLICT (external_hash) DO NOTHING;

-- Oppenheimer
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('b7181f491a40ab2331c38f5a2fc176455b8c19ed', 'Entertainment: Film', 'easy', 'Who plays J. Robert Oppenheimer in Oppenheimer?', 'Cillian Murphy', ARRAY['Robert Downey Jr.', 'Christian Bale', 'Benedict Cumberbatch']),
  ('40f004c0ec7401d7ba7ad7ab013f31971b49fab4', 'Entertainment: Film', 'medium', 'What was the codename of the first atomic bomb test shown in Oppenheimer?', 'Trinity', ARRAY['Genesis', 'Apollo', 'Prometheus']),
  ('08d3aa94a23838d6f0f86e6d4e709b0303f16e33', 'Entertainment: Film', 'hard', 'In which US state was the Los Alamos laboratory in Oppenheimer built?', 'New Mexico', ARRAY['Nevada', 'Arizona', 'Utah'])
ON CONFLICT (external_hash) DO NOTHING;

-- Inside Out 2
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('0d4011fa1fb7998349ffbb9222beeb5ac1226c03', 'Entertainment: Film', 'easy', 'Which new emotion takes over the control console in Inside Out 2?', 'Anxiety', ARRAY['Greed', 'Jealousy', 'Guilt']),
  ('98f930b66d27741d78f2837fe68093922cae1ea8', 'Entertainment: Film', 'medium', 'What sport does Riley play in Inside Out 2?', 'Ice hockey', ARRAY['Soccer', 'Basketball', 'Volleyball']),
  ('b93ae389660822b4ceb41546e1c16a119427c1ff', 'Entertainment: Film', 'hard', 'Who voices Anxiety in Inside Out 2?', 'Maya Hawke', ARRAY['Amy Poehler', 'Ayo Edebiri', 'Aubrey Plaza'])
ON CONFLICT (external_hash) DO NOTHING;

-- Dune: Part Two
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('a0c59162856edc1abb3248a4212a26b6a6052581', 'Entertainment: Film', 'easy', 'On which desert planet is Dune: Part Two mainly set?', 'Arrakis', ARRAY['Caladan', 'Giedi Prime', 'Salusa Secundus']),
  ('a10a8c159f4156ab53c9991c5fe3a642a4a9643f', 'Entertainment: Film', 'medium', 'Who plays Feyd-Rautha in Dune: Part Two?', 'Austin Butler', ARRAY['Dave Bautista', 'Barry Keoghan', 'Bill Skarsgård']),
  ('9e8ac0171d5800789f7f23d8b669cd0387d61e3b', 'Entertainment: Film', 'hard', 'Which actress plays Princess Irulan in Dune: Part Two?', 'Florence Pugh', ARRAY['Léa Seydoux', 'Anya Taylor-Joy', 'Rebecca Ferguson'])
ON CONFLICT (external_hash) DO NOTHING;

-- Wicked
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('d0a87b70f3ccc1c6862c27243091597825ddbb45', 'Entertainment: Film', 'easy', 'What color is Elphaba''s skin in Wicked?', 'Green', ARRAY['Blue', 'Purple', 'Gold']),
  ('1b4153c9ce195b8d8a615586349f2a9d90fd9bbe', 'Entertainment: Film', 'medium', 'Who plays Elphaba in Wicked?', 'Cynthia Erivo', ARRAY['Idina Menzel', 'Lady Gaga', 'Janelle Monáe']),
  ('1edbad0afc147b85299a9f4964dd2ac834a5d8fb', 'Entertainment: Film', 'hard', 'What is the name of the university Elphaba attends in Wicked?', 'Shiz University', ARRAY['Ozmopolitan College', 'Emerald Academy', 'Kiamo Ko Institute'])
ON CONFLICT (external_hash) DO NOTHING;

-- Gladiator II
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('10641d108c6e3bfc12f3b0cd2398970258e0d896', 'Entertainment: Film', 'easy', 'Who plays Lucius in Gladiator II?', 'Paul Mescal', ARRAY['Austin Butler', 'Barry Keoghan', 'Jacob Elordi']),
  ('5a11f00222ef32da8c3d933b9a5872fb74bc9765', 'Entertainment: Film', 'medium', 'Which actor plays Macrinus in Gladiator II?', 'Denzel Washington', ARRAY['Idris Elba', 'Javier Bardem', 'Mahershala Ali']),
  ('d3776b063e2b92ed1bbcb6d982a804fde0f73372', 'Entertainment: Film', 'hard', 'Who plays the Roman general Marcus Acacius in Gladiator II?', 'Pedro Pascal', ARRAY['Oscar Isaac', 'Joseph Quinn', 'Russell Crowe'])
ON CONFLICT (external_hash) DO NOTHING;

-- Spider-Man: Across the Spider-Verse
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('6d64db889c432003d0eedca1a2cfe12b56167fdf', 'Entertainment: Film', 'easy', 'Who is the main hero of Spider-Man: Across the Spider-Verse?', 'Miles Morales', ARRAY['Ben Reilly', 'Peter Porker', 'Eddie Brock']),
  ('bcfcfa935cc807b258f881de9ac3016ee5052e19', 'Entertainment: Film', 'medium', 'Who is the main villain Miles first faces in Across the Spider-Verse?', 'The Spot', ARRAY['The Prowler', 'Kingpin', 'Mysterio']),
  ('d095a86aed689992844cf94aec62efc9cc3f3a85', 'Entertainment: Film', 'hard', 'Who voices Miguel O''Hara in Across the Spider-Verse?', 'Oscar Isaac', ARRAY['Jake Johnson', 'Daniel Kaluuya', 'Diego Luna'])
ON CONFLICT (external_hash) DO NOTHING;

-- It Ends with Us
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('64312de7b19e31c7a2b9b92d3a9295dbbc8e2df8', 'Entertainment: Film', 'easy', 'Who plays Lily Bloom in It Ends with Us?', 'Blake Lively', ARRAY['Anne Hathaway', 'Lily Collins', 'Dakota Johnson']),
  ('b0887f7b3600a13ea36aff05540bc561e903f8c4', 'Entertainment: Film', 'medium', 'Who wrote the novel It Ends with Us?', 'Colleen Hoover', ARRAY['Emily Henry', 'Ali Hazelwood', 'Jojo Moyes']),
  ('288b4577b10a3292e7db97fb8dc178b77d2ba152', 'Entertainment: Film', 'hard', 'What kind of business does Lily Bloom open in It Ends with Us?', 'A flower shop', ARRAY['A bakery', 'A bookstore', 'A coffee shop'])
ON CONFLICT (external_hash) DO NOTHING;

-- Avengers: Endgame
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('de04ac10cdc98e6313f434c54cc63f19a613ca3f', 'Entertainment: Film', 'easy', 'Which villain do the heroes fight in Avengers: Endgame?', 'Thanos', ARRAY['Ultron', 'Loki', 'Galactus']),
  ('a0ebcfcf427e90b89d7351fa18d3474e27f45668', 'Entertainment: Film', 'medium', 'Who says "I am Iron Man" just before the final snap in Avengers: Endgame?', 'Tony Stark', ARRAY['James Rhodes', 'Steve Rogers', 'Pepper Potts']),
  ('23204d3b14bccbc3a69fbca64799f5d69c4a51bb', 'Entertainment: Film', 'hard', 'On which planet is the Soul Stone obtained in Avengers: Endgame?', 'Vormir', ARRAY['Morag', 'Titan', 'Sakaar'])
ON CONFLICT (external_hash) DO NOTHING;

-- Joker
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('186a67247b1f641fa8785f98b859336754cb2ffa', 'Entertainment: Film', 'easy', 'What is Joker''s real name in the 2019 film Joker?', 'Arthur Fleck', ARRAY['Jack Napier', 'Edward Nygma', 'Harvey Dent']),
  ('75320f6f333c5e4db8c77559a66b1c4d4b780941', 'Entertainment: Film', 'medium', 'Who won an Oscar for playing the title role in Joker (2019)?', 'Joaquin Phoenix', ARRAY['Heath Ledger', 'Jared Leto', 'Willem Dafoe']),
  ('b7a2099dc72c301cbec03d1e9e856be4d547c10a', 'Entertainment: Film', 'hard', 'Who plays talk show host Murray Franklin in Joker?', 'Robert De Niro', ARRAY['Al Pacino', 'Michael Keaton', 'Alec Baldwin'])
ON CONFLICT (external_hash) DO NOTHING;

-- Parasite
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('97c4c4c22d672ab91490d17b8be1873cdf8134b1', 'Entertainment: Film', 'easy', 'Which country is the film Parasite from?', 'South Korea', ARRAY['Japan', 'China', 'Thailand']),
  ('a4f9ee279f2625f6e97728612fa2dad21ce82fe6', 'Entertainment: Film', 'medium', 'Who directed Parasite?', 'Bong Joon-ho', ARRAY['Park Chan-wook', 'Hirokazu Kore-eda', 'Lee Chang-dong']),
  ('7b7d5a71d94f2f25844be55972e59c44639cc77e', 'Entertainment: Film', 'hard', 'What "gift" does the Kim son receive from his friend early in Parasite?', 'A scholar''s stone', ARRAY['A jade vase', 'A samurai sword', 'A wooden mask'])
ON CONFLICT (external_hash) DO NOTHING;

-- Frozen II
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('b7af053127205f70d874d7d2dabdb31075a3424d', 'Entertainment: Film', 'easy', 'Which snowman returns in Frozen II?', 'Olaf', ARRAY['Sven', 'Marshmallow', 'Kristoff']),
  ('2c9394516f5cd9d9a31b5578ca7aa8656434148a', 'Entertainment: Film', 'medium', 'What is the big song Elsa sings while searching for the voice in Frozen II?', 'Into the Unknown', ARRAY['Let It Go', 'For the First Time', 'Do You Want to Build a Snowman?']),
  ('0b644f9bbb67ea3dae9f02da8bad652f1dc0d1f5', 'Entertainment: Film', 'hard', 'What is the name of the small fire spirit salamander in Frozen II?', 'Bruni', ARRAY['Gale', 'Nokk', 'Pabbie'])
ON CONFLICT (external_hash) DO NOTHING;

-- Spider-Man: No Way Home
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('d09f22b5fe18af876bb8fd36d9d15164f12cde5d', 'Entertainment: Film', 'easy', 'Which sorcerer casts the memory spell in Spider-Man: No Way Home?', 'Doctor Strange', ARRAY['Wong the Grey', 'Baron Mordo', 'Loki']),
  ('36507710eab38e2a4d8194354ab299634448bf94', 'Entertainment: Film', 'medium', 'Which villain from the 2004 film returns in No Way Home, played by Alfred Molina?', 'Doctor Octopus', ARRAY['Sandman', 'The Lizard', 'Electro']),
  ('3fc52b05ae2f37935cc8ec70d5529644a5f787d0', 'Entertainment: Film', 'hard', 'In No Way Home, which character dies after saying "With great power comes great responsibility"?', 'Aunt May', ARRAY['Uncle Ben', 'Happy Hogan', 'MJ'])
ON CONFLICT (external_hash) DO NOTHING;

-- Dune
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('af805e6dd06600b8f69a141118b7c0fa69537dcc', 'Entertainment: Film', 'easy', 'What is the precious substance harvested on Arrakis in Dune?', 'Spice', ARRAY['Kyber', 'Unobtanium', 'Vibranium']),
  ('7db3c81a7d28ffcc342b2c6d94ad0db820a03616', 'Entertainment: Film', 'medium', 'Who plays Paul Atreides in Dune?', 'Timothée Chalamet', ARRAY['Tom Holland', 'Dylan O''Brien', 'Ansel Elgort']),
  ('f17f1b7e2dff4994cebfc30fc9f801466d860fbf', 'Entertainment: Film', 'hard', 'Who won an Oscar for composing the score of Dune (2021)?', 'Hans Zimmer', ARRAY['John Williams', 'Ludwig Göransson', 'Jóhann Jóhannsson'])
ON CONFLICT (external_hash) DO NOTHING;

-- Encanto
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('b2c4068e5249e106584decfe342f4169bb2d4050', 'Entertainment: Film', 'easy', 'What is the last name of the family in Encanto?', 'Madrigal', ARRAY['Rivera', 'Morales', 'Santos']),
  ('5dc70bafada32412ea25c996beaa4684f05295b9', 'Entertainment: Film', 'medium', 'Which family member "we don''t talk about" in Encanto?', 'Bruno', ARRAY['Camilo', 'Antonio', 'Agustín']),
  ('7a5a92c41134ae6dee4e765cad325f3de993a827', 'Entertainment: Film', 'hard', 'In which country is Encanto set?', 'Colombia', ARRAY['Mexico', 'Peru', 'Venezuela'])
ON CONFLICT (external_hash) DO NOTHING;

-- The Batman
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('35e82c84fec7768d403a52dd75e8297072e38346', 'Entertainment: Film', 'easy', 'Who plays Bruce Wayne in The Batman (2022)?', 'Robert Pattinson', ARRAY['Ben Affleck', 'Christian Bale', 'Jacob Elordi']),
  ('89f7bcc335e4bc4eb2c170711ee1ea5ba6db6753', 'Entertainment: Film', 'medium', 'Which villain leaves riddles for Batman in The Batman (2022)?', 'The Riddler', ARRAY['The Penguin', 'Scarecrow', 'Two-Face']),
  ('d1810c97d433f0b8ed9404b583458d3a7e3977fa', 'Entertainment: Film', 'hard', 'Which actor is nearly unrecognisable as the Penguin in The Batman (2022)?', 'Colin Farrell', ARRAY['Paul Dano', 'John Turturro', 'Jeffrey Wright'])
ON CONFLICT (external_hash) DO NOTHING;

-- Everything Everywhere All at Once
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('e6f7753df6418b6dda86b0b862ae787f16dd6754', 'Entertainment: Film', 'easy', 'Who plays Evelyn in Everything Everywhere All at Once?', 'Michelle Yeoh', ARRAY['Lucy Liu', 'Sandra Oh', 'Awkwafina']),
  ('00179505ec0f8787d55ed54056255b8d80c59ecb', 'Entertainment: Film', 'medium', 'What business does Evelyn''s family run in Everything Everywhere All at Once?', 'A laundromat', ARRAY['A restaurant', 'A grocery store', 'A nail salon']),
  ('ab7fc8b5eb89d4be3c275e2a951b3cd79ceb1ec7', 'Entertainment: Film', 'hard', 'What food item becomes a black-hole-like threat in Everything Everywhere All at Once?', 'A bagel', ARRAY['A donut', 'A dumpling', 'A pretzel'])
ON CONFLICT (external_hash) DO NOTHING;

-- Soul
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('bcd9d7c8f9083809cc873f3a4a23f40a85fa4caf', 'Entertainment: Film', 'easy', 'What instrument does Joe Gardner play in Pixar''s Soul?', 'Piano', ARRAY['Saxophone', 'Trumpet', 'Double bass']),
  ('92b743a86bde05391158285bec0e1492a13a3811', 'Entertainment: Film', 'medium', 'What number is the soul that Joe mentors in Soul?', '22', ARRAY['7', '42', '99']),
  ('f81147b8ce2eda30e438d77fcb077712b043f564', 'Entertainment: Film', 'hard', 'Who voices Joe Gardner in Soul?', 'Jamie Foxx', ARRAY['Mahershala Ali', 'Donald Glover', 'Chris Rock'])
ON CONFLICT (external_hash) DO NOTHING;

-- Inception
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('fc66dc81a88e951d562622bafd5086d0d804d342', 'Entertainment: Film', 'easy', 'Who plays Dom Cobb in Inception?', 'Leonardo DiCaprio', ARRAY['Matt Damon', 'Brad Pitt', 'Christian Bale']),
  ('38cbd4d28f80b9f427a25834ee85d26088ace63d', 'Entertainment: Film', 'medium', 'What object does Cobb use as his totem in Inception?', 'A spinning top', ARRAY['A loaded die', 'A chess piece', 'A poker chip']),
  ('d36538cb3e749c7c85178aab9d37eea72055f5d6', 'Entertainment: Film', 'hard', 'What is the name of Cobb''s late wife in Inception?', 'Mal', ARRAY['Ariadne', 'Eve', 'Claire'])
ON CONFLICT (external_hash) DO NOTHING;

-- Interstellar
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('2ff2dd05d430fe8de25bf64fe222a33c44ab59a8', 'Entertainment: Film', 'easy', 'Who plays the astronaut Cooper in Interstellar?', 'Matthew McConaughey', ARRAY['Matt Damon', 'Christian Bale', 'Bradley Cooper']),
  ('1378f67ff5acd0f7ad253620bc3a829cb577b972', 'Entertainment: Film', 'medium', 'What is the name of the black hole in Interstellar?', 'Gargantua', ARRAY['Leviathan', 'Cerberus', 'Erebus']),
  ('4c19cee6419c3859958afeb8910526759eadc698', 'Entertainment: Film', 'hard', 'What is the name of the sarcastic robot with adjustable humour settings in Interstellar?', 'TARS', ARRAY['HAL', 'KIPP', 'GERTY'])
ON CONFLICT (external_hash) DO NOTHING;

-- The Dark Knight Rises
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('4ba66ce7918303971adc1a27d97020fd0c46fe17', 'Entertainment: Film', 'easy', 'Who is the masked main villain of The Dark Knight Rises?', 'Bane', ARRAY['The Joker', 'Deathstroke', 'Black Mask']),
  ('1a8af05f705525cacb2e5b873250bb6359ffb764', 'Entertainment: Film', 'medium', 'Who plays Selina Kyle in The Dark Knight Rises?', 'Anne Hathaway', ARRAY['Halle Berry', 'Zoë Kravitz', 'Michelle Pfeiffer']),
  ('4b060bf6079b9587147e68f82391c9800733bdb5', 'Entertainment: Film', 'hard', 'What is the name of Batman''s aircraft in The Dark Knight Rises?', 'The Bat', ARRAY['The Batwing', 'The Tumbler', 'The Owl'])
ON CONFLICT (external_hash) DO NOTHING;

-- Frozen
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('ad8b0f7adacc90ed9c999e34f223baa6a6d1f710', 'Entertainment: Film', 'easy', 'What magical power does Elsa have in Frozen?', 'Creating ice and snow', ARRAY['Controlling fire', 'Reading minds', 'Talking to animals']),
  ('c7ce6953888e74b90902449e4bcfe239c287b967', 'Entertainment: Film', 'medium', 'What is the name of the kingdom in Frozen?', 'Arendelle', ARRAY['Corona', 'DunBroch', 'Motunui']),
  ('7f5d063a491802881faa3cb17bf63760c6e69826', 'Entertainment: Film', 'hard', 'What is the name of Kristoff''s reindeer in Frozen?', 'Sven', ARRAY['Olaf', 'Hans', 'Maximus'])
ON CONFLICT (external_hash) DO NOTHING;

-- Black Panther
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('ca6124259e147881093a799bc44d37723aac8fae', 'Entertainment: Film', 'easy', 'What is the name of Black Panther''s home country?', 'Wakanda', ARRAY['Genosha', 'Latveria', 'Sokovia']),
  ('fb9c51ef48e6efc6407f31688fcf87b8451ce57b', 'Entertainment: Film', 'medium', 'Who plays Erik Killmonger in Black Panther?', 'Michael B. Jordan', ARRAY['Daniel Kaluuya', 'Winston Duke', 'John Boyega']),
  ('ac7d585de6f2013f110b7bb678edaa2092a46bd5', 'Entertainment: Film', 'hard', 'What rare metal powers Wakanda''s technology in Black Panther?', 'Vibranium', ARRAY['Adamantium', 'Uru', 'Carbonadium'])
ON CONFLICT (external_hash) DO NOTHING;

-- Avengers: Infinity War
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('e779c7dbf283753302dd1bf5c0bc742feafb777d', 'Entertainment: Film', 'easy', 'How many Infinity Stones is Thanos collecting in Avengers: Infinity War?', 'Six', ARRAY['Four', 'Five', 'Seven']),
  ('f8714e322398fa354520880c714ddaf6a883ad0e', 'Entertainment: Film', 'medium', 'What is the name of the axe Thor obtains in Avengers: Infinity War?', 'Stormbreaker', ARRAY['Mjolnir', 'Gungnir', 'Hofund']),
  ('05dbed3cba8f184c181cf81799d6abde52aac219', 'Entertainment: Film', 'hard', 'Who is the last character seen turning to dust on screen with Tony Stark in Infinity War?', 'Peter Parker', ARRAY['Doctor Strange', 'Star-Lord', 'Mantis'])
ON CONFLICT (external_hash) DO NOTHING;

-- La La Land
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('4a8ee91f9440651cee7781bf3e9cd495048d1f86', 'Entertainment: Film', 'easy', 'In which city is La La Land set?', 'Los Angeles', ARRAY['New York', 'Chicago', 'Paris']),
  ('110623ee5275e444e10498730bbcc1b3f46353cf', 'Entertainment: Film', 'medium', 'What does Sebastian dream of opening in La La Land?', 'A jazz club', ARRAY['A record store', 'A theatre', 'A recording studio']),
  ('eac54cf927ff276a7eba32e756ffeb93343eb7a6', 'Entertainment: Film', 'hard', 'Who won the Best Actress Oscar for La La Land?', 'Emma Stone', ARRAY['Natalie Portman', 'Amy Adams', 'Isabelle Huppert'])
ON CONFLICT (external_hash) DO NOTHING;

-- Coco
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('ed66c44eff2d9800fdb10b6b0737d2a2ee226c98', 'Entertainment: Film', 'easy', 'Which holiday is central to the film Coco?', 'Day of the Dead', ARRAY['Carnival', 'Christmas', 'Cinco de Mayo']),
  ('cad390601de36210d59811410f0ee1a4dda0db78', 'Entertainment: Film', 'medium', 'What instrument does Miguel love to play in Coco?', 'Guitar', ARRAY['Violin', 'Accordion', 'Trumpet']),
  ('72fd4952ec773fee850ffb2a28163882dc411db6', 'Entertainment: Film', 'hard', 'What is the name of the stray dog who follows Miguel in Coco?', 'Dante', ARRAY['Pepita', 'Héctor', 'Chico'])
ON CONFLICT (external_hash) DO NOTHING;

-- The Hunger Games
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('919ef020246c122e6e84342e19a2b8ca9bf3abdd', 'Entertainment: Film', 'easy', 'Who plays Katniss Everdeen in The Hunger Games?', 'Jennifer Lawrence', ARRAY['Shailene Woodley', 'Kristen Stewart', 'Emma Watson']),
  ('8e96ccb315e3db6a07da0c5fbdf3f98941c47381', 'Entertainment: Film', 'medium', 'Which district is Katniss from in The Hunger Games?', 'District 12', ARRAY['District 1', 'District 7', 'District 11']),
  ('a0226bed5e4dc39d894336833ce8b4c94eff2401', 'Entertainment: Film', 'hard', 'What is the name of Katniss''s younger sister in The Hunger Games?', 'Primrose', ARRAY['Rue', 'Madge', 'Clove'])
ON CONFLICT (external_hash) DO NOTHING;

-- The Greatest Showman
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('5e5d0d8a855c83da9441336b7e1924b28d632d48', 'Entertainment: Film', 'easy', 'Who plays P. T. Barnum in The Greatest Showman?', 'Hugh Jackman', ARRAY['Russell Crowe', 'Zac Efron', 'Ewan McGregor']),
  ('173399e358507f1971d683f475d902294d2cd12e', 'Entertainment: Film', 'medium', 'Which song is performed by the bearded lady and the circus troupe in The Greatest Showman?', 'This Is Me', ARRAY['Never Enough', 'Rewrite the Stars', 'A Million Dreams']),
  ('5c1e8fed84ddf6a220d38c9fdd9d2ebc881a2160', 'Entertainment: Film', 'hard', 'What is the name of the Swedish singer Barnum takes on tour in The Greatest Showman?', 'Jenny Lind', ARRAY['Anne Wheeler', 'Charity Hallett', 'Lettie Lutz'])
ON CONFLICT (external_hash) DO NOTHING;

-- Whiplash
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('63bb5d73fa8f901b9593bc55eea09e14cd819051', 'Entertainment: Film', 'easy', 'What instrument does Andrew play in Whiplash?', 'Drums', ARRAY['Piano', 'Saxophone', 'Trumpet']),
  ('c729736b5ae987ae1ce40b68ff61ac0984ff88ba', 'Entertainment: Film', 'medium', 'Who won an Oscar for playing the teacher Fletcher in Whiplash?', 'J.K. Simmons', ARRAY['Mark Ruffalo', 'Edward Norton', 'Ethan Hawke']),
  ('616dda002099584efd4f845744c0f6201ef92791', 'Entertainment: Film', 'hard', 'Who directed Whiplash?', 'Damien Chazelle', ARRAY['Darren Aronofsky', 'Bennett Miller', 'Richard Linklater'])
ON CONFLICT (external_hash) DO NOTHING;

-- Harry Potter series
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('f0e944252460b6095f38190602511bc20c044a90', 'Entertainment: Film', 'easy', 'What sport is played on broomsticks in the Harry Potter films?', 'Quidditch', ARRAY['Quodpot', 'Gobstones', 'Wizard polo']),
  ('d2d1eb8c2cd36663f270a6c8a09900f5b62fccc5', 'Entertainment: Film', 'medium', 'Which Hogwarts house does the Sorting Hat place Harry in?', 'Gryffindor', ARRAY['Slytherin', 'Ravenclaw', 'Hufflepuff']),
  ('51ce096348b8208791cbf897966ca682ab2c3b8c', 'Entertainment: Film', 'hard', 'What is the core of Harry Potter''s wand?', 'Phoenix feather', ARRAY['Dragon heartstring', 'Unicorn hair', 'Thestral tail hair'])
ON CONFLICT (external_hash) DO NOTHING;

-- Pirates of the Caribbean
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('617be1c1b03d4bdc55bede4aacb05dad686548b4', 'Entertainment: Film', 'easy', 'Who plays Captain Jack Sparrow in Pirates of the Caribbean?', 'Johnny Depp', ARRAY['Orlando Bloom', 'Geoffrey Rush', 'Javier Bardem']),
  ('0424620c607e5b3fd825ce4243fb4788946456ab', 'Entertainment: Film', 'medium', 'What is the name of Jack Sparrow''s beloved ship?', 'The Black Pearl', ARRAY['The Flying Dutchman', 'The Interceptor', 'The Queen Anne''s Revenge']),
  ('488fd4be7081729c7efc36862e74bb5a47e3d1fc', 'Entertainment: Film', 'hard', 'Which villain in Dead Man''s Chest has a face covered in tentacles?', 'Davy Jones', ARRAY['Hector Barbossa', 'Blackbeard', 'Armando Salazar'])
ON CONFLICT (external_hash) DO NOTHING;

-- Avatar
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('f7446c2cc5522dac1d4c60fb6bdec0f1f48351ef', 'Entertainment: Film', 'easy', 'On which moon is Avatar set?', 'Pandora', ARRAY['Endor', 'Europa', 'Titan']),
  ('2de6ae7e5a006888350c56e2e2572e2caf81d166', 'Entertainment: Film', 'medium', 'What is the name of the blue native people in Avatar?', 'Na''vi', ARRAY['Kree', 'Skrulls', 'Asari']),
  ('8d7a8251130c6b56d148446493cb719201b8cbd9', 'Entertainment: Film', 'hard', 'What valuable mineral are humans mining in Avatar?', 'Unobtanium', ARRAY['Vibranium', 'Dilithium', 'Kyber'])
ON CONFLICT (external_hash) DO NOTHING;

-- Gladiator
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('e69530fe4c71182762c49d18e4daf02e32eaa60a', 'Entertainment: Film', 'easy', 'Who plays Maximus in Gladiator?', 'Russell Crowe', ARRAY['Mel Gibson', 'Gerard Butler', 'Brad Pitt']),
  ('a2d23c69ecbd0c4b84a8cb3b2321d35399da30b5', 'Entertainment: Film', 'medium', 'Which emperor, played by Joaquin Phoenix, is the villain of Gladiator?', 'Commodus', ARRAY['Caligula', 'Nero', 'Caracalla']),
  ('bd67151926b59bce05ffb08e6a13d4bfa73b4fd0', 'Entertainment: Film', 'hard', 'What is the name of Maximus''s gladiator trainer and owner, played by Oliver Reed?', 'Proximo', ARRAY['Gracchus', 'Juba', 'Quintus'])
ON CONFLICT (external_hash) DO NOTHING;

-- Shrek
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('dc7164836da205a62dd80a799fb0fdb9a5336419', 'Entertainment: Film', 'easy', 'What kind of creature is Shrek?', 'An ogre', ARRAY['A troll', 'A goblin', 'A giant']),
  ('a99091839b4afc4b75da1dbfde46aaf5f68f0b74', 'Entertainment: Film', 'medium', 'What is the name of the princess Shrek rescues?', 'Fiona', ARRAY['Aurora', 'Odette', 'Anastasia']),
  ('9df4560b2d242c016fe5799cd67088ec677ef2a7', 'Entertainment: Film', 'hard', 'What is the name of the short-tempered ruler who sends Shrek on his quest?', 'Lord Farquaad', ARRAY['King Harold', 'Prince Charming', 'Lord Maximus'])
ON CONFLICT (external_hash) DO NOTHING;

-- Finding Nemo
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('736b0b7e44cb3c314ddea9c4f512df8e6dd7d166', 'Entertainment: Film', 'easy', 'What kind of fish is Nemo?', 'Clownfish', ARRAY['Angelfish', 'Blue tang', 'Pufferfish']),
  ('9794c3d34fd3118afe6d08e3cb7f1fd62a806094', 'Entertainment: Film', 'medium', 'In which city is Nemo held in a dentist''s fish tank?', 'Sydney', ARRAY['Melbourne', 'Auckland', 'San Diego']),
  ('5aba2936b10b1d3b192fe96ce9c1000d1a828972', 'Entertainment: Film', 'hard', 'What is the name of the leader of the fish tank gang in Finding Nemo?', 'Gill', ARRAY['Bruce', 'Crush', 'Nigel'])
ON CONFLICT (external_hash) DO NOTHING;

-- The Incredibles
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('ce3aa6438383b3e3b6be814e0ca78a7edb622799', 'Entertainment: Film', 'easy', 'What is Mr. Incredible''s real name?', 'Bob Parr', ARRAY['Hal Jordan', 'Buddy Pine', 'Lucius Best']),
  ('8173a9848604c1a5747fa5d06998d53015582b71', 'Entertainment: Film', 'medium', 'What is the villain''s name in The Incredibles?', 'Syndrome', ARRAY['Screenslaver', 'The Underminer', 'Bomb Voyage']),
  ('31d4ce1f3e9108eb7a5d1fd6a3b062a96120969e', 'Entertainment: Film', 'hard', 'Who designs the superhero suits in The Incredibles?', 'Edna Mode', ARRAY['Mirage', 'Helen Parr', 'Winston Deavor'])
ON CONFLICT (external_hash) DO NOTHING;

-- Iron Man
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('0fb9e34774a17546a13d15299dd02e8fac093b3c', 'Entertainment: Film', 'easy', 'Who plays Tony Stark in Iron Man?', 'Robert Downey Jr.', ARRAY['Tom Cruise', 'Jon Favreau', 'Terrence Howard']),
  ('ea628b86807e144926b177d865fe92362640db6f', 'Entertainment: Film', 'medium', 'What is the name of Tony Stark''s AI assistant in Iron Man?', 'J.A.R.V.I.S.', ARRAY['F.R.I.D.A.Y.', 'E.D.I.T.H.', 'K.A.R.E.N.']),
  ('2e4549ffc847766be02211e8cfab7ad47caf2519', 'Entertainment: Film', 'hard', 'Who plays the villain Obadiah Stane in Iron Man?', 'Jeff Bridges', ARRAY['Mickey Rourke', 'Sam Rockwell', 'Guy Pearce'])
ON CONFLICT (external_hash) DO NOTHING;

-- Mean Girls
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('aedc5fbea8756fd8b8214e3a636a8808cdd266b1', 'Entertainment: Film', 'easy', 'What is the name of the popular clique in Mean Girls?', 'The Plastics', ARRAY['The Heathers', 'The Pink Ladies', 'The Bellas']),
  ('516a12f3045f84ddc0ae3fd62c11af9b69890edd', 'Entertainment: Film', 'medium', 'What is the name of the book full of insults in Mean Girls?', 'The Burn Book', ARRAY['The Slam Journal', 'The Black Book', 'The Roast Diary']),
  ('20e8eb3d4a2b7cc66d98d58f90f1f5a7baeb3996', 'Entertainment: Film', 'hard', 'On which day of the week do the girls wear pink in Mean Girls?', 'Wednesday', ARRAY['Monday', 'Tuesday', 'Friday'])
ON CONFLICT (external_hash) DO NOTHING;

-- The Devil Wears Prada
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('8f6033127ff8558a6e90f245f0fe93357d4ec7e2', 'Entertainment: Film', 'easy', 'In The Devil Wears Prada, what is the name of the fashion magazine?', 'Runway', ARRAY['Vogue', 'Catwalk', 'Elle']),
  ('926e77b0c696ea8251de3c3e4d10d7e6e9ca8c42', 'Entertainment: Film', 'medium', 'Which actress plays Andy Sachs in The Devil Wears Prada?', 'Anne Hathaway', ARRAY['Rachel McAdams', 'Kate Hudson', 'Jennifer Garner']),
  ('d923663ea03075c31b687a6a52004efc0bbb6a3b', 'Entertainment: Film', 'hard', 'What colour is the sweater in Miranda''s famous lecture in The Devil Wears Prada?', 'Cerulean', ARRAY['Turquoise', 'Lapis', 'Teal'])
ON CONFLICT (external_hash) DO NOTHING;

-- Twilight
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('5486e15fa17375c5d1346a1ded130e1484dc7c80', 'Entertainment: Film', 'easy', 'What kind of creature is Edward Cullen in Twilight?', 'A vampire', ARRAY['A werewolf', 'A ghost', 'A warlock']),
  ('1fddc41f8db6a553ce164fac8450ffb8cbdaab9b', 'Entertainment: Film', 'medium', 'In which rainy town is Twilight set?', 'Forks', ARRAY['Salem', 'Sunnydale', 'Mystic Falls']),
  ('736a0a4bba4bd9a53112725cffb73fce6f51086f', 'Entertainment: Film', 'hard', 'What sport do the Cullens play during thunderstorms in Twilight?', 'Baseball', ARRAY['Football', 'Lacrosse', 'Cricket'])
ON CONFLICT (external_hash) DO NOTHING;

-- Titanic
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('f3298fce6dd401d0ceab42733723440148033b67', 'Entertainment: Film', 'easy', 'Who plays Jack Dawson in Titanic?', 'Leonardo DiCaprio', ARRAY['Matt Damon', 'Brad Pitt', 'Johnny Depp']),
  ('9823aa7e3315058a9777ba66d1ee0f364b379b32', 'Entertainment: Film', 'medium', 'What is the name of the blue diamond necklace in Titanic?', 'Heart of the Ocean', ARRAY['Star of the Sea', 'The Blue Hope', 'Tear of Neptune']),
  ('5f2df68d6010a7bc4cea59232ce0f20d2fd15338', 'Entertainment: Film', 'hard', 'Who sings "My Heart Will Go On" from Titanic?', 'Celine Dion', ARRAY['Whitney Houston', 'Mariah Carey', 'Enya'])
ON CONFLICT (external_hash) DO NOTHING;

-- Pulp Fiction
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('a8c16b8d3a0be29595303b7f1ffc28e57f95dd73', 'Entertainment: Film', 'easy', 'Who directed Pulp Fiction?', 'Quentin Tarantino', ARRAY['Martin Scorsese', 'Guy Ritchie', 'The Coen brothers']),
  ('853fd57883e3dbb24089ae8c540da16f6c94e43e', 'Entertainment: Film', 'medium', 'What is the name of Samuel L. Jackson''s character in Pulp Fiction?', 'Jules Winnfield', ARRAY['Vincent Vega', 'Butch Coolidge', 'Marsellus Wallace']),
  ('0b5abe2d531bac429c8bd049e233625b4a56d806', 'Entertainment: Film', 'hard', 'What is the name of the retro restaurant where Vincent and Mia have dinner in Pulp Fiction?', 'Jack Rabbit Slim''s', ARRAY['The Hawthorne Grill', 'Big Kahuna Diner', 'Sally LeRoy''s'])
ON CONFLICT (external_hash) DO NOTHING;

-- Forrest Gump
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('c64d95b83d7b9a83034f3f0ad22c37617b83636a', 'Entertainment: Film', 'easy', 'Who plays Forrest Gump?', 'Tom Hanks', ARRAY['Robin Williams', 'Kevin Costner', 'Bill Murray']),
  ('227606e8a0e5cf5075914e21aec87263cefeb7ad', 'Entertainment: Film', 'medium', 'According to Forrest''s mama, life is like what?', 'A box of chocolates', ARRAY['A bag of feathers', 'A long river', 'A game of ping-pong']),
  ('fc26a80ab102687207da0fc9b78f7efb8624be5a', 'Entertainment: Film', 'hard', 'What is the name of Forrest''s army friend who dreams of shrimping?', 'Bubba', ARRAY['Lieutenant Dan', 'Curtis', 'Dallas'])
ON CONFLICT (external_hash) DO NOTHING;

-- Fight Club
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('1e0b6899d35fcc4b8817bb8c0fa7a4a0152bf5e8', 'Entertainment: Film', 'easy', 'Which actor plays Tyler Durden in Fight Club?', 'Brad Pitt', ARRAY['Edward Norton', 'Jared Leto', 'Christian Bale']),
  ('3f601f8ed6e7977ba4a66d6ab5b7e438dd36700d', 'Entertainment: Film', 'medium', 'What product does Tyler Durden make and sell in Fight Club?', 'Soap', ARRAY['Candles', 'Perfume', 'Toothpaste']),
  ('0e64b0a55e6d0d1db48275dc819cc163b6c222f6', 'Entertainment: Film', 'hard', 'Who directed Fight Club?', 'David Fincher', ARRAY['Danny Boyle', 'Christopher Nolan', 'Oliver Stone'])
ON CONFLICT (external_hash) DO NOTHING;

-- The Shawshank Redemption
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('7f6eb0eacf0f1debc9f9e0641d3e43b7c567f482', 'Entertainment: Film', 'easy', 'Who narrates The Shawshank Redemption?', 'Red', ARRAY['Andy', 'Warden Norton', 'Brooks']),
  ('024585da5b72989dba0aed6c5807078b51da6d9f', 'Entertainment: Film', 'medium', 'Which author wrote the story The Shawshank Redemption is based on?', 'Stephen King', ARRAY['John Grisham', 'Elmore Leonard', 'Truman Capote']),
  ('dbad186a1fcb3fcef8435db5e1a16a9031faa06d', 'Entertainment: Film', 'hard', 'In which Mexican town does Andy plan to live in The Shawshank Redemption?', 'Zihuatanejo', ARRAY['Acapulco', 'Puerto Vallarta', 'Mazatlán'])
ON CONFLICT (external_hash) DO NOTHING;

-- The Lion King
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('c4dc847d622fe46bc6b33d54eff015d31372f26e', 'Entertainment: Film', 'easy', 'What is the name of the young lion hero in The Lion King?', 'Simba', ARRAY['Mufasa', 'Kovu', 'Kion']),
  ('5c272821fcc1855f24f5ffc9254b9a80b2114ea5', 'Entertainment: Film', 'medium', 'What phrase do Timon and Pumbaa teach Simba?', 'Hakuna Matata', ARRAY['Carpe Diem', 'Ohana', 'Bibbidi Bobbidi Boo']),
  ('0c227599d67a30f641338d07153ceafb2aeae4da', 'Entertainment: Film', 'hard', 'Who voiced Scar in the 1994 film The Lion King?', 'Jeremy Irons', ARRAY['Alan Rickman', 'Christopher Lee', 'Tim Curry'])
ON CONFLICT (external_hash) DO NOTHING;

-- Toy Story
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('072ea8f899d49ed9d35314806501128ce8c1c317', 'Entertainment: Film', 'easy', 'What is the name of the cowboy doll in Toy Story?', 'Woody', ARRAY['Jessie', 'Rex', 'Hamm']),
  ('6dec4561770cd9713b2f01c8628954380b45e34b', 'Entertainment: Film', 'medium', 'Who voices Buzz Lightyear in the original Toy Story?', 'Tim Allen', ARRAY['Tom Hanks', 'Billy Crystal', 'John Goodman']),
  ('926f6633f6ac472b27384c1430812a9ff2369c03', 'Entertainment: Film', 'hard', 'What is the name of the destructive boy next door in Toy Story?', 'Sid', ARRAY['Andy', 'Al', 'Zurg'])
ON CONFLICT (external_hash) DO NOTHING;

-- Back to the Future
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('8688da5089a05d88968f047eb6aaaddc828492ea', 'Entertainment: Film', 'easy', 'What kind of car is the time machine in Back to the Future?', 'DeLorean', ARRAY['Mustang', 'Corvette', 'Porsche']),
  ('4407c666827d75719164ae27ce3f9e48d73b4ce3', 'Entertainment: Film', 'medium', 'To which year does Marty McFly first travel in Back to the Future?', '1955', ARRAY['1945', '1965', '1975']),
  ('3b4c0a4aa725c59032e27ce9b0951026912d6759', 'Entertainment: Film', 'hard', 'How much power, in gigawatts, does the flux capacitor need in Back to the Future?', '1.21', ARRAY['2.21', '1.12', '12.1'])
ON CONFLICT (external_hash) DO NOTHING;

-- E.T.
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('7d5ce79a611414e2857ab7ec4f1e43da2a83f5c6', 'Entertainment: Film', 'easy', 'What does E.T. famously want to do?', 'Phone home', ARRAY['Fly away', 'Go to school', 'Make friends']),
  ('5d48e8e597e8dd2b62433afaacc4eb3a971302b1', 'Entertainment: Film', 'medium', 'What candy does Elliott use to lure E.T.?', 'Reese''s Pieces', ARRAY['M&M''s', 'Skittles', 'Jelly beans']),
  ('773c43513902e9ccc59fdaaba6ee3d0686f58948', 'Entertainment: Film', 'hard', 'Which young actress played Gertie in E.T.?', 'Drew Barrymore', ARRAY['Christina Ricci', 'Kirsten Dunst', 'Heather O''Rourke'])
ON CONFLICT (external_hash) DO NOTHING;

-- Home Alone
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('ada9e9a7cb00275e817f2f006641b06bf619cf9e', 'Entertainment: Film', 'easy', 'What is the name of the boy left behind in Home Alone?', 'Kevin', ARRAY['Buzz', 'Fuller', 'Mitch']),
  ('23c0623edde0472dad75f687bec3fd3f9d4e1fd4', 'Entertainment: Film', 'medium', 'To which city does Kevin''s family fly in Home Alone?', 'Paris', ARRAY['London', 'Rome', 'Madrid']),
  ('aeec41e58932e74e95f6308780ae129d638d97f5', 'Entertainment: Film', 'hard', 'What do the burglars in Home Alone call themselves?', 'The Wet Bandits', ARRAY['The Sticky Bandits', 'The Night Owls', 'The Holiday Crooks'])
ON CONFLICT (external_hash) DO NOTHING;

-- Inglourious Basterds
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('8a6467c5f6890b75f6b88a88ab62986f38312f8a', 'Entertainment: Film', 'easy', 'Which actor leads the Basterds as Lt. Aldo Raine in Inglourious Basterds?', 'Brad Pitt', ARRAY['Eli Roth', 'Michael Fassbender', 'Til Schweiger']),
  ('c1fab1a571881e86f0b66b2880e44f72bc8ecc26', 'Entertainment: Film', 'medium', 'Who won an Oscar for playing Hans Landa in Inglourious Basterds?', 'Christoph Waltz', ARRAY['Daniel Brühl', 'August Diehl', 'Michael Fassbender']),
  ('ddff66bb8fde73fc6b091d5a34a505e66d858a7a', 'Entertainment: Film', 'hard', 'What is the name of the cinema owner seeking revenge in Inglourious Basterds?', 'Shosanna', ARRAY['Bridget', 'Francesca', 'Greta'])
ON CONFLICT (external_hash) DO NOTHING;

-- Legally Blonde
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('c8748330f6186a86ef6ded834670090ecb5b04ef', 'Entertainment: Film', 'easy', 'Which actress plays Elle Woods in Legally Blonde?', 'Reese Witherspoon', ARRAY['Cameron Diaz', 'Alicia Silverstone', 'Kate Hudson']),
  ('c1381c620f371ebd5cae12f8eca4dd27982ece1c', 'Entertainment: Film', 'medium', 'Which law school does Elle Woods attend in Legally Blonde?', 'Harvard', ARRAY['Yale', 'Stanford', 'Columbia']),
  ('59e65e80ead9da4d6c0031035baabac196c7856a', 'Entertainment: Film', 'hard', 'What is the name of Elle Woods''s chihuahua?', 'Bruiser', ARRAY['Tinkerbell', 'Princess', 'Peanut'])
ON CONFLICT (external_hash) DO NOTHING;

-- Pride and Prejudice
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('e0b97b74db0265966cc4b6aeb429c9171413a205', 'Entertainment: Film', 'easy', 'Who is the author of Pride and Prejudice?', 'Jane Austen', ARRAY['Charlotte Brontë', 'Emily Brontë', 'George Eliot']),
  ('02b7a2d038a4ff8f83026ff96bf11574a7233b26', 'Entertainment: Film', 'medium', 'Who plays Elizabeth Bennet in the 2005 film Pride & Prejudice?', 'Keira Knightley', ARRAY['Kate Winslet', 'Emma Thompson', 'Carey Mulligan']),
  ('5ddca0ef5f2a45454b1164052befe5217d0aa2cf', 'Entertainment: Film', 'hard', 'What is the name of Mr. Darcy''s estate in Pride and Prejudice?', 'Pemberley', ARRAY['Netherfield', 'Longbourn', 'Rosings'])
ON CONFLICT (external_hash) DO NOTHING;

-- Knives Out
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('bc1711636592bcdef90cf59602c07ad1bf7e2683', 'Entertainment: Film', 'easy', 'Who plays detective Benoit Blanc in Knives Out?', 'Daniel Craig', ARRAY['Hugh Grant', 'Kenneth Branagh', 'Chris Evans']),
  ('bd7d017d07c23f5467c04ddd2f5a082c827ceca0', 'Entertainment: Film', 'medium', 'What happens to Marta when she tells a lie in Knives Out?', 'She vomits', ARRAY['She sneezes', 'She faints', 'She gets hiccups']),
  ('8dc87a0d91408a2aacef71b9037da2bd3b29466e', 'Entertainment: Film', 'hard', 'What was the profession of Harlan Thrombey, the victim in Knives Out?', 'Mystery novelist', ARRAY['Art dealer', 'Film producer', 'Retired judge'])
ON CONFLICT (external_hash) DO NOTHING;

-- Before trilogy
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('b566b98aaa73af1a11618bccd2cef1133ff7dc83', 'Entertainment: Film', 'easy', 'Which two actors star in the Before trilogy?', 'Ethan Hawke and Julie Delpy', ARRAY['Tom Hanks and Meg Ryan', 'Ryan Gosling and Rachel McAdams', 'Hugh Grant and Andie MacDowell']),
  ('34305b4b189b5daf2699ad4bdec224c7a79a479e', 'Entertainment: Film', 'medium', 'In which city do Jesse and Céline spend the night in Before Sunrise?', 'Vienna', ARRAY['Paris', 'Prague', 'Budapest']),
  ('dd1596511b205db4f9ff499e45070e4196a2f20b', 'Entertainment: Film', 'hard', 'In which country is Before Midnight set?', 'Greece', ARRAY['Italy', 'Spain', 'Croatia'])
ON CONFLICT (external_hash) DO NOTHING;

-- 12 Angry Men
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('da48403ca20dde0c069dc38c7ea22e71bba70e21', 'Entertainment: Film', 'easy', 'In 12 Angry Men, who are the twelve men?', 'Jurors', ARRAY['Prisoners', 'Soldiers', 'Lawyers']),
  ('2f7afc510fd5a85528daf438433527f5fb1e02a9', 'Entertainment: Film', 'medium', 'Which actor plays Juror 8 in the 1957 film 12 Angry Men?', 'Henry Fonda', ARRAY['James Stewart', 'Gregory Peck', 'Humphrey Bogart']),
  ('7f4156167cb7dbce5700a90c6afd850e64f036d7', 'Entertainment: Film', 'hard', 'Who directed the 1957 film 12 Angry Men?', 'Sidney Lumet', ARRAY['Billy Wilder', 'Elia Kazan', 'Otto Preminger'])
ON CONFLICT (external_hash) DO NOTHING;

-- Good Will Hunting
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('61ead9aa31ffccd80ad72b0a95516916cad7eff8', 'Entertainment: Film', 'easy', 'Who plays Will Hunting in Good Will Hunting?', 'Matt Damon', ARRAY['Ben Affleck', 'Casey Affleck', 'Leonardo DiCaprio']),
  ('6570514b19888b8e1f74033f986b75b2bd8334f2', 'Entertainment: Film', 'medium', 'Who won an Oscar for playing the therapist Sean in Good Will Hunting?', 'Robin Williams', ARRAY['Stellan Skarsgård', 'Robert De Niro', 'Anthony Hopkins']),
  ('99e7b8ab914f1001fe35a0bdc314f900b6e5171a', 'Entertainment: Film', 'hard', 'What is Will''s job at MIT at the start of Good Will Hunting?', 'Janitor', ARRAY['Cook', 'Security guard', 'Librarian'])
ON CONFLICT (external_hash) DO NOTHING;

-- Dead Poets Society
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('2602655ca74717e0acde106615888dd8d7b51000', 'Entertainment: Film', 'easy', 'Who plays the teacher John Keating in Dead Poets Society?', 'Robin Williams', ARRAY['Kevin Kline', 'Robert Sean Leonard', 'Richard Dreyfuss']),
  ('1adbbca75b3497cbb0575d5f516e0144e9632a72', 'Entertainment: Film', 'medium', 'Which Latin phrase meaning "seize the day" does Keating teach?', 'Carpe diem', ARRAY['Veni vidi vici', 'Memento mori', 'Alea iacta est']),
  ('8e1dca8245e71c3373df0df29010a9e28fcf2202', 'Entertainment: Film', 'hard', 'What is the name of the boarding school in Dead Poets Society?', 'Welton Academy', ARRAY['St. Benedict''s', 'Rushmore Academy', 'Eton College'])
ON CONFLICT (external_hash) DO NOTHING;

-- About Time
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('28031d27b83daac1d67fa89b119a5b691754d054', 'Entertainment: Film', 'easy', 'What special ability does Tim discover in About Time?', 'Time travel', ARRAY['Mind reading', 'Invisibility', 'Seeing the future']),
  ('aff7e2f792ca9b9247fa6c82eb03990883b7efd6', 'Entertainment: Film', 'medium', 'Who plays Tim in About Time?', 'Domhnall Gleeson', ARRAY['Eddie Redmayne', 'Andrew Garfield', 'James McAvoy']),
  ('7994c1d9331a9e8a7409de4bcd8cd0869f1ce909', 'Entertainment: Film', 'hard', 'Who directed About Time?', 'Richard Curtis', ARRAY['Nora Ephron', 'Joe Wright', 'Roger Michell'])
ON CONFLICT (external_hash) DO NOTHING;

-- The Sheep Detectives
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('c1e5fe2aab4b005a984404a7d18adc38cb7026e7', 'Entertainment: Film', 'easy', 'Which animals solve the mystery in The Sheep Detectives?', 'Sheep', ARRAY['Goats', 'Pigs', 'Ducks']),
  ('29183df6977e8480e48ab5ce59f157c4692aa7b1', 'Entertainment: Film', 'medium', 'Who plays the shepherd George in The Sheep Detectives?', 'Hugh Jackman', ARRAY['Hugh Grant', 'Hugh Laurie', 'Colin Firth']),
  ('693c49608016e597fe349ca1d483fdb83fa365a5', 'Entertainment: Film', 'hard', 'Which Leonie Swann novel is The Sheep Detectives based on?', 'Three Bags Full', ARRAY['The Silent Flock', 'Wool and Peace', 'Black Sheep Down'])
ON CONFLICT (external_hash) DO NOTHING;

-- Notting Hill
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('6ee646caf83fd0dd3fe353517b19e92730ddcd85', 'Entertainment: Film', 'easy', 'In which city is Notting Hill set?', 'London', ARRAY['Dublin', 'Edinburgh', 'Manchester']),
  ('29115adee54614c7cf8316864d942f4f1a5a204f', 'Entertainment: Film', 'medium', 'Who plays the film star Anna Scott in Notting Hill?', 'Julia Roberts', ARRAY['Sandra Bullock', 'Meg Ryan', 'Andie MacDowell']),
  ('19294e357caf3f09ed7278b5757ebab4b723417a', 'Entertainment: Film', 'hard', 'What kind of bookshop does William run in Notting Hill?', 'A travel bookshop', ARRAY['A poetry bookshop', 'A comic bookshop', 'A cookery bookshop'])
ON CONFLICT (external_hash) DO NOTHING;

-- Begin Again
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('4e5c4548637a49c26fe98999e8868299d342823e', 'Entertainment: Film', 'easy', 'Who plays the songwriter Gretta in Begin Again?', 'Keira Knightley', ARRAY['Carey Mulligan', 'Emma Stone', 'Anne Hathaway']),
  ('5f0571c5283611fb5a2768ae7dad411d9a2450fd', 'Entertainment: Film', 'medium', 'In which city is Begin Again mainly set?', 'New York', ARRAY['London', 'Nashville', 'Los Angeles']),
  ('1576410e2a702b4d7890292759af61481da28f8a', 'Entertainment: Film', 'hard', 'Which Maroon 5 singer plays Dave in Begin Again?', 'Adam Levine', ARRAY['James Valentine', 'Harry Styles', 'John Mayer'])
ON CONFLICT (external_hash) DO NOTHING;

-- Aftersun
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('1f4b46d3df51fe205568a1aa72b5dc55fcef9099', 'Entertainment: Film', 'easy', 'In Aftersun, Sophie is on holiday with which family member?', 'Her father', ARRAY['Her mother', 'Her grandmother', 'Her brother']),
  ('94cd429f88ea155b27cf9f42ca4aa0c9f08ac329', 'Entertainment: Film', 'medium', 'In which country is the holiday in Aftersun?', 'Turkey', ARRAY['Spain', 'Greece', 'Portugal']),
  ('3618b31957175008eebc97645b84b2807e2583b0', 'Entertainment: Film', 'hard', 'Which actor was Oscar-nominated for playing Calum in Aftersun?', 'Paul Mescal', ARRAY['Andrew Scott', 'Josh O''Connor', 'Barry Keoghan'])
ON CONFLICT (external_hash) DO NOTHING;

-- The Grand Budapest Hotel
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('6d96ace00f128088c5b43f769bc5e7a733b7440f', 'Entertainment: Film', 'easy', 'Who directed The Grand Budapest Hotel?', 'Wes Anderson', ARRAY['Tim Burton', 'Wim Wenders', 'Sam Mendes']),
  ('a8c3460f415c03faf522ea548d99cd6569350f14', 'Entertainment: Film', 'medium', 'Who plays the concierge M. Gustave in The Grand Budapest Hotel?', 'Ralph Fiennes', ARRAY['Jude Law', 'Adrien Brody', 'Bill Murray']),
  ('409699ad7879081262a033d04cd9ef24830234aa', 'Entertainment: Film', 'hard', 'What is the name of the painting at the centre of the plot in The Grand Budapest Hotel?', 'Boy with Apple', ARRAY['Girl with a Pearl Earring', 'Man with Keys', 'Lady with Lilies'])
ON CONFLICT (external_hash) DO NOTHING;

-- (500) Days of Summer
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('2ee31669264fd689cc166380ad5178d5239819b7', 'Entertainment: Film', 'easy', 'Who plays Summer in (500) Days of Summer?', 'Zooey Deschanel', ARRAY['Emma Stone', 'Rachel Bilson', 'Ellen Page']),
  ('9e43d01cba8894d95b392318a90d484f02ca3425', 'Entertainment: Film', 'medium', 'What is Tom''s job in (500) Days of Summer?', 'Greeting card writer', ARRAY['Radio host', 'Wedding planner', 'Bookseller']),
  ('d4b63074d66bbe416507354f6adaf5437a80fc51', 'Entertainment: Film', 'hard', 'What did Tom study to be before his job in (500) Days of Summer?', 'Architect', ARRAY['Lawyer', 'Painter', 'Engineer'])
ON CONFLICT (external_hash) DO NOTHING;

-- Aladdin
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('4e4acc32c9cadce7c14f182dd6b61df4a36e9628', 'Entertainment: Film', 'easy', 'What is the name of Aladdin''s monkey?', 'Abu', ARRAY['Iago', 'Rajah', 'Raja Jr.']),
  ('b2c40c71219fef2e9c0da3203c73ca4e546eb22b', 'Entertainment: Film', 'medium', 'Who plays the Genie in the 2019 live-action Aladdin?', 'Will Smith', ARRAY['Kevin Hart', 'Dwayne Johnson', 'Jamie Foxx']),
  ('ff8c629ffaba0b7e898327eec1aec78483ca58f8', 'Entertainment: Film', 'hard', 'What is the name of Princess Jasmine''s tiger?', 'Rajah', ARRAY['Shere Khan', 'Sultan', 'Cyrus'])
ON CONFLICT (external_hash) DO NOTHING;

-- Mamma Mia!
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('4f295bae595bdd94c99e0f2b96381c6d5e93c59c', 'Entertainment: Film', 'easy', 'Whose songs are featured in Mamma Mia!?', 'ABBA', ARRAY['Queen', 'Bee Gees', 'Fleetwood Mac']),
  ('7de1bd8cf6b31e4c53e5f5890e9cbc33b45b2bf4', 'Entertainment: Film', 'medium', 'Who plays Donna in Mamma Mia!?', 'Meryl Streep', ARRAY['Julie Walters', 'Christine Baranski', 'Cher']),
  ('81d4b23438135c4b7e4b73da572f286dfebac5f1', 'Entertainment: Film', 'hard', 'How many possible fathers does Sophie invite to her wedding in Mamma Mia!?', 'Three', ARRAY['Two', 'Four', 'Five'])
ON CONFLICT (external_hash) DO NOTHING;

-- The Hundred-Foot Journey
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('2081dae6057444ca2c986fd7c762506f9ebfd98a', 'Entertainment: Film', 'easy', 'In The Hundred-Foot Journey, a family from which country opens a restaurant in France?', 'India', ARRAY['Lebanon', 'Morocco', 'China']),
  ('7e6e314161c383940ca4278798d2b242772b5155', 'Entertainment: Film', 'medium', 'Who plays the restaurant owner Madame Mallory in The Hundred-Foot Journey?', 'Helen Mirren', ARRAY['Judi Dench', 'Maggie Smith', 'Juliette Binoche']),
  ('c9446f0bb5b8df1ca76cc62658ad905bf17e5330', 'Entertainment: Film', 'hard', 'What is the name of the young chef at the centre of The Hundred-Foot Journey?', 'Hassan', ARRAY['Sanjay', 'Ravi', 'Arjun'])
ON CONFLICT (external_hash) DO NOTHING;

-- The Divergent series
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('1b519a71fb67c638d839a962e91c391a0ea1853d', 'Entertainment: Film', 'easy', 'Who plays Tris in the Divergent films?', 'Shailene Woodley', ARRAY['Jennifer Lawrence', 'Kaya Scodelario', 'Lily Collins']),
  ('a3372a968d5834ae24e442ff23acc61b9300fa2a', 'Entertainment: Film', 'medium', 'Which faction does Tris choose in Divergent?', 'Dauntless', ARRAY['Amity', 'Candor', 'Erudite']),
  ('74713897416da233b2eaef2f4bcebdc9157fe654', 'Entertainment: Film', 'hard', 'Which faction is Tris born into in Divergent?', 'Abnegation', ARRAY['Dauntless', 'Erudite', 'Candor'])
ON CONFLICT (external_hash) DO NOTHING;

-- The Banshees of Inisherin
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('87ca64319cb07d7449724f4ed1eaf3a766db5da3', 'Entertainment: Film', 'easy', 'In which country is The Banshees of Inisherin set?', 'Ireland', ARRAY['Scotland', 'Wales', 'Iceland']),
  ('5f12855d2e797d4777d65e4a6fc68d381698c8a9', 'Entertainment: Film', 'medium', 'Who plays Pádraic in The Banshees of Inisherin?', 'Colin Farrell', ARRAY['Brendan Gleeson', 'Barry Keoghan', 'Cillian Murphy']),
  ('12d4363e6b23c61933bad9bc9235b1191bb60985', 'Entertainment: Film', 'hard', 'What is the name of Pádraic''s beloved miniature donkey?', 'Jenny', ARRAY['Molly', 'Daisy', 'Rosie'])
ON CONFLICT (external_hash) DO NOTHING;

-- Hachi: A Dog's Tale
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('725208b0f788460286df03d522cca80381b42aba', 'Entertainment: Film', 'easy', 'What breed of dog is Hachi?', 'Akita', ARRAY['Shiba Inu', 'Husky', 'Samoyed']),
  ('9bb0cc5241932387370755dd908cca7a7dae1ab9', 'Entertainment: Film', 'medium', 'Who plays the professor who adopts Hachi in Hachi: A Dog''s Tale?', 'Richard Gere', ARRAY['Kevin Costner', 'Harrison Ford', 'Robin Williams']),
  ('8cb05e10e6dfce2079e515e4cefff61c026f805a', 'Entertainment: Film', 'hard', 'Where does Hachi keep waiting for his owner?', 'At a train station', ARRAY['At a bus stop', 'At the university gate', 'At a harbour'])
ON CONFLICT (external_hash) DO NOTHING;

-- He's Just Not That Into You
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('4836150843b2259956717813c5a56c5a1d8387e5', 'Entertainment: Film', 'easy', 'He''s Just Not That Into You is mainly which kind of film?', 'Romantic comedy', ARRAY['Horror', 'Western', 'Musical']),
  ('29a99bead7ba86e5858ef3be53ce359931f3d315', 'Entertainment: Film', 'medium', 'Which actress plays Gigi in He''s Just Not That Into You?', 'Ginnifer Goodwin', ARRAY['Jennifer Aniston', 'Drew Barrymore', 'Scarlett Johansson']),
  ('5a8ad8eaecf1385cd2dc6d44d043a1a0e1dfe229', 'Entertainment: Film', 'hard', 'In which city is He''s Just Not That Into You set?', 'Baltimore', ARRAY['Boston', 'Chicago', 'Seattle'])
ON CONFLICT (external_hash) DO NOTHING;

-- No Reservations
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('7664dcdf24f3040ddb4cdd35b2a4a448d4fabb2a', 'Entertainment: Film', 'easy', 'What is Kate''s profession in No Reservations?', 'Chef', ARRAY['Lawyer', 'Doctor', 'Architect']),
  ('bd272b7e515b5b905f7dcd362d3b2ef1cba7ac59', 'Entertainment: Film', 'medium', 'Who plays Kate in No Reservations?', 'Catherine Zeta-Jones', ARRAY['Julia Roberts', 'Sandra Bullock', 'Jennifer Lopez']),
  ('c2ca1f59681ecca506782ed9b5963b1e78d1d623', 'Entertainment: Film', 'hard', 'Which actor plays Nick, the sous-chef in No Reservations?', 'Aaron Eckhart', ARRAY['Gerard Butler', 'Mark Ruffalo', 'Patrick Dempsey'])
ON CONFLICT (external_hash) DO NOTHING;

-- Crazy, Stupid, Love
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('38d36d07b967fbe0779c30ae3987ed7d31db13ed', 'Entertainment: Film', 'easy', 'Who plays the smooth-talking Jacob in Crazy, Stupid, Love?', 'Ryan Gosling', ARRAY['Bradley Cooper', 'Ryan Reynolds', 'Channing Tatum']),
  ('953cf79223fd1e62c8a45d98068c483563b431f6', 'Entertainment: Film', 'medium', 'Who plays Cal, the husband facing divorce in Crazy, Stupid, Love?', 'Steve Carell', ARRAY['Paul Rudd', 'Will Ferrell', 'Jim Carrey']),
  ('4531f72ad0c634a413ac2c2944fb19bea7810586', 'Entertainment: Film', 'hard', 'Which film''s famous lift does Jacob use as his signature move in Crazy, Stupid, Love?', 'Dirty Dancing', ARRAY['Grease', 'Footloose', 'Flashdance'])
ON CONFLICT (external_hash) DO NOTHING;

-- Fantastic Mr. Fox
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('184dab81e4b6aa1a465e5dc62159740b4756372b', 'Entertainment: Film', 'easy', 'Who voices Mr. Fox in Fantastic Mr. Fox?', 'George Clooney', ARRAY['Bill Murray', 'Brad Pitt', 'Owen Wilson']),
  ('79110563770bab73de54f5fe4216d6df00f55512', 'Entertainment: Film', 'medium', 'Who wrote the book Fantastic Mr. Fox is based on?', 'Roald Dahl', ARRAY['Beatrix Potter', 'E. B. White', 'C. S. Lewis']),
  ('b21a71d58cc8a1a4d42e83ab502f128eb00648b3', 'Entertainment: Film', 'hard', 'What are the names of the three farmers in Fantastic Mr. Fox?', 'Boggis, Bunce and Bean', ARRAY['Biggs, Barnes and Burt', 'Bloggs, Bates and Bray', 'Bumble, Binns and Boyle'])
ON CONFLICT (external_hash) DO NOTHING;

-- The Lego Batman Movie
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('49f664bfd0c891f6f3cb6c463fd821f1c738353d', 'Entertainment: Film', 'easy', 'Which actor voices Batman in The Lego Batman Movie?', 'Will Arnett', ARRAY['Chris Pratt', 'Michael Keaton', 'Seth Rogen']),
  ('f1cecdaeb4ee33c95f15a9d5d38e4e3e13e90326', 'Entertainment: Film', 'medium', 'Who does Batman adopt in The Lego Batman Movie?', 'Dick Grayson', ARRAY['Jason Todd', 'Tim Drake', 'Damian Wayne']),
  ('cf5831a8605945f4439674f83edecc048fdafb20', 'Entertainment: Film', 'hard', 'Who voices the Joker in The Lego Batman Movie?', 'Zach Galifianakis', ARRAY['Mark Hamill', 'Jack Black', 'Nick Offerman'])
ON CONFLICT (external_hash) DO NOTHING;

-- How to Lose a Guy in 10 Days
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('95261257b3cca45708f1d6c4751dce7e58940d99', 'Entertainment: Film', 'easy', 'Which actress stars opposite Matthew McConaughey in How to Lose a Guy in 10 Days?', 'Kate Hudson', ARRAY['Reese Witherspoon', 'Jennifer Garner', 'Cameron Diaz']),
  ('ccaa5fd016b08f799747f60d96593b9dfe9cce7f', 'Entertainment: Film', 'medium', 'What is Andie''s job in How to Lose a Guy in 10 Days?', 'Magazine writer', ARRAY['TV presenter', 'Teacher', 'Lawyer']),
  ('5fb2231681ac60c873d7c6248118a04145c6f0a2', 'Entertainment: Film', 'hard', 'What name does Andie give the fern in How to Lose a Guy in 10 Days?', 'Our love fern', ARRAY['Fernando', 'Little Ben', 'The commitment plant'])
ON CONFLICT (external_hash) DO NOTHING;

-- 10 Things I Hate About You
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('be3f8612ffa7d96b5cabfe1eb31d4d2b76b29096', 'Entertainment: Film', 'easy', 'Which Shakespeare play inspired 10 Things I Hate About You?', 'The Taming of the Shrew', ARRAY['Much Ado About Nothing', 'Twelfth Night', 'As You Like It']),
  ('d5794f903196e2cb431f148ceeb73e81d9eeba6d', 'Entertainment: Film', 'medium', 'Who plays Patrick Verona in 10 Things I Hate About You?', 'Heath Ledger', ARRAY['Joseph Gordon-Levitt', 'Freddie Prinze Jr.', 'Josh Hartnett']),
  ('494a9cf12c14452857b52364157df9d98b7db9da', 'Entertainment: Film', 'hard', 'What song does Patrick sing to Kat from the stadium bleachers in 10 Things I Hate About You?', 'Can''t Take My Eyes Off You', ARRAY['I Want You to Want Me', 'Cruel to Be Kind', 'My Girl'])
ON CONFLICT (external_hash) DO NOTHING;

-- The Pursuit of Happyness
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers) VALUES
  ('e0fa2843978b706e93eb5e6c3c89f945f025cf30', 'Entertainment: Film', 'easy', 'Who stars as Chris Gardner in The Pursuit of Happyness?', 'Will Smith', ARRAY['Denzel Washington', 'Jamie Foxx', 'Forest Whitaker']),
  ('7c116e51c7553a018a4700f79637f546cf5b9533', 'Entertainment: Film', 'medium', 'Who plays Chris Gardner''s son in The Pursuit of Happyness?', 'Jaden Smith', ARRAY['Tyler James Williams', 'Khleo Thomas', 'Caleb McLaughlin']),
  ('4c13ddfe5e27815b5b3e6d3b168b20494bb09e20', 'Entertainment: Film', 'hard', 'What career does Chris Gardner pursue through an internship in The Pursuit of Happyness?', 'Stockbroker', ARRAY['Lawyer', 'Real estate agent', 'Car salesman'])
ON CONFLICT (external_hash) DO NOTHING;

COMMIT;
