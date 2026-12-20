
/* =====================================================================
   PLAYER DATA — isolated, plain data only.
   Squad row format: [name, positions ("RW/ST"), age, rating]
   buildDatabase() expands each row to { id, name, club, positions[], age, rating }.
   Add a new league (e.g. Champions League) as another key under `leagues`.
   confidence: 'høy' | 'middels' | 'lav' (how sure we are the squad is current)
   ===================================================================== */
const PLAYER_DATA = {
  meta: {
    audited: 'all', // all 20 squads checked against Transfermarkt 26/27, Dec 2026
    note: 'All 20 squads checked against Transfermarkt for 2026/27 (December 2026). Ratings are estimates; new players are rated from market value and age.',
  },
  leagues: {
    PL: { name: 'Premier League', season: '2026/27', clubs: [] },
  },
};

/* ---------- Chunk 1: ARS, AVL, BOU, BRE, BHA ----------
   Squads follow Transfermarkt 26/27 (Dec 2026). */
PLAYER_DATA.leagues.PL.clubs.push(
  { id: 'ARS', name: 'Arsenal', short: 'ARS', colors: ['#EF0107', '#ffffff'], confidence: 'høy', squad: [
    ['David Raya', 'GK', 31, 87], ['Kepa Arrizabalaga', 'GK', 32, 78], ['Illan Meslier', 'GK', 26, 74],
    ['William Saliba', 'CB', 25, 88], ['Gabriel Magalhães', 'CB', 28, 88], ['Ezri Konsa', 'CB/RB', 29, 83],
    ['Jurriën Timber', 'RB/CB', 25, 84], ['Ben White', 'RB/CB', 29, 81], ['Riccardo Calafiori', 'LB/CB', 24, 81],
    ['Piero Hincapié', 'LB/CB', 24, 82], ['Cristhian Mosquera', 'CB/RB', 22, 78], ['Myles Lewis-Skelly', 'LB/CDM', 20, 76],
    ['Declan Rice', 'CDM/CM', 27, 88], ['Martín Zubimendi', 'CDM', 27, 86], ['Bruno Guimarães', 'CM/CDM', 29, 87],
    ['Martin Ødegaard', 'CAM/CM', 27, 85], ['Mikel Merino', 'CM/ST', 30, 81], ['Eberechi Eze', 'CAM/LW', 28, 84],
    ['Bukayo Saka', 'RW', 25, 88], ['Noni Madueke', 'RW/LW', 24, 81], ['Christos Tzolis', 'LW/RW', 24, 79],
    ['Max Dowman', 'RW/CAM', 16, 68], ['Viktor Gyökeres', 'ST', 28, 84], ['Kai Havertz', 'ST/CAM', 27, 82],
  ] },
  { id: 'AVL', name: 'Aston Villa', short: 'AVL', colors: ['#670E36', '#95BFE5'], confidence: 'middels', squad: [
    ['Zion Suzuki', 'GK', 24, 75], ['Marco Bizot', 'GK', 35, 73], ['James Wright', 'GK', 22, 64],
    ['Taylor Harwood-Bellis', 'CB', 24, 74], ['Pau Torres', 'CB', 29, 82], ['Victor Lindelöf', 'CB', 32, 76],
    ['Tyrone Mings', 'CB', 33, 77], ['Ian Maatsen', 'LB', 24, 78], ['Matteo Ruggeri', 'LB', 24, 74],
    ['Matty Cash', 'RB', 29, 79], ['Aaron Wan-Bissaka', 'RB', 29, 76], ['Boubacar Kamara', 'CDM', 27, 83],
    ['Amadou Onana', 'CDM/CM', 25, 81], ['João Gomes', 'CM', 25, 76], ['Leon Goretzka', 'CM', 31, 74],
    ['Ross Barkley', 'CM/CAM', 33, 74], ['John McGinn', 'RW/CM', 32, 80], ['Johan Manzambi', 'CAM', 21, 77],
    ['Emiliano Buendía', 'CAM/RW', 29, 77], ['Alejandro Garnacho', 'LW', 22, 79], ['Ibrahim Mbaye', 'RW', 18, 74],
    ['Alysson', 'RW', 20, 72], ['Nicolas Jackson', 'ST', 25, 79], ['Brian Madjo', 'ST', 17, 72],
    ['Tammy Abraham', 'ST', 29, 76],
  ] },
  { id: 'BOU', name: 'Bournemouth', short: 'BOU', colors: ['#DA291C', '#000000'], confidence: 'middels', squad: [
    ['Djordje Petrović', 'GK', 27, 79], ['Michele Di Gregorio', 'GK', 29, 73], ['Fraser Forster', 'GK', 38, 69],
    ['James Hill', 'CB', 24, 74], ['António Silva', 'CB', 23, 75], ['Bafodé Diakité', 'CB', 25, 78],
    ['Veljko Milosavljević', 'CB', 19, 70], ['Adrien Truffert', 'LB', 25, 78], ['Juanlu Sánchez', 'RB', 23, 71],
    ['Julián Araujo', 'RB', 25, 72], ['Tyler Adams', 'CDM', 27, 80], ['Alex Scott', 'CM', 23, 77],
    ['Alex Tóth', 'CM', 21, 72], ['Lewis Cook', 'CM/CDM', 29, 77], ['Ryan Christie', 'CM/CAM', 31, 74],
    ['Justin Kluivert', 'CAM/LW', 27, 78], ['Marcus Tavernier', 'LW/CAM', 27, 78], ['Amine Adli', 'LW/RW', 26, 76],
    ['Rayan', 'RW', 20, 73], ['Ben Gannon-Doak', 'RW', 21, 73], ['David Brooks', 'RW', 29, 74],
    ['Junior Kroupi', 'ST/CAM', 20, 74], ['Evanilson', 'ST', 27, 79], ['Álvaro Rodríguez', 'ST', 22, 73],
    ['Daniel Jebbison', 'ST', 23, 70],
  ] },
  { id: 'BRE', name: 'Brentford', short: 'BRE', colors: ['#E30613', '#ffffff'], confidence: 'middels', squad: [
    ['Caoimhín Kelleher', 'GK', 28, 81], ['Hákon Valdimarsson', 'GK', 25, 70], ['Ellery Balcombe', 'GK', 27, 65],
    ['Sepp van den Berg', 'CB', 24, 78], ['Nathan Collins', 'CB', 25, 80], ['Kristoffer Ajer', 'CB/RB', 28, 77],
    ['Jannik Schuster', 'CB', 20, 74], ['El Hadji Malick Diouf', 'LB', 21, 75], ['Keane Lewis-Potter', 'LB/LW', 25, 76],
    ['Rico Henry', 'LB', 29, 74], ['Michael Kayode', 'RB', 22, 77], ['Aaron Hickey', 'RB/LB', 24, 74],
    ['Vitaly Janelt', 'CDM/CM', 28, 75], ['Mamadou Sangaré', 'CM', 24, 76], ['Yegor Yarmolyuk', 'CM', 22, 74],
    ['Mathias Jensen', 'CM', 30, 76], ['Mikkel Damsgaard', 'CAM', 26, 79], ['Antoni Milambo', 'CAM', 21, 71],
    ['Fábio Carvalho', 'CAM', 24, 72], ['Kevin Schade', 'LW', 25, 78], ['Jaidon Anthony', 'LW', 27, 77],
    ['Dango Ouattara', 'RW/LW', 24, 78], ['Igor Thiago', 'ST', 25, 81], ['Kaye Furo', 'ST', 19, 68],
    ['Callum Wilson', 'ST', 34, 75],
  ] },
  { id: 'BHA', name: 'Brighton', short: 'BHA', colors: ['#0057B8', '#ffffff'], confidence: 'middels', squad: [
    ['Bart Verbruggen', 'GK', 24, 80], ['Jason Steele', 'GK', 36, 70], ['Tom McGill', 'GK', 26, 66],
    ['Luka Vušković', 'CB', 19, 75], ['Pascal Struijk', 'CB/LB', 27, 76], ['Olivier Boscagli', 'CB', 29, 77],
    ['Lewis Dunk', 'CB', 35, 79], ['Ferdi Kadıoğlu', 'LB/RB', 27, 79], ['Jaouen Hadjam', 'LB', 23, 71],
    ['Mats Wieffer', 'CDM/RB', 27, 78], ['Jack Hinshelwood', 'CDM/CM', 21, 75], ['Chema Andrés', 'CDM', 21, 74],
    ['Yasin Ayari', 'CM', 23, 77], ['Malick Yalcouyé', 'CM', 21, 74], ['Matt O’Riley', 'CM', 26, 77],
    ['Pascal Groß', 'CM', 35, 73], ['Diego Gómez', 'RW/CM', 23, 76], ['Maxim De Cuyper', 'LW/LB', 25, 77],
    ['Kaoru Mitoma', 'LW', 29, 80], ['Ibrahim Osman', 'LW', 22, 72], ['Yankuba Minteh', 'RW', 22, 77],
    ['Femi Azeez', 'RW', 25, 72], ['Georginio Rutter', 'CAM/ST', 24, 78], ['Promise David', 'ST', 25, 73],
    ['Evan Ferguson', 'ST', 22, 72],
  ] },
);
/* ---------- Chunk 2: CHE, COV, CRY, EVE, FUL ---------- */
PLAYER_DATA.leagues.PL.clubs.push(
  { id: 'CHE', name: 'Chelsea', short: 'CHE', colors: ['#034694', '#ffffff'], confidence: 'middels', squad: [
    ['Emiliano Martínez', 'GK', 34, 83], ['Mike Penders', 'GK', 21, 69], ['Gabriel Slonina', 'GK', 22, 66], ['Levi Colwill', 'CB/LB', 23, 81],
    ['Maxence Lacroix', 'CB', 26, 81], ['Wesley Fofana', 'CB', 25, 79], ['Jorrel Hato', 'LB/CB', 20, 75],
    ['Josh Acheampong', 'RB/CB', 20, 73], ['Aarón Anselmino', 'CB', 21, 73], ['Reece James', 'RB/CDM', 26, 84], ['Malo Gusto', 'RB', 23, 80],
    ['Marco Palestra', 'RB', 21, 77], ['Pep Chavarría', 'LB', 28, 74], ['Valentín Barco', 'LB/CM', 22, 75],
    ['Moisés Caicedo', 'CDM', 24, 88], ['Roméo Lavia', 'CDM', 22, 77], ['Jordan Henderson', 'CM', 36, 74],
    ['Morgan Rogers', 'CAM/LW', 24, 84], ['Cole Palmer', 'CAM/RW', 24, 87], ['Pedro Neto', 'RW/LW', 26, 82],
    ['Jamie Gittens', 'LW', 22, 78], ['Estêvão', 'RW', 19, 78], ['Geovany Quenda', 'RW', 19, 75],
    ['João Pedro', 'ST/CAM', 24, 83], ['Emmanuel Emegha', 'ST', 23, 75],
    // 13 Dec 2026: Danny Welbeck (ST, 36, 74) removed: 26th player, over the 25 cap.
  ] },
  { id: 'COV', name: 'Coventry City', short: 'COV', colors: ['#59CBE8', '#0b2341'], confidence: 'middels', squad: [
    ['Carl Rushworth', 'GK', 25, 70], ['Dan Bentley', 'GK', 33, 71], ['Ben Wilson', 'GK', 34, 69],
    ['Bobby Thomas', 'CB', 25, 72], ['Aurèle Amenda', 'CB', 23, 72], ['Ethan Pinnock', 'CB', 33, 76],
    ['Luke Woolfenden', 'CB', 28, 68], ['Jay Dasilva', 'LB', 28, 69], ['Milan van Ewijk', 'RB', 26, 72],
    ['Kaine Kesler-Hayden', 'RB', 24, 68], ['Matt Grimes', 'CM/CDM', 31, 71], ['Caleb Yirenkyi', 'CM', 20, 74],
    ['Victor Torp', 'CM', 27, 72], ['Gustavo Hamer', 'CM', 29, 75], ['Frank Onyeka', 'CM/CDM', 28, 72],
    ['Jack Rudoni', 'CAM', 25, 72], ['Ephron Mason-Clark', 'LW', 27, 71], ['Yann Gboho', 'LW', 25, 72],
    ['Loum Tchaouna', 'RW', 23, 73], ['Tatsuhiro Sakamoto', 'RW', 30, 70], ['Sidiki Chérif', 'ST', 19, 72],
    ['Haji Wright', 'ST', 28, 74], ['Brandon Thomas-Asante', 'ST', 27, 70], ['Ellis Simms', 'ST', 25, 72],
    ['Taiwo Awoniyi', 'ST', 29, 72],
  ] },
  { id: 'CRY', name: 'Crystal Palace', short: 'CRY', colors: ['#1B458F', '#C4122E'], confidence: 'middels', squad: [
    ['Dean Henderson', 'GK', 29, 81], ['Walter Benítez', 'GK', 33, 75], ['Remi Matthews', 'GK', 32, 60],
    ['Honest Ahanor', 'CB', 18, 74], ['Jaydee Canvot', 'CB', 20, 72], ['Chris Richards', 'CB', 26, 78],
    ['Axel Disasi', 'CB', 28, 76], ['Tyrick Mitchell', 'LB', 27, 78], ['Ben Chilwell', 'LB', 29, 74],
    ['Anan Khalaili', 'RB', 22, 74], ['Óscar Mingueza', 'RB', 27, 76], ['Adam Wharton', 'CDM/CM', 22, 82],
    ['Cheick Doucouré', 'CDM', 26, 75], ['Jefferson Lerma', 'CDM', 32, 76], ['Quinten Timber', 'CM', 25, 74],
    ['Daichi Kamada', 'CAM/CM', 30, 76], ['Will Hughes', 'CM', 31, 74], ['Yéremy Pino', 'RW/LW', 24, 78],
    ['Dwight McNeil', 'LW', 27, 76], ['Ismaïla Sarr', 'RW/ST', 28, 80], ['Darío Osorio', 'RW', 22, 73],
    ['Evann Guessand', 'RW/ST', 25, 75], ['Jørgen Strand Larsen', 'ST', 26, 79], ['Jean-Philippe Mateta', 'ST', 29, 81],
    ['Eddie Nketiah', 'ST', 27, 75],
  ] },
  { id: 'EVE', name: 'Everton', short: 'EVE', colors: ['#003399', '#ffffff'], confidence: 'middels', squad: [
    ['Jordan Pickford', 'GK', 32, 84], ['Mark Travers', 'GK', 27, 72], ['Tom King', 'GK', 31, 60],
    ['Jarrad Branthwaite', 'CB', 24, 81], ['James Tarkowski', 'CB', 34, 79], ['Michael Keane', 'CB', 33, 75],
    ['Vitaliy Mykolenko', 'LB', 27, 77], ['Jake O’Brien', 'CB/RB', 25, 77], ['Ainsley Maitland-Niles', 'RB', 29, 74],
    ['James Garner', 'CM/CDM', 25, 79], ['Hayden Hackney', 'CDM', 24, 75], ['Christian Nørgaard', 'CDM', 32, 76],
    ['Harrison Armstrong', 'CM', 19, 66], ['Merlin Röhl', 'CM', 24, 72], ['Charly Alcaraz', 'CM/CAM', 24, 72],
    ['Kiernan Dewsbury-Hall', 'CAM/CM', 28, 79], ['Tyrique George', 'LW', 20, 74], ['Jack Grealish', 'LW', 31, 80],
    ['Brennan Johnson', 'RW', 25, 79], ['Tyler Dibling', 'RW', 20, 73], ['Thierno Barry', 'ST', 24, 75],
    ['Braiden Graham', 'ST', 19, 62],
  ] },
  { id: 'FUL', name: 'Fulham', short: 'FUL', colors: ['#ffffff', '#000000'], confidence: 'middels', squad: [
    ['Bernd Leno', 'GK', 34, 81], ['Benjamin Lecomte', 'GK', 35, 70], ['Alex Borto', 'GK', 23, 64],
    ['Calvin Bassey', 'CB/LB', 26, 78], ['David Affengruber', 'CB', 25, 73], ['Joachim Andersen', 'CB', 30, 79],
    ['Jorge Cuenca', 'CB', 27, 72], ['Ryan Sessegnon', 'LB/LW', 26, 74], ['Antonee Robinson', 'LB', 29, 80],
    ['Timothy Castagne', 'RB', 31, 76], ['Kenny Tete', 'RB', 31, 76], ['Sander Berge', 'CDM', 28, 78],
    ['Shea Charles', 'CDM', 23, 74], ['Alex Iwobi', 'CDM/RW', 30, 80], ['Hugo Larsson', 'CM', 22, 74],
    ['Manuel Ángel', 'CM', 22, 69], ['Harrison Reed', 'CM', 31, 73], ['Tom Cairney', 'CM', 35, 72],
    ['Josh King', 'CAM', 19, 67], ['Emile Smith Rowe', 'CAM', 26, 78], ['César Palacios', 'CAM', 22, 72],
    ['Kevin', 'LW', 23, 75], ['Oscar Bobb', 'RW', 23, 74], ['Gonzalo García', 'ST', 22, 75],
    ['Rodrigo Muniz', 'ST', 25, 76],
  ] },
);
/* ---------- Chunk 3: HUL, IPS, LEE, LIV, MCI ---------- */
PLAYER_DATA.leagues.PL.clubs.push(
  { id: 'HUL', name: 'Hull City', short: 'HUL', colors: ['#F5A12D', '#000000'], confidence: 'middels', squad: [
    ['Konstantinos Tzolakis', 'GK', 24, 74], ['Jack Butland', 'GK', 33, 72], ['Dillon Phillips', 'GK', 31, 62],
    ['Nobel Mendy', 'CB', 22, 73], ['Lucas Herrington', 'CB', 19, 70], ['Charlie Hughes', 'CB', 23, 68],
    ['John Egan', 'CB', 34, 72], ['Ryan Giles', 'LB', 26, 68], ['Matt Targett', 'LB', 31, 70],
    ['Brooke Norton-Cuffy', 'RB', 22, 72], ['Lucas Gourna-Douath', 'CDM', 23, 70], ['Christos Mouzakitis', 'CM', 19, 71],
    ['Tim Iroegbunam', 'CM/CDM', 23, 72], ['Jens Hjertø-Dahl', 'CM', 21, 71], ['Hidemasa Morita', 'CM', 31, 72],
    ['Darko Gyabi', 'CM', 22, 67], ['Sorba Thomas', 'LW', 27, 76], ['Elliot Stroud', 'LW', 24, 70],
    ['Mohamed Belloumi', 'RW', 24, 67], ['Mohamed-Ali Cho', 'RW', 22, 72], ['Abdülkadir Ömür', 'RW', 27, 68],
    ['Robinio Vaz', 'ST', 19, 71], ['Ilyas Ansah', 'ST', 22, 72], ['Joe Gelhardt', 'ST/LW', 24, 67],
    ['Oli McBurnie', 'ST', 30, 68],
  ] },
  { id: 'IPS', name: 'Ipswich Town', short: 'IPS', colors: ['#0044A9', '#ffffff'], confidence: 'middels', squad: [
    ['Kjell Scherpen', 'GK', 26, 75], ['Christian Walton', 'GK', 31, 70], ['Alex Palmer', 'GK', 30, 71],
    ['Dara O’Shea', 'CB', 27, 74], ['Jacob Greaves', 'CB', 26, 72], ['Issa Diop', 'CB', 29, 75],
    ['Cédric Kipré', 'CB', 30, 71], ['Leif Davis', 'LB', 26, 74], ['Abdoul Ouattara', 'RB', 21, 73],
    ['Darnell Furlong', 'RB', 31, 68], ['Florentino', 'CDM', 27, 76], ['Azor Matusiwa', 'CDM', 28, 72],
    ['Exequiel Palacios', 'CM', 28, 78], ['Marcelino Núñez', 'CM/CAM', 26, 71], ['Saša Lukić', 'CM/CDM', 30, 76],
    ['Jack Taylor', 'CM', 28, 69], ['Julio Enciso', 'CAM', 22, 75], ['Anis Mehmeti', 'CAM', 25, 72],
    ['Jaden Philogene', 'LW/RW', 24, 73], ['Jack Clarke', 'LW', 26, 74], ['Daizen Maeda', 'LW', 29, 75],
    ['Abdul Fatawu', 'RW', 22, 74], ['Sindre Walle Egeli', 'RW', 20, 68], ['Emersonn', 'ST', 22, 74],
    ['Zian Flemming', 'ST', 28, 77],
  ] },
  { id: 'LEE', name: 'Leeds United', short: 'LEE', colors: ['#ffffff', '#1D428A'], confidence: 'middels', squad: [
    ['James Trafford', 'GK', 24, 75], ['Michael Zetterer', 'GK', 31, 71], ['Alex Cairns', 'GK', 33, 68],
    ['Tarik Muharemović', 'CB', 23, 76], ['Jaka Bijol', 'CB', 27, 78], ['Joe Rodon', 'CB', 29, 77],
    ['Nico Elvedi', 'CB', 30, 75], ['Gabriel Gudmundsson', 'LB', 27, 75], ['Melvin Bard', 'LB', 26, 74],
    ['Jayden Bogle', 'RB', 26, 75], ['James Justin', 'RB/LB', 28, 74], ['Ethan Ampadu', 'CDM/CB', 26, 76],
    ['Anton Stach', 'CDM/CM', 28, 78], ['Ilia Gruev', 'CDM', 26, 71], ['Ao Tanaka', 'CM', 28, 76],
    ['Sean Longstaff', 'CM', 29, 75], ['Brenden Aaronson', 'CAM/RW', 26, 75], ['Noah Okafor', 'LW', 26, 76],
    ['Jean-Mattéo Bahoya', 'LW', 21, 74], ['Harry Wilson', 'RW', 29, 79], ['Daniel James', 'RW/LW', 29, 75],
    ['Dominic Calvert-Lewin', 'ST', 29, 77], ['Lukas Nmecha', 'ST', 27, 73], ['Mateo Joseph', 'ST', 23, 68],
  ] },
  { id: 'LIV', name: 'Liverpool', short: 'LIV', colors: ['#C8102E', '#ffffff'], confidence: 'middels', squad: [
    ['Alisson', 'GK', 33, 87], ['Giorgi Mamardashvili', 'GK', 25, 82], 
    ['Virgil van Dijk', 'CB', 35, 86], ['Jérémy Jacquet', 'CB', 21, 76], ['Ronald Araújo', 'CB', 27, 82], ['Joe Gomez', 'CB/RB', 29, 77],
    ['Giovanni Leoni', 'CB', 19, 73], ['Jeremie Frimpong', 'RB/RW', 25, 81], ['Conor Bradley', 'RB', 23, 78],
    ['Milos Kerkez', 'LB', 22, 80], ['Kostas Tsimikas', 'LB', 30, 74], ['Ryan Gravenberch', 'CDM/CM', 24, 86],
    ['Alexis Mac Allister', 'CM', 27, 86], ['Dominik Szoboszlai', 'CM/CAM', 25, 85], ['Curtis Jones', 'CM', 25, 79],
    ['Wataru Endo', 'CDM', 33, 73],  ['Trey Nyoni', 'CM', 19, 68],
    ['Florian Wirtz', 'CAM', 23, 86], ['Bradley Barcola', 'LW/RW', 24, 84], ['Cody Gakpo', 'LW', 27, 83],
    ['Víctor Muñoz', 'LW/RW', 22, 78], ['Federico Chiesa', 'RW/LW', 28, 75], ['Rio Ngumoha', 'LW', 18, 71],
    ['Alexander Isak', 'ST', 26, 87], ['Hugo Ekitiké', 'ST', 24, 84],
  ] },
  { id: 'MCI', name: 'Manchester City', short: 'MCI', colors: ['#6CABDD', '#1C2C5B'], confidence: 'middels', squad: [
    ['Gianluigi Donnarumma', 'GK', 27, 88], ['Gerónimo Rulli', 'GK', 34, 77], ['Marcus Bettinelli', 'GK', 34, 62],
    ['Rúben Dias', 'CB', 29, 86], ['Joško Gvardiol', 'CB/LB', 24, 85], ['Marc Guéhi', 'CB', 26, 84],
    ['Abdukodir Khusanov', 'CB', 22, 79], ['Vitor Reis', 'CB/RB', 20, 73], ['Matheus Nunes', 'RB/CM', 28, 79],
    ['Rico Lewis', 'RB/CM', 21, 77], ['Rayan Aït-Nouri', 'LB', 25, 81], ['Nico O’Reilly', 'LB/CM', 21, 78],
    ['Elliot Anderson', 'CM/CDM', 23, 85], ['Enzo Fernández', 'CM', 25, 85], ['Ayyoub Bouaddi', 'CM/CDM', 19, 76],
    ['Mateo Kovačić', 'CM', 32, 79], ['Phil Foden', 'CAM/LW', 26, 84], ['Rayan Cherki', 'CAM/RW', 23, 84],
    ['Jérémy Doku', 'LW', 24, 82], ['Antoine Semenyo', 'RW/LW', 26, 83], ['Iliman Ndiaye', 'LW/RW', 26, 81],
    ['Allan', 'RW', 22, 76], ['Ryan McAidoo', 'LW', 18, 63], ['Erling Haaland', 'ST', 26, 91],
  ] },
);
/* ---------- Chunk 4: MUN, NEW, NFO, SUN, TOT ---------- */
PLAYER_DATA.leagues.PL.clubs.push(
  { id: 'MUN', name: 'Manchester United', short: 'MUN', colors: ['#DA291C', '#FBE122'], confidence: 'middels', squad: [
    ['Senne Lammens', 'GK', 24, 79], ['Karl Darlow', 'GK', 36, 66], ['Lisandro Martínez', 'CB', 28, 81],
    ['Matthijs de Ligt', 'CB', 27, 80], ['Harry Maguire', 'CB', 33, 76], ['Leny Yoro', 'CB', 20, 77],
    ['Ayden Heaven', 'CB', 19, 70], ['Luke Shaw', 'LB/CB', 31, 76], ['Diogo Dalot', 'RB/LB', 27, 78],
    ['Noussair Mazraoui', 'RB', 28, 77], ['Patrick Dorgu', 'LB/LW', 22, 77], ['Harry Amass', 'LB', 19, 70], ['Marcus Rashford', 'LW', 29, 80], ['Carlos Baleba', 'CDM/CM', 22, 82],
    ['Youri Tielemans', 'CM', 29, 81], ['Andrey Santos', 'CM', 22, 79], ['Bruno Fernandes', 'CAM/CM', 32, 85],
    ['Kobbie Mainoo', 'CM', 21, 77], ['Manuel Ugarte', 'CDM', 25, 76], ['Mason Mount', 'CAM', 27, 76],
    ['Amad Diallo', 'RW', 24, 80], ['Bryan Mbeumo', 'RW/ST', 27, 84], ['Matheus Cunha', 'LW/CAM', 27, 83],
    ['Benjamin Šeško', 'ST', 23, 80], ['Joshua Zirkzee', 'ST', 25, 74]
    // 13 Dec 2026: Tom Heaton (GK, 40, 60) removed: 26th player, over the 25 cap (MUN keeps 2 GKs, like LIV).
  ] },
  { id: 'NEW', name: 'Newcastle United', short: 'NEW', colors: ['#241F20', '#ffffff'], confidence: 'middels', squad: [
    ['Lukáš Horníček', 'GK', 24, 74], ['Ewen Jaouen', 'GK', 20, 73], ['Nick Pope', 'GK', 34, 82],
    ['Malick Thiaw', 'CB', 25, 80], ['Sven Botman', 'CB', 26, 80], ['Dan Burn', 'CB/LB', 34, 78],
    ['Fabian Schär', 'CB', 34, 78], ['Lewis Hall', 'LB', 22, 80], ['Tino Livramento', 'RB/LB', 24, 81],
    ['Amar Dedić', 'RB', 24, 75], ['Nico González', 'CDM', 24, 76], ['Aladji Bamba', 'CDM', 20, 74],
    ['Jacob Ramsey', 'CM/LW', 25, 77], ['Lewis Miley', 'CM', 20, 72], ['Sean Steur', 'CM', 18, 72],
    ['Joelinton', 'CM/LW', 30, 81], ['Joe Willock', 'CM', 27, 74], ['Bazoumana Touré', 'LW', 20, 76],
    ['Harvey Barnes', 'LW', 29, 78], ['Anthony Elanga', 'RW', 24, 79], ['Jacob Murphy', 'RW', 31, 77],
    ['Matias Fernandez-Pardo', 'ST', 21, 77], ['William Osula', 'ST', 23, 72], ['Yoane Wissa', 'ST', 30, 80],
  ] },
  { id: 'NFO', name: 'Nottingham Forest', short: 'NFO', colors: ['#DD0000', '#ffffff'], confidence: 'middels', squad: [
    ['John Victor', 'GK', 30, 72], ['Matz Sels', 'GK', 34, 82], ['Steven Benda', 'GK', 28, 67],
    ['Murillo', 'CB', 24, 82], ['Ousmane Diomande', 'CB', 23, 76], ['Nikola Milenković', 'CB', 29, 81],
    ['Jair Cunha', 'CB', 21, 71], ['Neco Williams', 'RB/LB', 25, 77], ['Luca Netz', 'LB', 23, 70],
    ['Daniel Muñoz', 'RB/RW', 30, 82], ['Ola Aina', 'RB', 30, 78], ['Nicolò Savona', 'RB', 23, 73],
    ['Ibrahim Sangaré', 'CDM', 29, 76], ['James McAtee', 'CM/CAM', 24, 75], ['Xaver Schlager', 'CM', 29, 76],
    ['Nicolás Domínguez', 'CM', 28, 75], ['Ryan Yates', 'CM', 29, 71], ['Morgan Gibbs-White', 'CAM', 26, 83],
    ['Callum Hudson-Odoi', 'LW', 26, 78], ['Dan Ndoye', 'RW/LW', 26, 79], ['Liam Delap', 'ST', 23, 76],
    ['Igor Jesus', 'ST', 25, 77], ['Arnaud Kalimuendo', 'ST', 24, 76], ['Chris Wood', 'ST', 35, 80],
  ] },
  { id: 'SUN', name: 'Sunderland', short: 'SUN', colors: ['#EB172B', '#ffffff'], confidence: 'middels', squad: [
    ['Robin Roefs', 'GK', 23, 79], ['Melker Ellborg', 'GK', 23, 68], ['Simon Moore', 'GK', 36, 68],
    ['Dan Ballard', 'CB', 27, 76], ['Kevin Danso', 'CB', 28, 77], ['Omar Alderete', 'CB', 29, 77],
    ['Luke O’Nien', 'CB/RB', 32, 72], ['Dayann Méthalie', 'LB', 20, 74], ['Reinildo Mandava', 'LB', 32, 75],
    ['Trai Hume', 'RB', 24, 75], ['Nordi Mukiele', 'CB/RB', 29, 77], ['Thomas Meunier', 'RB', 35, 72],
    ['Granit Xhaka', 'CDM/CM', 34, 82], ['Jules Ahoka', 'CDM', 20, 70], ['Noah Sadiki', 'CM', 21, 75],
    ['Habib Diarra', 'CM', 22, 75], ['Enzo Le Fée', 'CM/CAM', 26, 78], ['Alan Browne', 'CM', 31, 68],
    ['Chris Rigg', 'CAM/CM', 19, 70], ['Malick Fofana', 'LW', 21, 75], ['Nilson Angulo', 'LW', 23, 73],
    ['Romaine Mundle', 'LW', 23, 70], ['Chemsdine Talbi', 'RW', 21, 73], ['Brian Brobbey', 'ST', 24, 75],
    ['Wilson Isidor', 'ST', 26, 77],
  ] },
  { id: 'TOT', name: 'Tottenham Hotspur', short: 'TOT', colors: ['#132257', '#ffffff'], confidence: 'middels', squad: [
    ['Antonín Kinský', 'GK', 23, 74], ['Martin Dúbravka', 'GK', 37, 70], ['Brandon Austin', 'GK', 27, 66],
    ['Jan Paul van Hecke', 'CB', 26, 80], ['Micky van de Ven', 'CB', 25, 84], ['Marcos Senesi', 'CB', 29, 79],
    ['Destiny Udogie', 'LB', 24, 79], ['Andrew Robertson', 'LB', 32, 77], ['Pedro Porro', 'RB', 27, 82],
    ['Archie Gray', 'RB/CB', 20, 74], ['Sandro Tonali', 'CDM/CM', 26, 85], ['Rodrigo Bentancur', 'CDM/CM', 29, 79],
    ['Mateus Fernandes', 'CM', 22, 77], ['Lucas Bergvall', 'CM', 20, 76], ['Conor Gallagher', 'CM', 26, 79],
    ['Xavi Simons', 'CAM/LW', 23, 82], ['James Maddison', 'CAM', 30, 80], ['Dejan Kulusevski', 'RW/CAM', 26, 81],
    ['Sávio', 'LW', 22, 76], ['Mathys Tel', 'LW/ST', 21, 75], ['Mykhaylo Mudryk', 'LW', 25, 72],
    ['Mohammed Kudus', 'RW', 26, 82], ['Omar Marmoush', 'ST', 27, 80], ['Dominic Solanke', 'ST', 29, 79],
    ['Richarlison', 'ST', 29, 76],
  ] },
);
/* ---------- Champions League 2026/27 ----------
   36 clubs from Transfermarkt (Dec 2026). The 5 English clubs reuse their PL squads (include).
   Other squads: top 3 GK + top 22 outfield by market value. Ratings: my estimate for known players,
   else from market value and age (same method as the PL squads, see kalibrering.md). */
PLAYER_DATA.leagues.CL = { name: 'Champions League', season: '2026/27', include: ['MCI', 'ARS', 'LIV', 'MUN', 'AVL'], clubs: [] };
PLAYER_DATA.leagues.CL.clubs.push(
  { id: 'BAY', name: "Bayern Munich", short: 'BAY', colors: ["#dc052d", "#ffffff"], confidence: 'middels', squad: [
    ["Jonas Urbig", 'GK', 23, 74], ["Manuel Neuer", 'GK', 40, 83], ["Sven Ulreich", 'GK', 38, 67], ["Dayot Upamecano", 'CB', 28, 86], ["Jonathan Tah", 'CB', 30, 84], ["Min-jae Kim", 'CB', 30, 83], ["Hiroki Ito", 'CB', 27, 76], ["Nathaniel Brown", 'LB', 23, 76], ["Alphonso Davies", 'LB', 26, 83], ["Josip Stanišić", 'RB', 26, 80], ["Konrad Laimer", 'RB', 29, 82], ["Sacha Boey", 'RB', 26, 73], ["Aleksandar Pavlović", 'CDM', 22, 79], ["Joshua Kimmich", 'CDM', 31, 88], ["David Santos Daiber", 'CDM', 19, 66], ["Tom Bischof", 'CM', 21, 77], ["Bara Sapoko Ndiaye", 'CM', 18, 68], ["Lennart Karl", 'CAM', 18, 75], ["Ismael Saibari", 'CAM', 25, 77], ["Jamal Musiala", 'CAM', 23, 88], ["Luis Díaz", 'LW', 29, 86], ["Michael Olise", 'RW', 25, 89], ["Tim Binder", 'RW', 19, 66], ["Harry Kane", 'ST', 33, 89], ["Serge Gnabry", 'ST', 31, 81] ] },
  { id: 'BET', name: "Real Betis", short: 'BET', colors: ["#0bb363", "#ffffff"], confidence: 'middels', squad: [
    ["Álvaro Valles", 'GK', 29, 75], ["Diego Conde", 'GK', 28, 70], ["Natan", 'CB', 25, 75], ["Valentín Gómez", 'CB', 23, 72], ["Diego Llorente", 'CB', 33, 72], ["Fran García", 'LB', 27, 73], ["Junior Firpo", 'LB', 30, 72], ["Ángel Ortiz", 'RB', 22, 70], ["Héctor Bellerín", 'RB', 31, 71], ["Facundo Bernal", 'CDM', 23, 71], ["Marc Roca", 'CDM', 30, 72], ["Nelson Deossa", 'CM', 26, 74], ["Pablo Fornals", 'CM', 30, 75], ["Dani Ceballos", 'CM', 30, 74], ["Álvaro Fidalgo", 'CM', 29, 73], ["Giovani Lo Celso", 'CAM', 30, 74], ["Isco", 'CAM', 34, 80], ["Iker Losada", 'CAM', 25, 67], ["Abde Ezzalzouli", 'LW', 24, 76], ["Rodrigo Riquelme", 'LW', 26, 71], ["Antony", 'RW', 26, 80], ["Aitor Ruibal", 'RW', 30, 72], ["Troy Parrott", 'ST', 24, 73], ["Cucho Hernández", 'ST', 27, 77] ] },
  { id: 'INT', name: "Inter", short: 'INT', colors: ["#0068a8", "#111111"], confidence: 'middels', squad: [
    ["Josep Martínez", 'GK', 28, 75], ["Ivan Provedel", 'GK', 32, 72], ["Raffaele Di Gennaro", 'GK', 33, 68], ["Alessandro Bastoni", 'CB', 27, 87], ["Yann Bisseck", 'CB', 26, 81], ["Manuel Akanji", 'CB', 31, 83], ["John Stones", 'CB', 32, 81], ["Benjamin Pavard", 'CB', 30, 81], ["Federico Dimarco", 'LB', 29, 85], ["Carlos Augusto", 'LB', 27, 78], ["Djed Spence", 'RB', 26, 79], ["Aleksandar Stanković", 'CDM', 21, 75], ["Hakan Çalhanoğlu", 'CDM', 32, 85], ["Nicolò Barella", 'CM', 29, 87], ["Petar Sučić", 'CM', 23, 76], ["Curtis Jones", 'CM', 25, 75], ["Andy Diouf", 'CM', 23, 75], ["Piotr Zieliński", 'CM', 32, 80], ["Henrikh Mkhitaryan", 'CM', 37, 79], ["Luis Henrique", 'RW', 25, 73], ["Lautaro Martínez", 'ST', 29, 88], ["Marcus Thuram", 'ST', 29, 85], ["Pio Esposito", 'ST', 21, 76], ["Ange-Yoan Bonny", 'ST', 23, 75] ] },
  { id: 'FEN', name: "Fenerbahçe", short: 'FEN', colors: ["#163962", "#ffed00"], confidence: 'middels', squad: [
    ["Ederson", 'GK', 33, 83], ["Tarık Çetin", 'GK', 29, 67], ["Mert Günok", 'GK', 37, 66], ["Jayden Oosterwolde", 'CB', 25, 73], ["Kojo Oppong", 'CB', 22, 72], ["Nathan Aké", 'CB', 31, 76], ["Milan Škriniar", 'CB', 31, 81], ["Yiğit Efe Demir", 'CB', 22, 68], ["Archie Brown", 'LB', 24, 73], ["Levent Mercan", 'LB', 26, 72], ["Mert Müldür", 'RB', 27, 73], ["Nélson Semedo", 'RB', 33, 74], ["Ognjen Mimović", 'RB', 22, 67], ["İsmail Yüksek", 'CDM', 27, 76], ["N'Golo Kanté", 'CDM', 35, 80], ["Bartuğ Elmaz", 'CDM', 23, 68], ["Mattéo Guendouzi", 'CM', 27, 78], ["Marco Asensio", 'CAM', 30, 77], ["İrfan Can Kahveci", 'CAM', 31, 71], ["Kerem Aktürkoğlu", 'LW', 28, 77], ["Oğuz Aydın", 'LW', 26, 74], ["Mason Greenwood", 'RW', 25, 84], ["Dorgeles Nene", 'RW', 23, 73], ["Vedat Muriqi", 'ST', 32, 75], ["Romelu Lukaku", 'ST', 33, 80] ] },
  { id: 'SHA', name: "Shakhtar Donetsk", short: 'SHA', colors: ["#f26c21", "#111111"], confidence: 'middels', squad: [
    ["Dmytro Riznyk", 'GK', 27, 74], ["Kiril Fesyun", 'GK', 24, 66], ["Denys Tvardovskyi", 'GK', 23, 64], ["Mykola Matvienko", 'CB', 30, 76], ["Valeriy Bondar", 'CB', 27, 73], ["Alan Matturro", 'CB', 22, 68], ["Pedro Henrique", 'LB', 24, 71], ["Vinícius Tobias", 'RB', 22, 70], ["Marlon Gomes", 'CM', 23, 72], ["Dmytro Kryskiv", 'CM', 26, 70], ["Yegor Nazaryna", 'CM', 29, 71], ["Isaque", 'CAM', 19, 69], ["Oleg Ocheretko", 'CAM', 23, 70], ["Newerton", 'LW', 21, 70], ["Eguinaldo", 'LW', 22, 68], ["Ryan Roberto", 'LW', 18, 66], ["Gleiker Mendoza", 'LW', 25, 68], ["Alisson", 'RW', 21, 74], ["Pedrinho", 'RW', 28, 75], ["Gabriel Carvalho", 'RW', 19, 69], ["Bruninho", 'RW', 18, 68], ["Lucas Ferreira", 'RW', 20, 69], ["Kauã Elias", 'ST', 20, 71], ["Luca Meirelles", 'ST', 19, 69], ["Lassina Traoré", 'ST', 25, 70] ] },
  { id: 'RMA', name: "Real Madrid", short: 'RMA', colors: ["#ffffff", "#1f2a6b"], confidence: 'middels', squad: [
    ["Thibaut Courtois", 'GK', 34, 88], ["Andriy Lunin", 'GK', 27, 75], ["Dean Huijsen", 'CB', 21, 84], ["Ibrahima Konaté", 'CB', 27, 85], ["Raúl Asencio", 'CB', 23, 73], ["Éder Militão", 'CB', 28, 84], ["Marc Cucurella", 'LB', 28, 84], ["Álvaro Carreras", 'LB', 23, 76], ["Trent Alexander-Arnold", 'RB', 28, 86], ["Denzel Dumfries", 'RB', 30, 80], ["Aurélien Tchouaméni", 'CDM', 26, 86], ["Federico Valverde", 'CM', 28, 88], ["Eduardo Camavinga", 'CM', 24, 84], ["Thiago Pitarch", 'CM', 19, 71], ["Jude Bellingham", 'CAM', 23, 89], ["Arda Güler", 'CAM', 21, 85], ["Bernardo Silva", 'CAM', 32, 85], ["Vinicius Junior", 'LW', 26, 89], ["Yan Diomande", 'RW', 20, 78], ["Rodrygo", 'RW', 25, 84], ["Brahim Díaz", 'RW', 27, 82], ["Kylian Mbappé", 'ST', 27, 91], ["Endrick", 'ST', 20, 75], ["Carlos Espí", 'ST', 21, 76] ] },
  { id: 'LAS', name: "LASK", short: 'LAS', colors: ["#111111", "#ffffff"], confidence: 'middels', squad: [
    ["Lukas Jungwirth", 'GK', 22, 68], ["Tobias Schützenauer", 'GK', 29, 66], ["Fabian Schillinger", 'GK', 19, 61], ["Xavier Mbuyamba", 'CB', 24, 68], ["João Tornich", 'CB', 24, 68], ["Andrés Andrade", 'CB', 28, 70], ["Daniel Elfadli", 'CB', 29, 70], ["Manoël Verhaeghe", 'CB', 18, 64], ["Miguel Freckleton", 'CB', 23, 65], ["George Bello", 'LB', 24, 68], ["Yvan Dibango", 'LB', 24, 66], ["Kasper Jørgensen", 'RB', 27, 71], ["Melayro Bogarde", 'CDM', 24, 69], ["Art Smakaj", 'CDM', 23, 65], ["Robert Ljubičić", 'CM', 27, 70], ["Sascha Horvath", 'CM', 30, 70], ["Alessandro Schöpf", 'CM', 32, 69], ["Florian Flecker", 'RW', 31, 68], ["Kryštof Daněk", 'CAM', 23, 67], ["Nael Kane", 'RW', 20, 63], ["Moses Usor", 'ST', 24, 70], ["Samuel Adeniran", 'ST', 28, 72], ["Sasa Kalajdzic", 'ST', 29, 72], ["Christoph Lang", 'ST', 24, 67], ["Ramiz Harakaté", 'ST', 24, 66] ] },
  { id: 'PSV', name: "PSV", short: 'PSV', colors: ["#ed1c24", "#ffffff"], confidence: 'middels', squad: [
    ["Matěj Kovář", 'GK', 26, 74], ["Nick Olij", 'GK', 31, 70], ["Tijn Smolenaars", 'GK', 21, 64], ["Lutsharel Geertruida", 'CB', 26, 77], ["Yarek Gasiorowski", 'CB', 21, 72], ["Ryan Flamingo", 'CB', 23, 71], ["Armando Obispo", 'CB', 27, 73], ["Adamo Nagalo", 'CB', 24, 67], ["Mauro Júnior", 'LB', 27, 77], ["Sergiño Dest", 'RB', 26, 77], ["Kiliann Sildillia", 'RB', 24, 69], ["Kodai Sano", 'CDM', 23, 74], ["Jerdy Schouten", 'CDM', 29, 75], ["Paul Wanner", 'CM', 20, 73], ["Noah Fernandez", 'CM', 18, 70], ["Sven Mijnans", 'CAM', 26, 77], ["Guus Til", 'CAM', 28, 76], ["Ruben van Bommel", 'LW', 22, 74], ["Ayoni Santos", 'LW', 21, 68], ["Amir Bouhamdi", 'LW', 18, 66], ["Esmir Bajraktarevic", 'RW', 21, 72], ["Dennis Man", 'RW', 28, 74], ["Sami Ouaissa", 'RW', 22, 70], ["Ricardo Pepi", 'ST', 23, 79], ["Mikkel Bro Hansen", 'ST', 17, 66] ] },
  { id: 'BVB', name: "Borussia Dortmund", short: 'BVB', colors: ["#fde100", "#111111"], confidence: 'middels', squad: [
    ["Gregor Kobel", 'GK', 29, 86], ["Alexander Meyer", 'GK', 35, 67], ["Patrick Drewes", 'GK', 33, 68], ["Nico Schlotterbeck", 'CB', 27, 85], ["Joane Gadou", 'CB', 19, 74], ["Waldemar Anton", 'CB', 30, 78], ["Luca Reggiani", 'CB', 18, 68], ["Ramy Bensebaini", 'CB', 31, 74], ["Filippo Mane", 'CB', 21, 69], ["Daniel Svensson", 'LB', 24, 74], ["Kauã Prates", 'LB', 18, 69], ["Julian Ryerson", 'RB', 29, 78], ["Felix Nmecha", 'CM', 26, 83], ["Jobe Bellingham", 'CM', 21, 81], ["Joey Veerman", 'CM', 28, 79], ["Carney Chukwuemeka", 'CM', 23, 73], ["Marcel Sabitzer", 'CM', 32, 74], ["Konstantinos Karetsas", 'CAM', 19, 73], ["Ethan Nwaneri", 'CAM', 19, 73], ["Giannis Konstantelias", 'CAM', 23, 74], ["Mathis Albert", 'LW', 17, 68], ["Maximilian Beier", 'RW', 24, 75], ["Serhou Guirassy", 'ST', 30, 84], ["Fábio Silva", 'ST', 24, 74], ["Samuele Inácio", 'ST', 18, 71] ] },
  { id: 'ROM', name: "Roma", short: 'ROM', colors: ["#8e1f2f", "#f0bc42"], confidence: 'middels', squad: [
    ["Mile Svilar", 'GK', 27, 84], ["Devis Vásquez", 'GK', 28, 67], ["Pierluigi Gollini", 'GK', 31, 69], ["Evan Ndicka", 'CB', 27, 81], ["Kōnstantinos Koulierakīs", 'CB', 23, 73], ["Leonardo Balerdi", 'CB', 27, 77], ["Daniele Ghilardi", 'CB', 23, 73], ["Gianluca Mancini", 'CB', 30, 77], ["Mario Hermoso", 'CB', 31, 75], ["Wesley", 'RB', 23, 81], ["Nahuel Molina", 'RB', 28, 76], ["Devyne Rensch", 'RB', 23, 71], ["Emanuele Lulli", 'RB', 19, 68], ["Bryan Cristante", 'CDM', 31, 75], ["Marten de Roon", 'CDM', 35, 71], ["Manu Koné", 'CM', 25, 83], ["Niccolò Pisilli", 'CM', 22, 75], ["Rodrigo Mora", 'CAM', 19, 73], ["Lorenzo Pellegrini", 'CAM', 30, 75], ["Matías Soulé", 'RW', 23, 75], ["Donyell Malen", 'ST', 27, 82], ["Santiago Castro", 'ST', 22, 75], ["Paulo Dybala", 'ST', 33, 82], ["Antonio Arena", 'ST', 17, 66] ] },
  { id: 'PSG', name: "Paris Saint-Germain", short: 'PSG', colors: ["#004170", "#da291c"], confidence: 'middels', squad: [
    ["Matvey Safonov", 'GK', 27, 79], ["Lucas Chevalier", 'GK', 25, 73], ["Alessandro Longoni", 'GK', 18, 62], ["Willian Pacho", 'CB', 25, 85], ["Ilya Zabarnyi", 'CB', 24, 76], ["Marquinhos", 'CB', 32, 85], ["Lucas Beraldo", 'CB', 23, 73], ["Nuno Mendes", 'LB', 24, 87], ["Lucas Hernández", 'LB', 30, 81], ["Lucas Digne", 'LB', 33, 75], ["Achraf Hakimi", 'RB', 28, 88], ["David Boly", 'RB', 17, 67], ["Vitinha", 'CDM', 26, 89], ["João Neves", 'CM', 22, 87], ["Warren Zaïre-Emery", 'CM', 20, 77], ["Senny Mayulu", 'CM', 20, 76], ["Fabián Ruiz", 'CM', 30, 84], ["Dro Fernández", 'CAM', 18, 71], ["Khvicha Kvaratskhelia", 'LW', 25, 88], ["Mika Godts", 'LW', 21, 76], ["Quentin Ndjantou", 'LW', 19, 68], ["Désiré Doué", 'RW', 21, 86], ["Maghnes Akliouche", 'RW', 24, 77], ["Ousmane Dembélé", 'ST', 29, 89], ["Ferran Torres", 'ST', 26, 81] ] },
  { id: 'GAL', name: "Galatasaray", short: 'GAL', colors: ["#a90432", "#fdb912"], confidence: 'middels', squad: [
    ["Uğurcan Çakır", 'GK', 30, 77], ["Jankat Yılmaz", 'GK', 22, 67], ["Günay Güvenç", 'GK', 35, 66], ["El Chadaille Bitshiabu", 'CB', 21, 73], ["Davinson Sánchez", 'CB', 30, 78], ["Abdülkerim Bardakcı", 'CB', 32, 75], ["Kaan Ayhan", 'CB', 32, 69], ["Ismail Jakobs", 'LB', 27, 73], ["Eren Elmalı", 'LB', 26, 72], ["Kazımcan Karataş", 'LB', 23, 67], ["Wilfried Singo", 'RB', 25, 73], ["Roland Sallai", 'RB', 29, 76], ["Lesley Ugochukwu", 'CDM', 22, 74], ["Lucas Torreira", 'CDM', 30, 75], ["Mario Lemina", 'CDM', 33, 73], ["Gabriel Sara", 'CM', 27, 78], ["Renato Nhaga", 'CM', 19, 68], ["İlkay Gündoğan", 'CM', 36, 81], ["Aleksey Batrakov", 'CAM', 21, 74], ["Rafael Leão", 'LW', 27, 85], ["Barış Alper Yılmaz", 'LW', 26, 79], ["Yunus Akgün", 'RW', 26, 77], ["Leroy Sané", 'RW', 30, 83], ["Victor Osimhen", 'ST', 27, 87], ["Deniz Gül", 'ST', 22, 71] ] },
  { id: 'ATM', name: "Atlético Madrid", short: 'ATM', colors: ["#cb3524", "#ffffff"], confidence: 'middels', squad: [
    ["Jan Oblak", 'GK', 33, 87], ["Juan Musso", 'GK', 32, 72], ["Salvi Esquivel", 'GK', 21, 65], ["Marc Pubill", 'CB', 23, 76], ["Cristian Romero", 'CB', 28, 85], ["Dávid Hancko", 'CB', 29, 80], ["Robin Le Normand", 'CB', 30, 78], ["Jorge Domínguez", 'CB', 16, 68], ["Alejandro Grimaldo", 'LB', 31, 84], ["Dani Martínez", 'LB', 22, 67], ["Marcos Llorente", 'RB', 31, 83], ["Morten Hjulmand", 'CDM', 27, 84], ["Pablo Barrios", 'CM', 23, 84], ["Rodrigo Mendoza", 'CM', 21, 73], ["Johnny Cardoso", 'CM', 25, 73], ["Obed Vargas", 'CM', 21, 71], ["Koke", 'CM', 34, 81], ["Kang-in Lee", 'CAM', 25, 82], ["Álex Baena", 'LW', 25, 83], ["Ademola Lookman", 'LW', 29, 83], ["Arnau Ortiz", 'LW', 25, 70], ["Giuliano Simeone", 'RW', 23, 76], ["Julián Álvarez", 'ST', 26, 88], ["Jonathan David", 'ST', 26, 82], ["Alexander Sørloth", 'ST', 31, 82] ] },
  { id: 'CLB', name: "Club Brugge", short: 'CLB', colors: ["#0067b1", "#111111"], confidence: 'middels', squad: [
    ["Yann Sommer", 'GK', 37, 80], ["Nordin Jackers", 'GK', 29, 68], ["Argus Vanden Driessche", 'GK', 19, 63], ["Joel Ordóñez", 'CB', 22, 75], ["Han-beom Lee", 'CB', 24, 70], ["Jorne Spileers", 'CB', 21, 68], ["Brandon Mechele", 'CB', 33, 73], ["Joaquin Seys", 'LB', 21, 74], ["Matteo Dams", 'LB', 22, 68], ["Kyriani Sabbe", 'RB', 21, 72], ["Hugo Siquet", 'RB', 24, 68], ["Freddie Potts", 'CDM', 23, 71], ["Lynnt Audoor", 'CDM', 23, 66], ["Cheveyo Tsawa", 'CM', 20, 69], ["Hugo Vetlesen", 'CM', 26, 72], ["Félix Lemaréchal", 'CAM', 23, 70], ["Hans Vanaken", 'CAM', 34, 73], ["Tian Nai Koren", 'CAM', 17, 66], ["Jan Virgili", 'LW', 20, 71], ["Mamadou Diakhon", 'LW', 21, 70], ["Wisdom Mike", 'LW', 18, 67], ["Carlos Forbs", 'RW', 22, 74], ["Nicolò Tresoldi", 'ST', 22, 75], ["Romeo Vermant", 'ST', 22, 72], ["Andrej Vasovic", 'ST', 19, 67] ] },
  { id: 'RCL', name: "Lens", short: 'RCL', colors: ["#ffd100", "#e1000f"], confidence: 'middels', squad: [
    ["Robin Risser", 'GK', 22, 75], ["Mathieu Gorgelin", 'GK', 36, 66], ["Régis Gurtner", 'GK', 40, 65], ["Ismaëlo Ganiou", 'CB', 21, 75], ["Samson Baidoo", 'CB', 22, 73], ["Jean-Clair Todibo", 'CB', 26, 77], ["Kyllian Antonio", 'CB', 18, 70], ["Nidal Celik", 'CB', 20, 67], ["Maik Nawrocki", 'CB', 25, 67], ["Souleymane Sagnan", 'CB', 21, 67], ["Jonathan Gradit", 'CB', 34, 70], ["Matthieu Udol", 'LB', 30, 75], ["Saud Abdulhamid", 'RB', 27, 74], ["Ruben Aguilar", 'RB', 33, 72], ["Yacine Titraoui", 'CM', 23, 71], ["Andrija Bulatović", 'CM', 19, 68], ["Michaël Cuisance", 'CM', 27, 73], ["Amadou Haidara", 'CM', 28, 72], ["Mezian Mesloub", 'CAM', 17, 71], ["Abdallah Sima", 'LW', 25, 70], ["Michał Skóraś", 'LW', 26, 71], ["Junior Kadile", 'LW', 23, 68], ["Florian Thauvin", 'RW', 33, 75], ["Franjo Ivanović", 'ST', 23, 72], ["Odsonne Édouard", 'ST', 28, 75] ] },
  { id: 'RBL', name: "RB Leipzig", short: 'RBL', colors: ["#ffffff", "#dd0741"], confidence: 'middels', squad: [
    ["Maarten Vandevoordt", 'GK', 24, 72], ["Ørjan Nyland", 'GK', 36, 67], ["Leopold Zingerle", 'GK', 32, 68], ["Castello Lukeba", 'CB', 23, 76], ["Maxime Estève", 'CB', 24, 74], ["Abdoul Koné", 'CB', 21, 72], ["Willi Orbán", 'CB', 34, 72], ["David Raum", 'LB', 28, 78], ["Ridle Baku", 'RB', 28, 76], ["Benjamin Henrichs", 'RB', 29, 73], ["Neil El Aynaoui", 'CDM', 25, 75], ["Nicolas Seiwald", 'CDM', 25, 74], ["Ezechiel Banzuzi", 'CM', 21, 75], ["Rocco Reitz", 'CM', 24, 73], ["Assan Ouédraogo", 'CM', 20, 72], ["Brajan Gruda", 'CAM', 22, 76], ["Christoph Baumgartner", 'CAM', 27, 80], ["Andrija Maksimovic", 'CAM', 19, 69], ["Antonio Nusa", 'LW', 21, 77], ["Tidiam Gomis", 'LW', 20, 73], ["Johan Bakayoko", 'RW', 23, 72], ["Rômulo", 'ST', 24, 75], ["Christopher Nkunku", 'ST', 29, 81], ["Marc Guiu", 'ST', 20, 71], ["Samba Konaté", 'ST', 17, 67] ] },
  { id: 'BOD', name: "Bodø/Glimt", short: 'BOD', colors: ["#ffd800", "#111111"], confidence: 'middels', squad: [
    ["Nikita Haikin", 'GK', 30, 74], ["Julian Faye Lund", 'GK', 26, 65], ["Isak Sjong", 'GK', 18, 61], ["Odin Bjørtuft", 'CB', 27, 69], ["Villads Nielsen", 'CB', 20, 66], ["Jostein Gundersen", 'CB', 29, 68], ["Haitam Aleesami", 'CB', 34, 66], ["Matias Bobo Høgsæt Jaiteh", 'CB', 17, 61], ["Mathias Blix Olsen", 'CB', 18, 61], ["Fredrik Bjørkan", 'LB', 27, 69], ["Isak Dybvik Määttä", 'LB', 24, 66], ["Fredrik Sjøvold", 'RB', 22, 70], ["Patrick Berg", 'CDM', 28, 76], ["Joshua Kitolano", 'CDM', 24, 67], ["Sondre Auklend", 'CM', 22, 67], ["Magnus Riisnæs", 'CM', 21, 67], ["Sondre Brunstad Fet", 'CM', 28, 67], ["Ulrik Saltnes", 'CM', 33, 69], ["Jens Petter Hauge", 'LW', 26, 75], ["Daniel Bassi", 'LW', 21, 65], ["Ole Didrik Blomberg", 'RW', 25, 67], ["Joel Mvuka", 'RW', 23, 67], ["Ola Brynhildsen", 'ST', 26, 69], ["Andreas Helmersen", 'ST', 27, 67] ] },
  { id: 'SLA', name: "Slavia Prague", short: 'SLA', colors: ["#d71920", "#ffffff"], confidence: 'middels', squad: [
    ["Nazar Domchak", 'GK', 19, 66], ["Jakub Markovic", 'GK', 25, 68], ["Ondrej Kolar", 'GK', 32, 67], ["Stepan Chaloupek", 'CB', 23, 71], ["David Zima", 'CB', 26, 73], ["Igoh Ogbu", 'CB', 26, 72], ["Ange N'Guessan", 'CB', 23, 69], ["Tomas Vlcek", 'CB', 25, 68], ["Mikulas Konecny", 'CB', 20, 67], ["Tomas Holes", 'CB', 33, 70], ["David Jurásek", 'LB', 26, 72], ["Samuel Isife", 'RB', 22, 69], ["David Moses", 'CM', 22, 71], ["Michal Sadílek", 'CM', 27, 73], ["Wiktor Nowak", 'CM', 22, 69], ["Toumani Diakité", 'CM', 20, 67], ["Oskar Kubiak", 'LW', 20, 65], ["Mubarak Suleiman", 'CAM', 19, 66], ["Lukas Provod", 'LW', 30, 74], ["Danijel Šturm", 'LW', 27, 70], ["Emmanuel Ayaosi", 'RW', 22, 69], ["Pavel Kacor", 'RW', 20, 66], ["Adonija Ouanda", 'RW', 21, 67], ["Mojmír Chytil", 'ST', 27, 71], ["Tomas Chory", 'ST', 31, 71] ] },
  { id: 'BAR', name: "Barcelona", short: 'BAR', colors: ["#a50044", "#004d98"], confidence: 'middels', squad: [
    ["Joan García", 'GK', 25, 76], ["Dominik Livakovic", 'GK', 31, 73], ["Wojciech Szczęsny", 'GK', 36, 80], ["Pau Cubarsí", 'CB', 19, 86], ["Eric García", 'CB', 25, 76], ["Gerard Martín", 'CB', 24, 76], ["Andreas Christensen", 'CB', 30, 80], ["Alejandro Balde", 'LB', 23, 76], ["Jules Koundé", 'RB', 28, 86], ["Xavi Espart", 'RB', 19, 72], ["Rodri", 'CDM', 30, 88], ["Marc Bernal", 'CDM', 19, 74], ["Pedri", 'CM', 24, 89], ["Gavi", 'CM', 22, 74], ["Frenkie de Jong", 'CM', 29, 86], ["Fermín López", 'CAM', 23, 85], ["Dani Olmo", 'CAM', 28, 85], ["Anthony Gordon", 'LW', 25, 84], ["Jesse Bisiwu", 'LW', 18, 68], ["Lamine Yamal", 'RW', 19, 90], ["Karim Adeyemi", 'RW', 24, 76], ["Roony Bardghji", 'RW', 21, 70], ["Raphinha", 'ST', 30, 88], ["Gabriel Jesus", 'ST', 29, 80], ["Hamza Abdelkarim", 'ST', 18, 68] ] },
  { id: 'AEK', name: "AEK Athens", short: 'AEK', colors: ["#ffd200", "#111111"], confidence: 'middels', squad: [
    ["Thomas Strakosha", 'GK', 31, 76], ["Alberto Brignoli", 'GK', 35, 67], ["Marios Balamotis", 'GK', 21, 63], ["Harold Moukoudi", 'CB', 29, 73], ["Filipe Relvas", 'CB', 27, 71], ["Martin Georgiev", 'CB', 21, 67], ["Christos Alexiou", 'CB', 21, 66], ["Stavro Pilo", 'LB', 26, 69], ["Lazaros Rota", 'RB', 29, 72], ["Kervin Arriaga", 'CDM', 28, 70], ["Hakim Sahabo", 'CDM', 21, 66], ["Kaan Kairinen", 'CM', 27, 72], ["Răzvan Marin", 'CM', 30, 72], ["Milán Vitális", 'CM', 24, 67], ["Lovro Majer", 'CAM', 28, 74], ["Dimitrios Kaloskamis", 'CAM', 21, 67], ["Mijat Gacinovic", 'CAM', 31, 70], ["João Mário", 'CAM', 33, 70], ["Aboubakary Koita", 'LW', 28, 72], ["Dereck Kutesa", 'LW', 29, 71], ["Oleksandr Zubkov", 'RW', 30, 73], ["Luka Jović", 'ST', 28, 74], ["Barnabás Varga", 'ST', 32, 73], ["Zini", 'ST', 24, 68], ["Frantzdy Pierrot", 'ST', 31, 69] ] },
  { id: 'SAB', name: "Sabah", short: 'SAB', colors: ["#1a3d7c", "#ffffff"], confidence: 'middels', squad: [
    ["Stas Pokatilov", 'GK', 34, 67], ["Amin Ramazanov", 'GK', 23, 63], ["Ravan Mirzammadov", 'GK', 21, 63], ["Steve Solvet", 'CB', 30, 68], ["Aden McCarthy", 'CB', 23, 65], ["Rahman Dashdamirov", 'CB', 27, 66], ["Júnior Almeida", 'CB', 26, 65], ["Tymoteusz Puchacz", 'LB', 27, 69], ["Akim Zedadka", 'RB', 31, 69], ["Tellur Mütallimov", 'RB', 31, 67], ["Ivan Lepinjica", 'CDM', 27, 69], ["Umarali Rakhmonaliev", 'CDM', 23, 66], ["Zinédine Ould Khaled", 'CDM', 26, 65], ["Du Queiroz", 'CM', 26, 68], ["Aleksey Isayev", 'CM', 31, 69], ["Abdulakh Khaybulayev", 'CM', 25, 64], ["Rauf Rüstamli", 'CM', 23, 64], ["Khayal Aliyev", 'LW', 22, 65], ["Joy-Lance Mickels", 'LW', 32, 69], ["Veljko Simic", 'LW', 31, 68], ["Christian Nwachukwu", 'LW', 20, 64], ["Kaheem Parris", 'RW', 26, 67], ["Xander Severina", 'RW', 25, 65], ["Carlos Eduardo", 'ST', 24, 64], ["Orphé Mbina", 'ST', 26, 65] ] },
  { id: 'COM', name: "Como", short: 'COM', colors: ["#1b4d9c", "#ffffff"], confidence: 'middels', squad: [
    ["Robert Sánchez", 'GK', 29, 80], ["Jean Butez", 'GK', 31, 75], ["Mauro Vigorito", 'GK', 36, 66], ["Jacobo Ramón", 'CB', 21, 76], ["Trevoh Chalobah", 'CB', 27, 80], ["Alberto Dossena", 'CB', 28, 72], ["Marc Oliver Kempf", 'CB', 31, 72], ["Kaiki", 'LB', 23, 72], ["Álex Valle", 'LB', 22, 72], ["Yan Couto", 'RB', 24, 73], ["Ivan Smolčić", 'RB', 26, 70], ["Máximo Perrone", 'CDM', 23, 75], ["Samuele Ricci", 'CDM', 25, 74], ["Lucas Da Cunha", 'CM', 25, 75], ["Maxence Caqueret", 'CM', 26, 75], ["Adrian Lahdo", 'CM', 18, 69], ["Luis Milla", 'CM', 32, 76], ["Nico Paz", 'CAM', 22, 83], ["Martin Baturina", 'CAM', 23, 77], ["Mattia Liberali", 'CAM', 19, 69], ["Assane Diao", 'LW', 21, 75], ["Jesús Rodríguez", 'LW', 21, 75], ["Jayden Addai", 'RW', 21, 73], ["Moise Kean", 'ST', 26, 82], ["Anastasios Douvikas", 'ST', 27, 78] ] },
  { id: 'SCP', name: "Sporting CP", short: 'SCP', colors: ["#0a7a3e", "#ffffff"], confidence: 'middels', squad: [
    ["Rui Silva", 'GK', 32, 74], ["Kaique Pereira", 'GK', 23, 68], ["Diego Callai", 'GK', 22, 66], ["Gonçalo Inácio", 'CB', 25, 83], ["Zeno Debast", 'CB', 23, 74], ["Ibrahima Ba", 'CB', 21, 73], ["Eduardo Quaresma", 'CB', 24, 73], ["Maxi Araújo", 'LB', 26, 82], ["Moncef Zekri", 'LB', 18, 66], ["Iván Fresneda", 'RB', 22, 73], ["Georgios Vagiannidis", 'RB', 25, 70], ["Salvador Blopa", 'RB', 19, 65], ["Sergi Altimira", 'CDM', 25, 74], ["Silas Andersen", 'CDM', 22, 70], ["Issa Doumbia", 'CM', 23, 73], ["João Simões", 'CM', 19, 70], ["Pedro Lima", 'CM', 23, 68], ["Rodrigo Zalazar", 'CAM', 27, 79], ["Nestory Irankunda", 'LW', 20, 71], ["Flávio Gonçalves", 'LW', 19, 70], ["Geny Catamo", 'RW', 25, 75], ["Luís Guilherme", 'RW', 20, 71], ["Luis Suárez", 'ST', 29, 82], ["Fotis Ioannidis", 'ST', 26, 76], ["Rafael Nel", 'ST', 21, 68] ] },
  { id: 'POR', name: "Porto", short: 'POR', colors: ["#1b4f9c", "#ffffff"], confidence: 'middels', squad: [
    ["Diogo Costa", 'GK', 27, 85], ["Cláudio Ramos", 'GK', 35, 67], ["João Costa", 'GK', 30, 67], ["Jakub Kiwior", 'CB', 26, 80], ["Jan Bednarek", 'CB', 30, 76], ["Nehuén Pérez", 'CB', 26, 74], ["Dominik Prpić", 'CB', 22, 68], ["Souza", 'LB', 20, 71], ["Francisco Moura", 'LB', 27, 73], ["Alberto Costa", 'RB', 23, 73], ["Martim Fernandes", 'RB', 20, 71], ["Alan Varela", 'CDM', 25, 74], ["Pablo Rosario", 'CDM', 29, 75], ["Victor Froholdt", 'CM', 20, 75], ["Seko Fofana", 'CM', 31, 75], ["In-beom Hwang", 'CM', 30, 74], ["Gabri Veiga", 'CAM', 24, 75], ["Oskar Pietuszewski", 'LW', 18, 72], ["Borja Sainz", 'LW', 25, 73], ["William Gomes", 'RW', 20, 74], ["Pepê", 'RW', 29, 77], ["Gabriel Mec", 'RW', 18, 71], ["Samu Aghehowa", 'ST', 22, 76], ["Santiago Gimenez", 'ST', 25, 73], ["André Silva", 'ST', 31, 74] ] },
  { id: 'STU', name: "Stuttgart", short: 'STU', colors: ["#ffffff", "#e32219"], confidence: 'middels', squad: [
    ["Dennis Seimen", 'GK', 21, 73], ["Fabian Bredlow", 'GK', 31, 69], ["Marius Funk", 'GK', 30, 67], ["Finn Jeltsch", 'CB', 20, 74], ["Ramon Hendriks", 'CB', 25, 74], ["Jeff Chabot", 'CB', 28, 76], ["Luca Jaquez", 'CB', 23, 71], ["Ameen Al-Dakhil", 'CB', 24, 68], ["Dan-Axel Zagadou", 'CB', 27, 69], ["Maximilian Mittelstädt", 'LB', 29, 78], ["Josha Vagnoman", 'RB', 26, 75], ["Lorenz Assignon", 'RB', 26, 72], ["Angelo Stiller", 'CDM', 25, 83], ["Atakan Karazor", 'CDM', 30, 72], ["Nikolas Nartey", 'CM', 26, 74], ["Yanik Spalt", 'CM', 19, 69], ["Grischa Prömel", 'CM', 31, 72], ["Bilal El Khannouss", 'CAM', 22, 75], ["Chris Führich", 'LW', 28, 76], ["Leo Sauer", 'LW', 20, 71], ["Jamie Leweling", 'RW', 25, 75], ["Tiago Tomás", 'RW', 24, 72], ["Ermedin Demirovic", 'ST', 28, 78], ["Dzenan Pejcinovic", 'ST', 21, 74], ["Deniz Undav", 'ST', 30, 80] ] },
  { id: 'LIL', name: "Lille", short: 'LIL', colors: ["#e01e13", "#24216a"], confidence: 'middels', squad: [
    ["Berke Özer", 'GK', 26, 76], ["Orlando Gill", 'GK', 26, 72], ["Nathan Ngoy", 'CB', 23, 76], ["Alexsandro", 'CB', 27, 76], ["Tanguy Nianzou", 'CB', 24, 68], ["Isaac Cossier", 'CB', 20, 67], ["Romain Perraud", 'LB', 29, 74], ["Calvin Verdonk", 'LB', 29, 71], ["Tiago Santos", 'RB', 24, 71], ["Maxima Goffi", 'RB', 18, 67], ["Loun Srdanovic", 'RB', 20, 66], ["Ngal'ayel Mukau", 'CDM', 22, 73], ["Nabil Bentaleb", 'CDM', 32, 73], ["Benjamin André", 'CDM', 36, 70], ["Maurits Kjærgaard", 'CM', 23, 70], ["Hákon Arnar Haraldsson", 'CAM', 23, 75], ["Soriba Diaoune", 'LW', 19, 70], ["Başar Önal", 'LW', 22, 70], ["Osame Sahraoui", 'LW', 25, 69], ["Dilane Bakwa", 'RW', 24, 74], ["Ethan Mbappé", 'RW', 19, 70], ["Gaëtan Perrin", 'RW', 30, 72], ["Ayase Ueda", 'ST', 28, 78], ["Hamza Igamane", 'ST', 24, 72] ] },
  { id: 'VIL', name: "Villarreal", short: 'VIL', colors: ["#ffe667", "#005187"], confidence: 'middels', squad: [
    ["Luiz Júnior", 'GK', 25, 72], ["Péter Gulácsi", 'GK', 36, 68], ["Rubén Gómez", 'GK', 24, 64], ["Renato Veiga", 'CB', 23, 75], ["Logan Costa", 'CB', 25, 72], ["Pau Navarro", 'CB', 21, 72], ["Juan Foyth", 'CB', 28, 74], ["Carlos Romero", 'LB', 25, 74], ["Sergi Cardona", 'LB', 27, 74], ["Santiago Mouriño", 'RB', 24, 73], ["Alex Freeman", 'RB', 22, 72], ["Pape Gueye", 'CM', 27, 81], ["Carlos Macià", 'CM', 18, 70], ["Nathan Saliba", 'CM', 22, 72], ["Santi Comesaña", 'CM', 30, 75], ["Alassane Diatta", 'CM', 21, 69], ["Alberto Moleiro", 'LW', 23, 82], ["Nízar El Jmili", 'LW', 22, 63], ["Ilias Akhomach", 'RW', 22, 72], ["Tajon Buchanan", 'RW', 27, 75], ["Nicolas Pépé", 'RW', 31, 74], ["Georges Mikautadze", 'ST', 26, 81], ["Tani Oluwaseyi", 'ST', 26, 73], ["Ayoze Pérez", 'ST', 33, 75], ["Gerard Moreno", 'ST', 34, 70] ] },
  { id: 'NAP', name: "Napoli", short: 'NAP', colors: ["#12a0d7", "#ffffff"], confidence: 'middels', squad: [
    ["Vanja Milinković-Savić", 'GK', 29, 81], ["Alex Meret", 'GK', 29, 81], ["Nikita Contini", 'GK', 30, 67], ["Alessandro Buongiorno", 'CB', 27, 78], ["Sam Beukema", 'CB', 28, 77], ["Rafa Marín", 'CB', 24, 73], ["Benoît Badiashile", 'CB', 25, 72], ["Amir Rrahmani", 'CB', 32, 81], ["Luca Marianucci", 'CB', 22, 70], ["Mathías Olivera", 'LB', 29, 77], ["Costantino Favasuli", 'RB', 22, 70], ["Giovanni Di Lorenzo", 'RB', 33, 82], ["Billy Gilmour", 'CDM', 25, 73], ["Stanislav Lobotka", 'CDM', 32, 84], ["Scott McTominay", 'CM', 30, 86], ["Frank Anguissa", 'CM', 31, 78], ["Antonio Vergara", 'CAM', 23, 73], ["Kevin De Bruyne", 'CAM', 35, 85], ["Alisson Santos", 'LW', 24, 74], ["Noa Lang", 'LW', 27, 77], ["David Neres", 'RW', 29, 78], ["Matteo Politano", 'RW', 33, 75], ["Rasmus Højlund", 'ST', 23, 82], ["Lorenzo Lucca", 'ST', 26, 77], ["Giovane", 'ST', 23, 72] ] },
  { id: 'VIK', name: "Viking", short: 'VIK', colors: ["#003da5", "#ffffff"], confidence: 'middels', squad: [
    ["Lubomir Belko", 'GK', 23, 67], ["Arild Østbø", 'GK', 34, 66], ["Erlend Jacobsen", 'GK', 26, 64], ["Henrik Falchener", 'CB', 22, 68], ["Jesper Daland", 'CB', 25, 67], ["Gianni Stensness", 'CB', 26, 67], ["Anders Bærtelsen", 'CB', 25, 65], ["Kristoffer Haugen", 'LB', 31, 68], ["Henrik Heggheim", 'RB', 24, 66], ["Herman Haugen", 'RB', 25, 64], ["Sondre Bjørshol", 'RB', 31, 67], ["Joe Bell", 'CDM', 26, 70], ["Kristoffer Askildsen", 'CM', 24, 67], ["Simen Kvia-Egeskog", 'CM', 22, 66], ["Ruben Alte", 'CM', 25, 65], ["Henrik Bjørdal", 'CM', 28, 67], ["Jakob Segadal Hansen", 'CAM', 20, 66], ["Ola Visted", 'CAM', 20, 63], ["Edvin Austbø", 'LW', 20, 69], ["Zlatko Tripic", 'LW', 33, 70], ["Niklas Fuglestad", 'RW', 19, 63], ["Erik Botheim", 'ST', 25, 68], ["Peter Christiansen", 'ST', 26, 69], ["Veton Berisha", 'ST', 31, 68], ["Romano Postema", 'ST', 23, 65] ] },
  { id: 'FEY', name: "Feyenoord", short: 'FEY', colors: ["#e00000", "#ffffff"], confidence: 'middels', squad: [
    ["Tjark Ernst", 'GK', 23, 69], ["Florian Kastenmeier", 'GK', 29, 69], ["Liam Bossin", 'GK', 30, 67], ["Mika Mármol", 'CB', 25, 72], ["Thijs Kraaijeveld", 'CB', 19, 68], ["Tsuyoshi Watanabe", 'CB', 29, 73], ["Jeremiah St. Juste", 'CB', 30, 72], ["Thomas Beelen", 'CB', 25, 67], ["Jordan Bos", 'LB', 24, 71], ["Javi López", 'LB', 24, 70], ["Gijs Smal", 'LB', 29, 72], ["Givairo Read", 'RB', 20, 74], ["Oussama Targhalline", 'CDM', 24, 73], ["Charles Vanhoutte", 'CDM', 28, 73], ["Gjivai Zechiël", 'CM', 22, 74], ["Jakub Moder", 'CM', 27, 72], ["Luciano Valente", 'CAM', 23, 74], ["Sem Steijn", 'CAM', 25, 70], ["Tobias van den Elshout", 'CAM', 19, 65], ["Reiss Nelson", 'LW', 27, 72], ["Anis Hadj Moussa", 'RW', 24, 75], ["Jerayno Schaken", 'RW', 17, 68], ["Gonçalo Borges", 'RW', 25, 68], ["Nacho Ferri", 'ST', 22, 72], ["Shaqueel van Persie", 'ST', 20, 68] ] },
  { id: 'SLO', name: "Slovan Bratislava", short: 'SLO', colors: ["#7fb2e5", "#ffffff"], confidence: 'middels', squad: [
    ["Dominik Takac", 'GK', 27, 69], ["Aleksandar Popovic", 'GK', 27, 68], ["Matus Macik", 'GK', 33, 68], ["Svetozar Markovic", 'CB', 26, 69], ["Kenan Bajric", 'CB', 31, 70], ["Sahmkou Camara", 'CB', 23, 66], ["Sandro Cruz", 'LB', 25, 66], ["Samuel Kozlovsky", 'LB', 27, 66], ["César Blackman", 'RB', 28, 70], ["Peter Pokorný", 'CDM', 25, 67], ["Cristian Martínez", 'CDM', 29, 69], ["Danylo Ignatenko", 'CDM', 29, 68], ["Rahim Ibrahim", 'CM', 25, 66], ["Daiki Matsuoka", 'CM', 25, 65], ["Alen Mustafic", 'CM', 27, 65], ["Artur Gajdos", 'CAM', 22, 65], ["Nino Marcelli", 'LW', 21, 70], ["Alasana Yirajang", 'LW', 22, 66], ["Alexej Maros", 'LW', 21, 64], ["Suleiman Camara", 'RW', 25, 66], ["Tigran Barseghyan", 'RW', 33, 70], ["Mykola Kukharevych", 'ST', 25, 66], ["Andraž Šporar", 'ST', 32, 70], ["Roman Cerepkai", 'ST', 24, 65], ["Adam Griger", 'ST', 22, 64] ] },
);
/* ---------- Nationalities (Champions League mode team bonus) ----------
   Transfermarkt first citizenship for every player in the 36 CL squads (Dec 2026). code: [country, 'name|name|...'] */
PLAYER_DATA.nations = {
  ESP: ['Spain', 'Robert Sánchez|Jacobo Ramón|Álex Valle|Luis Milla|Jesús Rodríguez|Gabri Veiga|Borja Sainz|Samu Aghehowa|David Raya|Kepa Arrizabalaga|Cristhian Mosquera|Martín Zubimendi|Mikel Merino|Yarek Gasiorowski|Mika Mármol|Javi López|Nacho Ferri|Rubén Gómez|Pau Navarro|Carlos Romero|Sergi Cardona|Carlos Macià|Santi Comesaña|Alberto Moleiro|Nízar El Jmili|Ayoze Pérez|Gerard Moreno|Salvi Esquivel|Marc Pubill|Robin Le Normand|Jorge Domínguez|Alejandro Grimaldo|Dani Martínez|Marcos Llorente|Pablo Barrios|Rodrigo Mendoza|Koke|Álex Baena|Arnau Ortiz|Iván Fresneda|Sergi Altimira|Pau Torres|Fabián Ruiz|Dro Fernández|Ferran Torres|Dean Huijsen|Raúl Asencio|Marc Cucurella|Álvaro Carreras|Thiago Pitarch|Carlos Espí|Álvaro Valles|Diego Conde|Diego Llorente|Marc Bartra|Fran García|Ángel Ortiz|Héctor Bellerín|Marc Roca|Pablo Fornals|Dani Ceballos|Isco|Iker Losada|Rodrigo Riquelme|Aitor Ruibal|José Antonio Morante|Josep Martínez|Mario Hermoso|Joan García|Pau Cubarsí|Eric García|Gerard Martín|Alejandro Balde|Xavi Espart|Rodri|Marc Bernal|Pedri|Gavi|Brian Fariñas|Fermín López|Dani Olmo|Lamine Yamal|Marco Asensio|Rafa Marín|Jan Virgili|Marc Guiu|Víctor Muñoz'],
  FRA: ['France', "Rayan Cherki|Jean Butez|Lucas Da Cunha|Maxence Caqueret|Illan Meslier|William Saliba|El Chadaille Bitshiabu|Lesley Ugochukwu|Kiliann Sildillia|Alassane Pléa|Tanguy Nianzou|Isaac Cossier|Romain Perraud|Maxima Goffi|Benjamin André|Soriba Diaoune|Dilane Bakwa|Ethan Mbappé|Gaëtan Perrin|Olivier Giroud|Dayot Upamecano|Sacha Boey|Michael Olise|Noah Codjo-Evora|Zinédine Ould Khaled|Younes Lachaab|Robin Risser|Mathieu Gorgelin|Régis Gurtner|Ilan Jourdren|Ismaëlo Ganiou|Jean-Clair Todibo|Kyllian Antonio|Jonathan Gradit|Matthieu Udol|Ruben Aguilar|Michaël Cuisance|Florian Thauvin|Odsonne Édouard|Florian Sotoca|Ange N'Guessan|Joane Gadou|Leny Yoro|Boubacar Kamara|Lucas Chevalier|Lucas Hernández|Lucas Digne|David Boly|Warren Zaïre-Emery|Senny Mayulu|Quentin Ndjantou|Désiré Doué|Maghnes Akliouche|Ousmane Dembélé|Ibrahima Konaté|Ferland Mendy|Aurélien Tchouaméni|Eduardo Camavinga|Kylian Mbappé|Benjamin Pavard|Andy Diouf|Marcus Thuram|Manu Koné|Jules Koundé|Dan-Axel Zagadou|Lorenz Assignon|Ramiz Harakaté|N'Golo Kanté|Mattéo Guendouzi|Benoît Badiashile|Samba Coulibaly|Félix Lemaréchal|Castello Lukeba|Maxime Estève|Abdoul Koné|Tidiam Gomis|Christopher Nkunku|Samba Konaté|Jérémy Jacquet|Bradley Barcola|Hugo Ekitiké"],
  NOR: ['Norway', 'Erling Haaland|Martin Ødegaard|Alexander Sørloth|Julian Faye Lund|Isak Sjong|Martin Lund Andersen|Odin Bjørtuft|Jostein Gundersen|Haitam Aleesami|Matias Bobo Høgsæt Jaiteh|Mathias Blix Olsen|Tobias Solbakken|Fredrik Bjørkan|Isak Dybvik Määttä|Fredrik Sjøvold|Kasper Solhaug|Patrick Berg|Joshua Kitolano|Erling Eliassen|Jesper Rabben Nygård|Sondre Auklend|Magnus Riisnæs|Sondre Brunstad Fet|Ulrik Saltnes|Teo Ingilæ|Levi Monsen Yeboah|Jens Petter Hauge|Daniel Bassi|Hindrin Chooly|Ole Didrik Blomberg|Joel Mvuka|Ola Brynhildsen|Andreas Helmersen|Jakob Strand|Julian Ryerson|Arild Østbø|Erlend Jacobsen|Henrik Falchener|Jesper Daland|Rasmus Gjelsvik Steigen|Anders Fiskum Larsen|Kristoffer Haugen|Viljar Vevatne|Vetle Auklend|Jonathan Debes|Henrik Heggheim|Herman Haugen|Sondre Bjørshol|Mats Sekse Johannesen|Tobias Moi|Henrik Kvelvane|Kristoffer Askildsen|Simen Kvia-Egeskog|Ruben Alte|Henrik Bjørdal|Jacob Nordbø Middelthon|Jakob Segadal Hansen|Ola Visted|Sondre Bakken|Edvin Austbø|Zlatko Tripic|Niklas Fuglestad|Erik Botheim|Veton Berisha|Christopher Salvesen-Svenning|Sondre Tveiten|Hugo Vetlesen|Ørjan Nyland|Antonio Nusa'],
  GER: ['Germany', 'Marc Oliver Kempf|Kai Havertz|İlkay Gündoğan|Leroy Sané|Tjark Ernst|Florian Kastenmeier|Jonas Urbig|Manuel Neuer|Sven Ulreich|Jonathan Tah|Nathaniel Brown|Aleksandar Pavlović|Joshua Kimmich|Tom Bischof|Lennart Karl|Jamal Musiala|Tim Binder|Serge Gnabry|Alexander Meyer|Patrick Drewes|Silas Ostrzinski|Nico Schlotterbeck|Waldemar Anton|Emre Can|Mussa Kaba|Felix Nmecha|Maximilian Beier|Leon Goretzka|Antonio Rüdiger|Yann Bisseck|Karim Adeyemi|Dennis Seimen|Fabian Bredlow|Marius Funk|Stefan Drljaca|Finn Jeltsch|Jeff Chabot|Maximilian Mittelstädt|Josha Vagnoman|Angelo Stiller|Grischa Prömel|Ertugrul Yigit|Jarzinho Malanga|Chris Führich|Justin Diehl|Jamie Leweling|Dzenan Pejcinovic|Deniz Undav|Wisdom Mike|Nicolò Tresoldi|Leopold Zingerle|Lukas Klostermann|David Raum|Max Finkgräfe|Ridle Baku|Benjamin Henrichs|Benno Kaltefleiter|Rocco Reitz|Assan Ouédraogo|Brajan Gruda|Viggo Gebel|Florian Wirtz'],
  BRA: ['Brazil', 'Vitor Reis|Allan|Kaiki|Yan Couto|Souza|William Gomes|Pepê|Gabriel Mec|Gabriel|Bruno Guimarães|Gabriel Sara|Mauro Júnior|Luiz Júnior|Alexsandro|Júnior Almeida|Du Queiroz|Carlos Eduardo|Kaique Pereira|Diego Callai|Pedro Lima|Luís Guilherme|Kauã Prates|Andrey Santos|Matheus Cunha|João Gomes|Alysson|Marquinhos|Lucas Beraldo|Éder Militão|Vinicius Junior|Rodrygo|Endrick|Natan|Antony|Carlos Augusto|Luis Henrique|Wesley|Raphinha|Gabriel Jesus|Marlon|Pedro Henrique|Vinícius Tobias|Marlon Gomes|Isaque|Newerton|Eguinaldo|Ryan Roberto|Alisson|Pedrinho|Gabriel Carvalho|Bruninho|Lucas Ferreira|Kauã Elias|Luca Meirelles|João Tornich|Ederson|Alisson Santos|David Neres|Giovane|Rômulo|Gabriel Magalhães'],
  ENG: ['England', "Marcus Bettinelli|Marc Guéhi|Nico O'Reilly|Rico Lewis|Elliot Anderson|Phil Foden|Ryan McAidoo|Trevoh Chalobah|Chris Smalling|Ezri Konsa|Ben White|Myles Lewis-Skelly|Declan Rice|Eberechi Eze|Bukayo Saka|Max Dowman|Noni Madueke|Reiss Nelson|Harry Kane|Jesse Derry|Jobe Bellingham|Ethan Nwaneri|Tom Heaton|Ayden Heaven|Harry Maguire|Luke Shaw|Harry Amass|Kobbie Mainoo|Mason Mount|Marcus Rashford|Shea Lacey|James Wright|Taylor Harwood-Bellis|Tyrone Mings|Ross Barkley|George Hemmings|Brian Madjo|Tammy Abraham|Manasse Kianga|Trent Alexander-Arnold|Jude Bellingham|John Stones|Djed Spence|Curtis Jones|Anthony Gordon|Archie Brown|Mason Greenwood|Freddie Potts|Freddie Woodman|Harvey Davies|Joe Gomez|Luke Chambers|Trey Nyoni|James McConnell|Rio Ngumoha|Jayden Danns|Nico O’Reilly"],
  NED: ['Netherlands', 'Jayden Addai|Jurriën Timber|Nick Olij|Tijn Smolenaars|Lutsharel Geertruida|Ryan Flamingo|Fabian Merién|Jerdy Schouten|Sven Mijnans|Guus Til|Ruben van Bommel|Sami Ouaissa|Sam Lammers|Thijs Kraaijeveld|Jeremiah St. Juste|Thomas Beelen|Tijme Wessels|Gijs Smal|Givairo Read|Bart Nieuwkoop|Mats Deijl|Gjivai Zechiël|Luciano Valente|Sem Steijn|Tobias van den Elshout|Jivayno Zinhagel|Jerayno Schaken|Shaqueel van Persie|Joey Veerman|Matthijs de Ligt|Joshua Zirkzee|Marco Bizot|Ian Maatsen|Lamare Bogarde|Denzel Dumfries|Essiën Bassey|Romano Postema|Devyne Rensch|Marten de Roon|Donyell Malen|Frenkie de Jong|Ramon Hendriks|Xavier Mbuyamba|Jayden Oosterwolde|Nathan Aké|Sam Beukema|Noa Lang|Virgil van Dijk|Jeremie Frimpong|Ryan Gravenberch|Cody Gakpo'],
  ITA: ['Italy', 'Gianluigi Donnarumma|Mauro Vigorito|Alberto Dossena|Edoardo Goldaniga|Samuele Ricci|Mattia Liberali|Moise Kean|Riccardo Calafiori|Issa Doumbia|Luca Reggiani|Filippo Mane|Samuele Inácio|Matteo Ruggeri|Alessandro Longoni|Ivan Provedel|Raffaele Di Gennaro|Alessandro Bastoni|Federico Dimarco|Nicolò Barella|Pio Esposito|Pierluigi Gollini|Daniele Ghilardi|Gianluca Mancini|Emanuele Lulli|Bryan Cristante|Niccolò Pisilli|Lorenzo Pellegrini|Antonio Arena|Alex Meret|Nikita Contini|Claudio Pugliese|Alessandro Buongiorno|Luca Marianucci|Leonardo Spinazzola|Costantino Favasuli|Giovanni Di Lorenzo|Antonio Vergara|Matteo Politano|Lorenzo Lucca|Gianluca Okon-Engstler|Alberto Brignoli|Giovanni Leoni|Federico Chiesa'],
  POR: ['Portugal', 'Rúben Dias|Matheus Nunes|Diogo Costa|Cláudio Ramos|João Costa|Francisco Moura|Alberto Costa|Martim Fernandes|Vasco Sousa|Duarte Cunha|André Silva|Rafael Leão|Gonçalo Borges|Renato Veiga|Tiago Santos|Tiago Morais|David Santos Daiber|Rodrigo Fernandes|Mezian Mesloub|Rui Silva|Gonçalo Inácio|Eduardo Quaresma|Eduardo Felicíssimo|Nuno Santos|Rodrigo Dias|Salvador Blopa|João Simões|Flávio Gonçalves|Rafael Nel|Fábio Silva|Diogo Dalot|Bruno Fernandes|Nuno Mendes|Vitinha|João Neves|Bernardo Silva|Rodrigo Mora|João Cancelo|Tiago Tomás|Nélson Semedo|Carlos Forbs|Filipe Relvas|João Mário'],
  TUR: ['Türkiye', 'Uğurcan Çakır|Jankat Yılmaz|Günay Güvenç|Arda Yılmaz|Enes Emre Büyük|Abdülkerim Bardakcı|Kaan Ayhan|Arda Ünyay|Eren Elmalı|Kazımcan Karataş|Eyüp Aydın|Barış Alper Yılmaz|Berat Luş|Yunus Akgün|Deniz Gül|Ada Yüzgeç|Berke Özer|Başar Önal|Arda Güler|Hakan Çalhanoğlu|Atakan Karazor|Tarık Çetin|Mert Günok|Kuzey Sapaz|Yiğit Efe Demir|Levent Mercan|Mert Müldür|İsmail Yüksek|Bartuğ Elmaz|İrfan Can Kahveci|Mert Hakan Yandaş|Kerem Aktürkoğlu|Oğuz Aydın|Alaettin Ekici|Çağrı Balta'],
  BEL: ['Belgium', 'Jérémy Doku|Noah Fernandez|Charles Vanhoutte|Nathan Ngoy|Thorgan Hazard|Zeno Debast|Senne Lammens|Youri Tielemans|Amadou Onana|Mika Godts|Thibaut Courtois|Jesse Bisiwu|Ameen Al-Dakhil|Romelu Lukaku|Kevin De Bruyne|Nordin Jackers|Argus Vanden Driessche|Axl De Corte|Jorne Spileers|Brandon Mechele|Joaquin Seys|Matteo Dams|Kyriani Sabbe|Hugo Siquet|Lynnt Audoor|Hans Vanaken|Romeo Vermant|Maarten Vandevoordt|Johan Bakayoko'],
  ARG: ['Argentina', 'Gerónimo Rulli|Enzo Fernández|Máximo Perrone|Nico Paz|Nehuén Pérez|Alan Varela|Armando Güner|Juan Foyth|Juan Musso|Cristian Romero|Giuliano Simeone|Julián Álvarez|Lisandro Martínez|Emiliano Buendía|Alejandro Garnacho|Valentín Gómez|Giovani Lo Celso|Lautaro Martínez|Leonardo Balerdi|Nahuel Molina|Matías Soulé|Paulo Dybala|Santiago Castro|Alexis Mac Allister'],
  CZE: ['Czechia', 'Matěj Kovář|Jakub Markovic|Ondrej Kolar|Stepan Chaloupek|David Zima|Tomas Vlcek|Mikulas Konecny|Tomas Holes|David Jurásek|Jakub Kolísek|Elias Pitak|Michal Sadílek|Lukas Provod|Pavel Kacor|Mojmír Chytil|Tomas Chory|Jurij Medvedev|Kryštof Daněk|Vítězslav Jaroš'],
  UKR: ['Ukraine', 'Nazar Domchak|Danylo Ignatenko|Mykola Kukharevych|Ilya Zabarnyi|Andriy Lunin|Dmytro Riznyk|Kiril Fesyun|Denys Tvardovskyi|Tymur Puzankov|Mykola Matvienko|Valeriy Bondar|Viktor Korniyenko|Oleksandr Karavaev|Dmytro Kryskiv|Yegor Nazaryna|Viktor Tsukanov|Oleg Ocheretko|Maryan Shved|Oleksandr Zubkov'],
  GRE: ['Greece', 'Anastasios Douvikas|Christos Tzolis|Georgios Vagiannidis|Sotiris Alexandropoulos|Fotis Ioannidis|Konstantinos Karetsas|Giannis Konstantelias|Kōnstantinos Koulierakīs|Marios Balamotis|Christos Alexiou|Charalampos Lykogiannis|Lazaros Rota|Spyros Christakopoulos|Dimitrios Kaloskamis|Petros Mantalos|Zois Karargyris|Konstantinos Tsimikas|Kostas Tsimikas'],
  AUT: ['Austria', 'Paul Wanner|Konrad Laimer|Samson Baidoo|Carney Chukwuemeka|Marcel Sabitzer|Kevin Wimmer|Yanik Spalt|Lukas Jungwirth|Tobias Schützenauer|Fabian Schillinger|Sascha Horvath|Alessandro Schöpf|Florian Flecker|Sasa Kalajdzic|Christoph Lang|Nicolas Seiwald|Christoph Baumgartner'],
  SVK: ['Slovakia', 'Dávid Hancko|Ivan Schranz|Dominik Takac|Matus Macik|Samuel Kozlovsky|Peter Pokorný|Artur Gajdos|Leo Hofstädter|Nino Marcelli|Alexej Maros|Matus Tomasko|Roman Cerepkai|Adam Griger|Lubomir Belko|Leo Sauer|Milan Škriniar|Stanislav Lobotka'],
  MAR: ['Morocco', 'Ayyoub Bouaddi|Amir Bouhamdi|Oussama Targhalline|Ilias Akhomach|Osame Sahraoui|Hamza Igamane|Ismael Saibari|Moncef Zekri|Noussair Mazraoui|Achraf Hakimi|Brahim Díaz|Elias Dahman|Abde Ezzalzouli|Bilal El Khannouss|Neil El Aynaoui'],
  CRO: ['Croatia', 'Josko Gvardiol|Mateo Kovacic|Ivan Smolčić|Martin Baturina|Dominik Prpić|Ivan Perisic|Josip Stanišić|Ivan Lepinjica|Franjo Ivanović|Petar Sučić|Dominik Livakovic|Robert Ljubičić|Domagoj Vida|Lovro Majer|Joško Gvardiol|Mateo Kovačić'],
  SEN: ['Senegal', 'Iliman Ndiaye|Assane Diao|Ismail Jakobs|Pape Gueye|Alassane Diatta|Bara Sapoko Ndiaye|Abdallah Sima|Hamidou Kante|Ibrahima Ba|Modou Kéba Cissé|Ibrahim Mbaye|Nicolas Jackson|Amara Diouf|Mamadou Diakhon'],
  DEN: ['Denmark', 'Victor Froholdt|Mikkel Bro Hansen|Maurits Kjærgaard|Morten Hjulmand|Villads Nielsen|Silas Andersen|Patrick Dorgu|Anders Bærtelsen|Peter Christiansen|Andreas Christensen|Nikolas Nartey|Kasper Jørgensen|Rasmus Højlund'],
  POL: ['Poland', 'Jakub Kiwior|Jan Bednarek|Oskar Pietuszewski|Jakub Moder|Tymoteusz Puchacz|Maik Nawrocki|Michał Skóraś|Wiktor Nowak|Oskar Kubiak|Matty Cash|Piotr Zieliński|Wojciech Szczęsny'],
  NGA: ['Nigeria', 'Zaidu|Victor Osimhen|Ademola Lookman|Christian Nwachukwu|Igoh Ogbu|Samuel Isife|David Moses|Mubarak Suleiman|Emmanuel Ayaosi|Prosper Obah|Moses Usor'],
  SRB: ['Serbia', 'Filip Kostic|Veljko Simic|Aleksandar Popovic|Svetozar Markovic|Aleksandar Stanković|Mile Svilar|Ognjen Mimović|Vanja Milinković-Savić|Mijat Gacinovic|Luka Jović|Andrija Maksimovic'],
  URU: ['Uruguay', 'Lucas Torreira|Santiago Mouriño|Maxi Araújo|Rodrigo Zalazar|Manuel Ugarte|Federico Valverde|Facundo Bernal|Alan Matturro|Mathías Olivera|Ronald Araújo'],
  SUI: ['Switzerland', 'Loun Srdanovic|Gregor Kobel|Johan Manzambi|Manuel Akanji|Luca Jaquez|Leonidas Stergiou|Yann Sommer|Cheveyo Tsawa|Andrej Vasovic|Dereck Kutesa'],
  CIV: ['Ivory Coast', 'Seko Fofana|Wilfried Singo|Nicolas Pépé|Toumani Diakité|Amad Diallo|Yan Diomande|Ange-Yoan Bonny|Evan Ndicka'],
  USA: ['United States', 'Sergiño Dest|Ricardo Pepi|Alex Freeman|Johnny Cardoso|Mathis Albert|Giorgio De Marzi|George Bello|Samuel Adeniran'],
  AZE: ['Azerbaijan', 'Amin Ramazanov|Ravan Mirzammadov|Rahman Dashdamirov|Tellur Mütallimov|Aleksey Isayev|Abdulakh Khaybulayev|Rauf Rüstamli|Khayal Aliyev'],
  HUN: ['Hungary', 'Roland Sallai|Péter Gulácsi|Milán Vitális|Barnabás Varga|Willi Orbán|Milos Kerkez|Dominik Szoboszlai'],
  JPN: ['Japan', 'Kodai Sano|Tsuyoshi Watanabe|Ayase Ueda|Hiroki Ito|Zion Suzuki|Daiki Matsuoka|Wataru Endo'],
  CAN: ['Canada', 'Nathan Saliba|Tajon Buchanan|Tani Oluwaseyi|Jonathan David|Alphonso Davies|Adonija Ouanda|Nael Kane'],
  ALG: ['Algeria', 'Rayan Aït-Nouri|Anis Hadj Moussa|Nabil Bentaleb|Akim Zedadka|Yacine Titraoui|Ramy Bensebaini'],
  COD: ['DR Congo', "Willy Kambwala|Ngal'ayel Mukau|Junior Kadile|Aaron Wan-Bissaka|Manoël Verhaeghe|Ezechiel Banzuzi"],
  SWE: ['Sweden', 'Adrian Lahdo|Viktor Gyökeres|Daniel Svensson|Victor Lindelöf|Roony Bardghji|Alexander Isak'],
  COL: ['Colombia', 'Davinson Sánchez|Luis Díaz|Luis Suárez|Nelson Deossa|Cucho Hernández|Devis Vásquez'],
  SVN: ['Slovenia', 'Jan Oblak|Danijel Šturm|Benjamin Šeško|Kenan Bajric|Andraž Šporar|Tian Nai Koren'],
  ECU: ['Ecuador', 'Piero Hincapié|Jhoanner Chávez|Justin Lerma|Willian Pacho|Joel Ordóñez'],
  MLI: ['Mali', 'Gaoussou Diarra|Souleymane Sagnan|Amadou Haidara|Cheikne Kébé|Dorgeles Nene'],
  CMR: ['Cameroon', 'Carlos Baleba|Bryan Mbeumo|Yvan Dibango|Frank Anguissa|Harold Moukoudi'],
  GHA: ['Ghana', 'Antoine Semenyo|Rahim Ibrahim|Kelvin Frimpong|Kojo Oppong'],
  KOR: ['South Korea', 'In-beom Hwang|Kang-in Lee|Min-jae Kim|Han-beom Lee'],
  BIH: ['Bosnia', 'Esmir Bajraktarevic|Nidal Celik|Alen Mustafic|Ermedin Demirovic'],
  GEO: ['Georgia', 'Georges Mikautadze|Khvicha Kvaratskhelia|Irakli Azarovi|Giorgi Mamardashvili'],
  SCO: ['Scotland', 'Tyler Fletcher|John McGinn|Billy Gilmour|Scott McTominay'],
  MEX: ['Mexico', 'Santiago Gimenez|Obed Vargas|Álvaro Fidalgo'],
  RUS: ['Russia', 'Aleksey Batrakov|Nikita Haikin|Matvey Safonov'],
  CUW: ['Curacao', 'Armando Obispo|Shuryjano Cornecion|Xander Severina'],
  AUS: ['Australia', 'Jordan Bos|Nestory Irankunda|Gianni Stensness'],
  GAM: ['Gambia', 'Assan Sanyang|Alasana Yirajang|Suleiman Camara'],
  PAN: ['Panama', 'César Blackman|Cristian Martínez|Andrés Andrade'],
  KVX: ['Kosovo', 'Art Smakaj|Vedat Muriqi|Amir Rrahmani'],
  UZB: ['Uzbekistan', 'Abdukodir Khusanov|Umarali Rakhmonaliev'],
  DOM: ['Dominican Republic', 'Pablo Rosario|Junior Firpo'],
  GAB: ['Gabon', 'Mario Lemina|Orphé Mbina'],
  BFA: ['Burkina Faso', 'Adamo Nagalo|Lassina Traoré'],
  CPV: ['Cape Verde', 'Ayoni Santos|Logan Costa'],
  ROU: ['Romania', 'Dennis Man|Răzvan Marin'],
  IRL: ['Ireland', 'Liam Bossin|Troy Parrott'],
  SUR: ['Suriname', 'Mannou Berger|Melayro Bogarde'],
  ISL: ['Iceland', 'Hákon Arnar Haraldsson|Amin Cosic'],
  FIN: ['Finland', 'Milton Käld|Kaan Kairinen'],
  RWA: ['Rwanda', 'Joy-Lance Mickels|Hakim Sahabo'],
  JAM: ['Jamaica', 'Kaheem Parris|Miguel Freckleton'],
  GUI: ['Guinea', 'Serhou Guirassy|Sahmkou Camara'],
  WAL: ['Wales', 'Karl Darlow|Lewis Koumas'],
  NIR: ['Northern Ireland', 'Dermot Mee|Conor Bradley'],
  ANG: ['Angola', 'Sandro Cruz|Zini'],
  ARM: ['Armenia', 'Tigran Barseghyan|Henrikh Mkhitaryan'],
  ALB: ['Albania', 'Thomas Strakosha|Stavro Pilo'],
  GNB: ['Guinea-Bissau', 'Renato Nhaga'],
  PAR: ['Paraguay', 'Orlando Gill'],
  IDN: ['Indonesia', 'Calvin Verdonk'],
  KAZ: ['Kazakhstan', 'Stas Pokatilov'],
  GLP: ['Guadeloupe', 'Steve Solvet'],
  RSA: ['South Africa', 'Aden McCarthy'],
  KSA: ['Saudi Arabia', 'Saud Abdulhamid'],
  MNE: ['Montenegro', 'Andrija Bulatović'],
  MOZ: ['Mozambique', 'Geny Catamo'],
  LUX: ['Luxembourg', 'Enzo dos Santos'],
  NZL: ['New Zealand', 'Joe Bell'],
  EGY: ['Egypt', 'Hamza Abdelkarim'],
  TUN: ['Tunisia', 'Alaa Ghram'],
  VEN: ['Venezuela', 'Gleiker Mendoza'],
  LBY: ['Libya', 'Daniel Elfadli'],
  BUL: ['Bulgaria', 'Martin Georgiev'],
  HON: ['Honduras', 'Kervin Arriaga'],
  MTN: ['Mauritania', 'Aboubakary Koita'],
  HAI: ['Haiti', 'Frantzdy Pierrot'],
};

'use strict';
/* =====================================================================
   DRAFT & SIM: VENNE-LIGA — app core
   Layers (top → bottom):
     1. CONFIG / rules        static constants
     2. DB                    normalized player index built from PLAYER_DATA
     3. RNG                   seeded, stored inside gameState (deterministic → syncable)
     4. Engines               Draft, Sim, Dilemmas — mutate gameState only, never touch the DOM
     5. Store                 the single gameState + dispatch(type, payload) + subscribe()
     6. Controller            timers, bot turns, reel landing (side effects only)
     7. UI                    render(gameState) → HTML, event delegation
   For room-code multiplayer (v2): send actions to the backend instead of
   calling ACTIONS directly, and call Store.replaceState() with the synced state.
   ===================================================================== */

/* ---------------- 1. CONFIG ---------------- */
const CONFIG = {
  maxManagers: 8,
  draftRounds: 11,
  pickSeconds: 15,
  heroChance: 0.10,  // chance a draft spin lands on the Cult Heroes 5-a-side (Fredrik, 13 Dec: 1 in 10, raised from 1 in 20)
  // "?" event timers scale with the number of human managers: [1 human, 8 humans], linear in between.
  dilemmaSeconds: [28, 14],   // decisions (Valg, Sjansespill)
  quickEventSeconds: [8, 4],  // gifts and setbacks: quick two-way choices, no hand-over screen
  maxRelics: 3,        // Fredrik, 13 Dec: 3 slots (was 2)
  // Relic strengths (Fredrik, 14 Dec balance audit). The engine and every relic text read these.
  // Multipliers are fractions (0.05 = +5 %); tape is the share of ordinary injury/fatigue risk removed; scope is rating points.
  relic: { boot: 0.05, baton: 0.02, knife: 0.25, wall: 0.05, wallAtk: 0.02, tape: 0.5, magnet: 0.11, scope: 5,
           gloves: 0.09, sling: 0.16, academy: 0.06, oldguard: 0.035, chalk: 0.02, scarf: 0.11, horn: 0.20, drum: 0.12 },
  benchPlus: 2,               // rating a 'bench boost' prize adds to bench players when they come in
  reelMs: 2000,          // human spin: decelerates under the marker in ~2s
  formationReelMs: 1800,
  captainInjuryMult: 0.6, // armbands (Fredrik, 13 Dec): captain −40 % injury risk
  starTeamAtk: 0.03,       // star (Fredrik, 13 Dec, option A): team attack +3 % when he plays, −3 % when he is out or tired …
  starInjuryMult: 1.3,     // … and +30 % injury risk (≈1.1 → 1.4 % a week)
  botReelMs: 2000,       // bots spin as long as humans so you can follow them (Fredrik, 13 Dec)
  botPickMs: 900,        // bot "looks at" the squad before picking
  botRevealMs: 1500,     // the bot's pick stays on screen before the next spin
  fastBotMs: [300, 100], // "Skip" mode until the next human turn: land, pick
  weekRevealMs: 420,
  pushInjuryChance: 0.35,
  counterPerGap: 0.03,   // opponent's extra chances per defensive gap (see Sim.power exposure)
  reserveStep: [5, 12],  // an injured starter's cover plays 5–12 rating points below him
  strengthSpread: 22,    // higher = smaller gap between strong and weak teams
  // Lobby scaling: more drafted teams split the talent pool, so the top clubs are trimmed a little.
  // No change with 1–2 human managers, then linear up to topClubTrim at 8. Applies to attack, control and defence.
  topClubCount: 6,
  topClubTrim: 0.03,
  // Winter window: after block MODES[..].winterAfter each manager gets 3 random XI slots,
  // each with one transfer target, and may sign 0–3 of them for the rest of the season.
  winterSlots: 3,
  winterPool: 12,             // target is drawn from the N free players (natural fit) closest in rating to the current player
  // "?" rarity wheel (Fredrik, 13 Dec): before each random card a reel lands on a tier. Odds are in TIERS.
  tierSpinMs: 1600,
  // Duels: managers who meet in the next block can play for a prize (max one per manager per block). Not offered before the last block (no block after it for the prize).
  duelPrize: 1.05,          // (old flat prize, kept for reference) winners now spin DUEL_PRIZES (13 Dec)
  duels: false, // Fredrik, 13 Dec: duels folded into the cup (code kept behind this switch until a playtest confirms)
  duelTiers: { common: 45, uncommon: 30, rare: 18, icon: 7 }, // duel prize wheel odds (Fredrik, 13 Dec: + Uncommon)
  duelDeclineBonus: 1.02,   // a human who turns a duel down hands the challenger +2 % for the coming block
  botDuelChance: 0.5,
  iconMorale: 0.02,
  wbWingerPenalty: 4, // auto/bot picks: a pure winger for a wing-back slot counts 4 rating lower than a full-back
  heroLine: { ATTK: ['atk', 0.02], MD: ['ctl', 0.02], DF: ['dfn', 0.02], GK: ['all', 0.01] }, // fit Hero in the XI lifts his own line (Fredrik, 13 Dec)
  iconLinkNeed: 3,          // Icon gets +iconLinkBonus rating with at least this many teammates in the XI from his old clubs (Fredrik, 13 Dec)
  iconLinkBonus: 1,
  // Cup (Fredrik, 13 Dec): 16 teams, one knockout round in the pauses after blocks 2–5, so the final is just before the last block.
  cupAfter: [1, 2, 3, 4],   // chunkIdx just finished
  cupTiers: { common: 50, uncommon: 32, rare: 15, icon: 3 }, // cup prizes by rarity (13 Dec: Rare/Icon prizes taken over from the duels)
  // Cup plan before every round with a manager in it (Fredrik, 13 Dec): risk is chosen, never random (no Setbacks).
  clubmates: [3, 4, 6],      // same real club on the pitch: +1 rating at 3, +2 at 4, +3 at 6
  nationmates: [3, 5, 7],    // Champions League mode: same nationality instead of same club (Fredrik, 14 Dec); nations are more common, so higher steps
  cupPlans: {
    rest: { cup: 0.95, league: 1.02 },                       // weaker in the cup, fresher for the league next block
    norm: { cup: 1 },
    all: { cup: 1.05, tired: 2, tiers: { common: 25, uncommon: 37, rare: 30, icon: 8 } }, // stronger + better wheel, 2 starters tired win or lose
  },
  // Penalty shootouts (Fredrik, 14 Dec): a level knockout tie with a human in it is played kick by kick.
  pens: {
    eliteRating: 84,        // takers rated 84+ (and every Icon / Cult Hero) unlock the top corners and the chip
    // Per aim: miss = off target, save = keeper went the right way. Rating and keeper scale both below.
    aim: { L: { miss: 0.05, save: 0.6 }, C: { miss: 0.03, save: 0.7 }, R: { miss: 0.05, save: 0.6 },
      TL: { miss: 0.13, save: 0.28 }, TR: { miss: 0.13, save: 0.28 }, chip: { miss: 0.06, save: 0.92 } },
    reach: 0.08,            // keeper stays in the middle, low shot to a side: he can still get a hand to it
    legs: 0.06,             // keeper dives, shot down the middle: a trailing leg
    spec: { save: 1.2, reach: 0.12, pressure: 0.04 }, // Spot Stopper keepers: more saves, longer reach, takers miss more
  },
  cupWinnerBoost: 1.06,     // cup winner: +6 % team for the whole last block         // an Icon on the pitch and fully fit lifts the whole team (attack, control, defence) by 2 % (Fredrik, 13 Dec)       // two bots that meet start a duel this often; bots always accept a human's challenge
};

const BOT_NAMES = ['Robo-Rob', 'Algo-Annie', 'Bot-Barry', 'Calculator Carl', 'Pixel Pete', 'Data Dave', 'Turbo Tina', 'Chip Charlie'];
const MANAGER_COLORS = ['oklch(0.72 0.19 45)', 'oklch(0.8 0.13 310)', 'oklch(0.88 0.2 130)', 'oklch(0.82 0.12 210)', 'oklch(0.65 0.22 27)', 'oklch(0.97 0 0)', 'oklch(0.85 0.15 95)', 'oklch(0.75 0.14 170)']; // Volleyo: orange, lilac, green, cyan, red, white, gold, teal

// Slot types used by formations. `accepts` = player positions that fit without penalty.
const SLOT_TYPES = {
  GK:  { label: 'GK',  accepts: ['GK'], line: 'gk' },
  RB:  { label: 'RB',  accepts: ['RB'], line: 'def' },
  CB:  { label: 'CB',  accepts: ['CB'], line: 'def' },
  LB:  { label: 'LB',  accepts: ['LB'], line: 'def' },
  RWB: { label: 'RWB', accepts: ['RB', 'RW'], line: 'def' },
  LWB: { label: 'LWB', accepts: ['LB', 'LW'], line: 'def' },
  CDM: { label: 'DM',  accepts: ['CDM', 'CM'], line: 'mid' },
  CM:  { label: 'CM',  accepts: ['CM', 'CDM', 'CAM'], line: 'mid' },
  CAM: { label: 'AM',  accepts: ['CAM', 'CM'], line: 'mid' },
  RM:  { label: 'RM',  accepts: ['RW'], line: 'mid' },
  LM:  { label: 'LM',  accepts: ['LW'], line: 'mid' },
  RW:  { label: 'RW',  accepts: ['RW'], line: 'att' },
  LW:  { label: 'LW',  accepts: ['LW'], line: 'att' },
  ST:  { label: 'ST',  accepts: ['ST'], line: 'att' },
};
const POS_LABEL = { GK: 'GK', RB: 'RB', CB: 'CB', LB: 'LB', CDM: 'DM', CM: 'CM', CAM: 'AM', RW: 'RW', LW: 'LW', ST: 'ST' };

// Rows listed front (attack) to back (keeper); slot index = flattened order.
const FORMATIONS = {
  '4-3-3':   [['LW', 'ST', 'RW'], ['CM', 'CDM', 'CM'], ['LB', 'CB', 'CB', 'RB'], ['GK']],
  '4-4-2':   [['ST', 'ST'], ['LM', 'CM', 'CM', 'RM'], ['LB', 'CB', 'CB', 'RB'], ['GK']],
  '4-2-3-1': [['ST'], ['LW', 'CAM', 'RW'], ['CDM', 'CDM'], ['LB', 'CB', 'CB', 'RB'], ['GK']],
  '3-5-2':   [['ST', 'ST'], ['LWB', 'CM', 'CDM', 'CM', 'RWB'], ['CB', 'CB', 'CB'], ['GK']],
  '3-4-3':   [['LW', 'ST', 'RW'], ['LWB', 'CM', 'CM', 'RWB'], ['CB', 'CB', 'CB'], ['GK']],
  '5-3-2':   [['ST', 'ST'], ['CM', 'CDM', 'CM'], ['LWB', 'CB', 'CB', 'CB', 'RWB'], ['GK']],
};

// Goal-scoring weight per slot type.
const SCORE_WEIGHT = { ST: 6, RW: 3.2, LW: 3.2, CAM: 2.6, RM: 2.2, LM: 2.2, CM: 1.2, CDM: 0.5, RWB: 0.7, LWB: 0.7, RB: 0.45, LB: 0.45, CB: 0.4, GK: 0 };

// Quick-filter groups for the pick list (match any of a player's positions).
const POS_GROUPS = {
  GK: { positions: ['GK'], plural: 'goalkeepers' },
  DF: { positions: ['CB', 'RB', 'LB'], plural: 'defenders' },
  MD: { positions: ['CDM', 'CM', 'CAM'], plural: 'midfielders' },
  ATTK: { positions: ['RW', 'LW', 'ST'], plural: 'attackers' },
};
const primaryGroup = p => Object.keys(POS_GROUPS).find(g => POS_GROUPS[g].positions.includes(p.positions[0]));
const inGroup = (p, g) => !g || POS_GROUPS[g].positions.some(x => p.positions.includes(x));

const INJURY_TYPES = ['a hamstring injury', 'an ankle injury', 'a groin strain', 'a knee injury', 'a calf strain', 'a thigh muscle injury', 'a back problem', 'a concussion', 'a broken toe'];

/* ---------------- 2. DB ---------------- */
const slug = s => s.normalize('NFD').replace(/[̀-ͯ]/g, '').toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '');

function buildDatabase(data) {
  const db = { leagues: {}, clubs: {}, players: {} };
  for (const [leagueId, league] of Object.entries(data.leagues)) {
    // include: clubs from an earlier league that also play here (CL reuses the English PL squads, same ids).
    db.leagues[leagueId] = { id: leagueId, name: league.name, season: league.season, clubIds: [...(league.include || []), ...league.clubs.map(c => c.id)] };
    for (const club of league.clubs) {
      const c = { id: club.id, name: club.name, short: club.short, colors: club.colors, confidence: club.confidence || 'middels', playerIds: [] };
      for (const [name, pos, age, rating] of club.squad) {
        const id = `${club.id}-${slug(name)}`;
        db.players[id] = { id, name, club: club.id, positions: pos.split('/'), age, rating };
        c.playerIds.push(id);
      }
      db.clubs[club.id] = c;
    }
  }
  return db;
}
const DB = buildDatabase(PLAYER_DATA);
const P = id => DB.players[id];
// Nationality per player (CL squads only): DB.nations[code] = country name, p.nat = code.
DB.nations = {};
{ const byName = {};
  for (const [code, [country, names]] of Object.entries(PLAYER_DATA.nations || {})) { DB.nations[code] = country; names.split('|').forEach(n => (byName[n] = code)); }
  for (const p of Object.values(DB.players)) if (byName[p.name]) p.nat = byName[p.name]; }
// Icons: historic Premier League greats at their peak. Only reachable through the Icon card ("?" wheel),
// so they live in their own club 'ICN' that is never part of a league pool. [name, positions, peak age, rating 88–93 by stature (Fredrik, 13 Dec), his old clubs in this league]
const ICON_DATA = [
  ['Thierry Henry', 'ST/LW', 28, 93, 'ARS'], ['Alan Shearer', 'ST', 27, 92, 'NEW'], ['Dennis Bergkamp', 'CAM/ST', 29, 91, 'ARS'], ['Eric Cantona', 'CAM/ST', 29, 91, 'MUN/LEE'],
  ['Wayne Rooney', 'ST/CAM', 26, 90, 'EVE/MUN'], ['Didier Drogba', 'ST', 30, 91, 'CHE'], ['Sergio Agüero', 'ST', 28, 91, 'MCI'],
  ['Ryan Giggs', 'LW/CM', 27, 90, 'MUN'], ['Yaya Touré', 'CM/CDM', 30, 90, 'MCI'], ['Arjen Robben', 'RW/LW', 24, 89, 'CHE'], ['Steven Gerrard', 'CM/CAM', 28, 92, 'LIV'], ['Frank Lampard', 'CM/CAM', 29, 91, 'CHE/MCI'],
  ['Paul Scholes', 'CM/CAM', 28, 90, 'MUN'], ['David Silva', 'CAM/CM', 29, 90, 'MCI'], ['Patrick Vieira', 'CDM/CM', 27, 92, 'ARS/MCI'], ['Roy Keane', 'CDM/CM', 28, 91, 'NFO/MUN'],
  ['John Terry', 'CB', 28, 91, 'CHE/AVL'], ['Rio Ferdinand', 'CB', 28, 90, 'LEE/MUN'], ['Nemanja Vidić', 'CB', 28, 90, 'MUN'], ['Vincent Kompany', 'CB', 29, 90, 'MCI'],
  ['Ashley Cole', 'LB', 27, 89, 'ARS/CHE'], ['Gary Neville', 'RB', 28, 88, 'MUN'], ['Peter Schmeichel', 'GK', 30, 92, 'MUN/AVL/MCI'], ['Petr Čech', 'GK', 27, 91, 'CHE/ARS'],
];
DB.clubs.ICN = { id: 'ICN', name: 'Icons', short: 'ICN', colors: ['oklch(0.85 0.16 90)', 'oklch(0.15 0 0)'], confidence: 'høy', playerIds: [] };
for (const [name, pos, age, rating, clubs] of ICON_DATA) {
  const id = `ICN-${slug(name)}`;
  DB.players[id] = { id, name, club: 'ICN', positions: pos.split('/'), age, rating, icon: true, clubs: clubs.split('/') };
  DB.clubs.ICN.playerIds.push(id);
}
// Cult Heroes (13 Dec, Fredrik): Premier League players remembered for one special season. Each game draws a
// random 5-a-side from this pool (1 GK, 1 DF, 1 MD, 1 ATTK + 1 any) into club 'HRO', a rare reel result
// (CONFIG.heroChance). Rated 82–87, below the Icons. [name, positions, age that season, rating, club + season]
// Ordered by status (Fredrik's list, 13 Dec). Yaya Touré moved up to the Icons; Eden Hazard moved down from them.
const HERO_DATA = [
  ['Jay-Jay Okocha', 'CAM/CM', 30, 85, 'BOL 03/04'], ['Dimitri Payet', 'CAM/LW', 28, 86, 'WHU 15/16'], ['Michu', 'CAM/ST', 26, 85, 'SWA 12/13'],
  ['Hatem Ben Arfa', 'RW/CAM', 24, 85, 'NEW 11/12'], ['Adel Taarabt', 'CAM/LW', 22, 83, 'QPR 11/12'], ['Morten Gamst Pedersen', 'LW', 24, 83, 'BLB 05/06'],
  ['Eden Hazard', 'LW/CAM', 24, 87, 'CHE 14/15'], ['Yannick Bolasie', 'LW/RW', 25, 82, 'CRY 14/15'],
  ['Kevin Phillips', 'ST', 26, 87, 'SUN 99/00'], ['Riyad Mahrez', 'RW', 24, 86, 'LEI 15/16'], ['Kasper Schmeichel', 'GK', 29, 85, 'LEI 15/16'],
  ['Juninho', 'CAM', 19, 84, 'MID 96/97'], ['Papiss Cissé', 'ST', 26, 84, 'NEW 11/12'], ['Roque Santa Cruz', 'ST', 26, 84, 'BLB 07/08'],
  ['Fabricio Coloccini', 'CB', 29, 84, 'NEW 11/12'], ['Wes Morgan', 'CB', 31, 84, 'LEI 15/16'], ['Robert Huth', 'CB', 31, 83, 'LEI 15/16'], ['Tim Krul', 'GK', 25, 83, 'NEW 13/14'],
];
DB.clubs.HRO = { id: 'HRO', name: 'Cult Heroes', short: 'HRO', colors: ['#ff2bd6', '#18e0ff'], confidence: 'høy', playerIds: [] };
for (const [name, pos, age, rating, era] of HERO_DATA) {
  const id = `HRO-${slug(name)}`;
  DB.players[id] = { id, name, club: 'HRO', positions: pos.split('/'), age, rating, hero: true, era };
  DB.clubs.HRO.playerIds.push(id);
}
// Champions League mode has its own pools in the same clubs ICN/HRO (Fredrik, 14 Dec), flagged cl: true.
// Legends: [name, positions, peak age, rating, old clubs in the CL pool, nation]. Heroes: [..., club + season, nation].
const CL_ICON_DATA = [
  ['Lionel Messi', 'RW/ST', 24, 93, 'BAR/PSG', 'ARG'], ['Cristiano Ronaldo', 'LW/ST', 28, 93, 'RMA/MUN', 'POR'], ['Ronaldo Nazário', 'ST', 21, 93, 'PSV/BAR/INT/RMA', 'BRA'],
  ['Ronaldinho', 'LW/CAM', 25, 91, 'PSG/BAR', 'BRA'], ['Andriy Shevchenko', 'ST', 27, 91, '', 'UKR'], ['Raúl', 'ST', 26, 90, 'RMA', 'ESP'], ['Zlatan Ibrahimović', 'ST', 31, 90, 'INT/BAR/PSG/MUN', 'SWE'],
  ['Zinédine Zidane', 'CAM/CM', 29, 92, 'RMA', 'FRA'], ['Xavi', 'CM', 29, 91, 'BAR', 'ESP'], ['Andrés Iniesta', 'CM/CAM', 28, 91, 'BAR', 'ESP'], ['Andrea Pirlo', 'CM/CDM', 28, 90, 'INT', 'ITA'],
  ['Kaká', 'CAM', 25, 90, 'RMA', 'BRA'], ['Clarence Seedorf', 'CM', 27, 89, 'RMA/INT', 'NED'],
  ['Paolo Maldini', 'CB/LB', 26, 92, '', 'ITA'], ['Carles Puyol', 'CB/RB', 30, 90, 'BAR', 'ESP'], ['Cafu', 'RB', 30, 90, 'ROM', 'BRA'], ['Roberto Carlos', 'LB', 29, 90, 'RMA/INT/FEN', 'BRA'], ['Philipp Lahm', 'RB/LB', 29, 90, 'BAY', 'GER'],
  ['Iker Casillas', 'GK', 27, 91, 'RMA/POR', 'ESP'], ['Oliver Kahn', 'GK', 32, 90, 'BAY', 'GER'],
];
const CL_HERO_DATA = [
  ['Wesley Sneijder', 'CAM', 26, 88, 'INT 09/10', 'NED'], ['Deco', 'CAM/CM', 26, 86, 'POR 03/04', 'POR'], ['Michael Ballack', 'CM/CAM', 25, 88, 'B04 01/02', 'GER'], ['Jari Litmanen', 'CAM/ST', 24, 86, 'AJA 94/95', 'FIN'],
  ['Diego Milito', 'ST', 30, 86, 'INT 09/10', 'ARG'], ['Fernando Morientes', 'ST', 28, 85, 'MON 03/04', 'ESP'], ['Ludovic Giuly', 'RW', 27, 84, 'MON 03/04', 'FRA'],
  ['Ole Gunnar Solskjær', 'ST', 26, 84, 'MUN 98/99', 'NOR'], ['Ivica Olić', 'ST', 30, 83, 'BAY 09/10', 'CRO'], ['Dimitar Berbatov', 'ST', 21, 83, 'B04 01/02', 'BUL'],
  ['Maicon', 'RB', 28, 86, 'INT 09/10', 'BRA'], ['Lúcio', 'CB', 31, 86, 'INT 09/10', 'BRA'], ['Ricardo Carvalho', 'CB', 25, 85, 'POR 03/04', 'POR'],
  ['Vítor Baía', 'GK', 34, 85, 'POR 03/04', 'POR'], ['Jerzy Dudek', 'GK', 31, 84, 'LIV 04/05', 'POL'],
];
for (const [name, pos, age, rating, clubs, nat] of CL_ICON_DATA) {
  const id = `ICN-${slug(name)}`;
  DB.players[id] = { id, name, club: 'ICN', positions: pos.split('/'), age, rating, icon: true, clubs: clubs ? clubs.split('/') : [], nat, cl: true };
  DB.clubs.ICN.playerIds.push(id);
}
for (const [name, pos, age, rating, era, nat] of CL_HERO_DATA) {
  const id = `HRO-${slug(name)}`;
  DB.players[id] = { id, name, club: 'HRO', positions: pos.split('/'), age, rating, hero: true, era, nat, cl: true };
  DB.clubs.HRO.playerIds.push(id);
}
// Icons/Heroes for this game's mode: CL pools in CL mode, the Premier League pools otherwise.
const modePids = (s, cid) => DB.clubs[cid].playerIds.filter(id => !!P(id).cl === (s.settings.leagueId === 'CL'));

// Icon reunion: count XI teammates who play for one of the Icon's old clubs (skipSlot = the slot he would take over).
const iconLinks = (m, p, skipSlot = -1) => m.slots.filter((sl, i) => i !== skipSlot && sl.playerId && sl.playerId !== p.id && p.clubs.includes(P(sl.playerId).club)).length;
const iconBonus = (m, p) => (p.icon && iconLinks(m, p) >= CONFIG.iconLinkNeed ? CONFIG.iconLinkBonus : 0);

/* Team bonus (Fredrik, 13 Dec, kept simple after playtests): players from the same real club on the pitch
   lift each other. CONFIG.clubmates thresholds give +1 / +2 / +3 rating to each of them.
   Champions League mode groups by nationality instead (CONFIG.nationmates). Groups carry key = club id or nation code. */
const byNation = () => Store.get().settings.leagueId === 'CL';
const mateKey = p => (byNation() ? p.nat : p.club);
const mateSteps = () => (byNation() ? CONFIG.nationmates : CONFIG.clubmates);
function clubmates(pids) {
  const groups = {}, steps = mateSteps();
  for (const id of pids) { const k = mateKey(P(id)); if (k) groups[k] = (groups[k] || 0) + 1; }
  return Object.entries(groups).map(([key, n]) => ({ key, n, bonus: steps.filter(t => n >= t).length })).sort((a, b) => b.n - a.n);
}
const xiPids = lu => lu.filter(x => x.pid && !x.reserveFor).map(x => x.pid);

/* ---------------- 3. RNG (state-held mulberry32) ---------------- */
function rand(s) {
  let t = (s.rngState = (s.rngState + 0x6D2B79F5) | 0);
  t = Math.imul(t ^ (t >>> 15), t | 1);
  t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
  return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
}
const ordinal = n => n + (n % 100 >= 11 && n % 100 <= 13 ? 'th' : ['th', 'st', 'nd', 'rd'][n % 10] || 'th');
const randInt = (s, a, b) => a + Math.floor(rand(s) * (b - a + 1));
const pickOne = (s, arr) => arr[Math.floor(rand(s) * arr.length)];
function shuffle(s, arr) {
  const a = arr.slice();
  for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(rand(s) * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; }
  return a;
}
function poisson(s, lambda) {
  const L = Math.exp(-lambda); let k = 0, p = 1;
  do { k++; p *= rand(s); } while (p > L);
  return k - 1;
}
function weightedPick(s, items, weightFn) {
  const total = items.reduce((sum, it) => sum + weightFn(it), 0);
  let r = rand(s) * total;
  for (const it of items) { r -= weightFn(it); if (r <= 0) return it; }
  return items[items.length - 1];
}

/* ---------------- shared helpers ---------------- */
const managerById = (s, id) => s.managers.find(m => m.id === id);
const fitsSlot = (p, type) => SLOT_TYPES[type].accepts.some(a => p.positions.includes(a));
const openSlots = m => m.slots.filter(sl => !sl.playerId);
const fitsAnyOpen = (m, p) => openSlots(m).some(sl => fitsSlot(p, sl.type));
// Wing-back slots are defenders first (Fredrik, 14 Dec): a winger who is not also a full-back only fills one as a fallback.
const wingerAtWB = (p, type) => (type === 'LWB' || type === 'RWB') && !p.positions.includes(SLOT_TYPES[type].accepts[0]);
const onlyWBWinger = (m, p) => { const f = openSlots(m).filter(sl => fitsSlot(p, sl.type)); return f.length > 0 && f.every(sl => wingerAtWB(p, sl.type)); };
const shortName = name => { const parts = name.split(' '); return parts.length > 1 ? parts.slice(1).join(' ') : name; };
// Nearby roles (Fredrik, 14 Dec): a player one role away can fill a slot a little below his rating.
const NEAR_PAIRS = [['LW', 'RW', 1], ['CAM', 'CDM', 2], ['CAM', 'ST', 2], ['LW', 'ST', 2], ['RW', 'ST', 2], ['CB', 'CDM', 2], ['CB', 'RB', 2], ['CB', 'LB', 2], ['LB', 'RB', 2]];
const NEAR = {}; for (const [a, b, n] of NEAR_PAIRS) { (NEAR[a] = NEAR[a] || {})[b] = n; (NEAR[b] = NEAR[b] || {})[a] = n; }
// Rating loss in a slot: 0 = fits, 1–2 = nearby role, null = out of position.
const nearPen = (p, type) => {
  if (fitsSlot(p, type)) return 0;
  const pens = p.positions.flatMap(x => SLOT_TYPES[type].accepts.map(a => (NEAR[x] || {})[a])).filter(n => n);
  return pens.length ? Math.min(...pens) : null;
};
const posFactor = (p, type) => { const n = nearPen(p, type); return n !== null ? (p.rating - n) / p.rating : type === 'GK' || p.positions.includes('GK') ? 0.45 : 0.8; };
// Best nearby open slot for a player who fits none: { slot, pen } or null.
const nearOpen = (m, p) => openSlots(m).map(sl => ({ slot: sl, pen: nearPen(p, sl.type) })).filter(x => x.pen).sort((a, b) => a.pen - b.pen)[0] || null;
const leagueClubIds = s => DB.leagues[s.settings.leagueId].clubIds;
const allLeaguePlayerIds = s => leagueClubIds(s).flatMap(cid => DB.clubs[cid].playerIds);

function buildSlots(formation) {
  return FORMATIONS[formation].flat().map(type => ({ type, playerId: null, oop: false }));
}

// Pick the best open slot for a player: primary-position match, then any fit, then out of position.
function chooseSlot(m, p) {
  const open = openSlots(m);
  const fit = open.find(sl => SLOT_TYPES[sl.type].accepts[0] === p.positions[0]) || open.find(sl => fitsSlot(p, sl.type) && !wingerAtWB(p, sl.type)) || open.find(sl => fitsSlot(p, sl.type));
  if (fit) return { slot: fit, oop: false };
  const near = nearOpen(m, p);
  if (near) return { slot: near.slot, oop: false };
  const isGK = p.positions.includes('GK');
  return { slot: open.find(sl => (sl.type === 'GK') === isGK) || open[0], oop: true };
}

/* League teams are manager ids ('m0'…) or real clubs ('c:ARS'). Clubs play with
   their own baseline best XI from the full squad, untouched by the draft. */
// Season shape per competition. PL: 20 teams, 38 weeks in 6 blocks. CL (Fredrik, 13 Dec: the real format):
// 36-team league phase of 8 matchdays (2 blocks), then two-leg knockouts, one block per round, and a one-match final.
const MODES = {
  PL: { size: 20, chunks: [7, 7, 6, 6, 6, 6], leagueWeeks: 38, winterAfter: 2, relicPauses: [1, 3], cup: true },
  CL: { size: 36, chunks: [4, 4, 2, 2, 2, 2, 1], leagueWeeks: 8, winterAfter: 1, relicPauses: [0, 3], cup: false,
    blocks: ['League phase 1–4', 'League phase 5–8', 'Play-off', 'Round of 16', 'Quarter-finals', 'Semi-finals', 'Final'] },
};
const modeOf = s => MODES[s.settings.leagueId] || MODES.PL;
const totalWeeks = s => modeOf(s).chunks.reduce((a, b) => a + b, 0);
const isClub = id => id.startsWith('c:');
const teamName = (s, id) => (isClub(id) ? DB.clubs[id.slice(2)].name : managerById(s, id).teamName);
const teamColor = (s, id) => (isClub(id) ? DB.clubs[id.slice(2)].colors[0] : managerById(s, id).color);
const clubLineupCache = {};
function clubLineup(cid) {
  if (clubLineupCache[cid]) return clubLineupCache[cid];
  const m = { slots: buildSlots('4-3-3') };
  const byRating = DB.clubs[cid].playerIds.map(P).sort((a, b) => b.rating - a.rating);
  for (const p of byRating) if (openSlots(m).length && fitsAnyOpen(m, p)) chooseSlot(m, p).slot.playerId = p.id;
  for (const p of byRating) if (openSlots(m).length && !m.slots.some(sl => sl.playerId === p.id)) chooseSlot(m, p).slot.playerId = p.id;
  return (clubLineupCache[cid] = m.slots.map(sl => {
    const p = P(sl.playerId);
    return { type: sl.type, line: SLOT_TYPES[sl.type].line, pid: p.id, name: p.name, eff: p.rating * posFactor(p, sl.type) };
  }));
}
// Lobby scaling: the strength factor a top club plays with, given how many HUMAN managers are in the lobby.
const topClubFactor = n => 1 - CONFIG.topClubTrim * Math.max(0, Math.min(6, n - 2)) / 6;
const topClubsCache = {};
const isTopClub = (s, cid) => (topClubsCache[s.settings.leagueId] ||= leagueClubIds(s).slice().sort((a, b) => clubStrength(b) - clubStrength(a)).slice(0, CONFIG.topClubCount)).includes(cid);
// Paper strength = the same attack/control/defence the match engine uses, so the weakest clubs on paper are the ones replaced.
const clubStrength = cid => { const p = Sim.power(clubLineup(cid)); return (p.atk + p.ctl + p.dfn) / 3; };

/* ---------------- 4a. Draft engine ---------------- */
// Players at a club this game: the Cult Heroes club only holds this game's drawn 5-a-side.
const clubPids = (s, cid) => (cid === 'HRO' ? s.draft.heroes || [] : DB.clubs[cid].playerIds);
// 1 GK, 1 DF, 1 MD, 1 ATTK, then 1 more from any position (seeded rng).
function drawHeroes(s) {
  const pool = shuffle(s, modePids(s, 'HRO'));
  const team = Object.keys(POS_GROUPS).map(g => pool.find(id => primaryGroup(P(id)) === g));
  return team.concat(pool.find(id => !team.includes(id)));
}
const Draft = {
  totalPicks: s => s.managers.length * CONFIG.draftRounds,
  round: s => Math.floor(s.draft.pickNo / s.managers.length) + 1,
  managerIdForPick(s, pickNo) {
    const n = s.managers.length, r = Math.floor(pickNo / n), pos = pickNo % n;
    return s.draft.baseOrder[r % 2 === 0 ? pos : n - 1 - pos]; // snake
  },
  current: s => managerById(s, Draft.managerIdForPick(s, s.draft.pickNo)),
  available: (s, clubId, group = null) => clubPids(s, clubId).filter(id => !s.draft.drafted[id] && inGroup(P(id), group)),
  clubsWith: (s, group = null, exclude = null) => leagueClubIds(s).filter(cid => cid !== exclude && Draft.available(s, cid, group).length),
  fittingAvailable: (s, m, clubId) => Draft.available(s, clubId).filter(id => fitsAnyOpen(m, P(id))),
  // Clubs the reel may land on for m: a free player in the filter group who also fits an open spot
  // (Fredrik, 13 Dec: landed on Chelsea with no left-back left and could not spin again). Falls back to any club with players.
  spinClubs(s, m, group = null, exclude = null) {
    const fits = g => Draft.clubsWith(s, g, exclude).filter(cid => Draft.available(s, cid, g).some(id => fitsAnyOpen(m, P(id))));
    const a = fits(group); if (a.length) return a;
    const b = fits(null); return b.length ? b : Draft.clubsWith(s, group, exclude); // the filter has nobody who fits: ignore it
  },
  canPick(s, m, pid) {
    const p = P(pid);
    if (!p || p.club !== s.draft.clubId || s.draft.drafted[pid]) return false;
    return fitsAnyOpen(m, p) || !!nearOpen(m, p) || Draft.fittingAvailable(s, m, s.draft.clubId).length === 0;
  },
  // Timeout rule: best available fitting player, else best available overall.
  // Timeout/bot value of a pick: a winger who would only fill a wing-back slot counts CONFIG.wbWingerPenalty lower.
  pickValue: (m, id) => P(id).rating - (onlyWBWinger(m, P(id)) ? CONFIG.wbWingerPenalty : 0),
  autoChoice(s, m) {
    const byRating = (a, b) => Draft.pickValue(m, b) - Draft.pickValue(m, a);
    const fit = Draft.fittingAvailable(s, m, s.draft.clubId).sort(byRating);
    // No full fit: best by what he would play at (nearby role −1/−2, else out of position).
    const worth = id => { const p = P(id), n = nearOpen(m, p); return n ? p.rating - n.pen : p.rating * 0.8; };
    return fit[0] || Draft.available(s, s.draft.clubId).sort((a, b) => worth(b) - worth(a))[0];
  },
  botChoice(s, m) {
    const fit = Draft.fittingAvailable(s, m, s.draft.clubId);
    if (s.settings.botStyle === 'random') return pickOne(s, fit.length ? fit : Draft.available(s, s.draft.clubId));
    if (!fit.length) return Draft.autoChoice(s, m);
    let best = null, bestScore = -1;
    for (const id of fit) { const sc = Draft.pickValue(m, id) + rand(s) * 5; if (sc > bestScore) { bestScore = sc; best = id; } }
    return best;
  },
  assign(s, m, pid, auto) {
    const p = P(pid);
    const { slot, oop } = chooseSlot(m, p);
    slot.playerId = pid; slot.oop = oop;
    s.draft.drafted[pid] = m.id;
    s.draft.picks.push({ pickNo: s.draft.pickNo, round: Draft.round(s), managerId: m.id, playerId: pid, auto: !!auto });
    s.draft.pickNo++;
    s.draft.clubId = null; s.draft.timerEndsAt = null; s.draft.notice = null; s.draft.posGroup = null;
    if (s.draft.pickNo >= Draft.totalPicks(s)) { s.phase = 'draftDone'; s.draft.stage = 'done'; }
    else s.draft.stage = 'awaitSpin';
  },
};

/* ---------------- 4b. Bench (3-reel blind spin: one DF, one MD, one ATTK) ---------------- */
const BENCH_GROUPS = ['DF', 'MD', 'ATTK'];
const Bench = {
  allPids: s => Object.values(s.season.bench || {}).flatMap(b => b.pids),
  // Undrafted players whose main position is in the group, not on a bench, covering an injury or on loan. Top 40 by rating.
  pool(s, g, exclude = []) {
    const busy = new Set([...Bench.allPids(s), ...exclude, ...Object.values(s.season.reserves), ...Object.values(s.season.mods).map(x => x.prospect && x.prospect.pid)]);
    const pos = g === 'DF' ? ['CB'] : POS_GROUPS[g].positions; // the bench defender is a centre-back
    return allLeaguePlayerIds(s).filter(id => !s.draft.drafted[id] && !busy.has(id) && pos.includes(P(id).positions[0]))
      .sort((a, b) => P(b).rating - P(a).rating).slice(0, 40);
  },
  roll: (s, exclude = []) => BENCH_GROUPS.map(g => pickOne(s, Bench.pool(s, g, exclude))),
  // Bench (Fredrik, 13 Dec, simplified): a CB, a midfielder and an attacker who come in by themselves when a
  // starter they fit is injured, at their own rating (+ benchPlusOf: card/cup b.plus + Scout's Spyglass). No manual swaps. Returns the free bench player or null.
  coverFor(s, m, type) {
    const b = s.season.bench && s.season.bench[m.id]; if (!b) return null;
    const busy = new Set(Object.values(s.season.reserves));
    const natural = q => (q.positions[0] === SLOT_TYPES[type].accepts[0] ? 1 : 0);
    return b.pids.map(P).filter(q => !busy.has(q.id) && fitsSlot(q, type)).sort((x, y) => natural(y) - natural(x) || y.rating - x.rating)[0] || null;
  },
  isBench: (s, m, pid) => !!(s.season.bench && s.season.bench[m.id] && s.season.bench[m.id].pids.includes(pid)),
};

/* ---------------- 4c. Season simulation engine ---------------- */
const Sim = {
  // Double round robin. Home/away is set greedily so every team alternates (the one with fewer home games
  // so far plays at home), and the best of 30 seeded tries is kept: each team gets a fair home/away mix in
  // every block (QoL, 13 Dec: the fixtures view showed 1 home / 6 away blocks before).
  buildSchedule(s, ids) {
    const arr = ids.slice(), n = arr.length, base = [];
    for (let r = 0; r < n - 1; r++) {
      const pairs = [];
      for (let i = 0; i < n / 2; i++) pairs.push([arr[i], arr[n - 1 - i]]);
      base.push(pairs);
      arr.splice(1, 0, arr.pop());
    }
    const sizes = modeOf(s).chunks;
    const spread = sch => { // worst |home − away| of any team in any block
      let worst = 0;
      for (const id of ids) {
        let w = 0;
        for (const sz of sizes) { let h = 0; for (let k = w; k < w + sz; k++) if (sch[k].some(p => p[0] === id)) h++; worst = Math.max(worst, Math.abs(2 * h - sz)); w += sz; }
      }
      return worst;
    };
    let best = null, bestV = Infinity;
    for (let t = 0; t < 30 && bestV > 1; t++) {
      const diff = {}, last = {};
      ids.forEach(id => { diff[id] = 0; last[id] = 0; });
      const half = shuffle(s, base).map(rnd => rnd.map(([a, b]) => {
        const home = diff[a] !== diff[b] ? (diff[a] < diff[b] ? a : b) : last[a] !== last[b] ? (last[a] < last[b] ? a : b) : (rand(s) < 0.5 ? a : b);
        const away = home === a ? b : a;
        diff[home]++; diff[away]--; last[home] = 1; last[away] = -1;
        return [home, away];
      }));
      const sch = [...half, ...half.map(rnd => rnd.map(([h, a]) => [a, h]))], v = spread(sch);
      if (v < bestV) { bestV = v; best = sch; }
    }
    return best;
  },
  chunkBounds(s) {
    let start = 0;
    return modeOf(s).chunks.map(size => { const b = [start, start + size]; start += size; return b; });
  },
  fitness: (s, pid) => s.season.fitness[pid] || { status: 'fit', weeks: 0 },

  // Cover for an injured starter: the best undrafted player who fits the slot (natural position first)
  // and sits at least reserveStep[0] below him. No randomness, so the same injury always gets the same cover.
  reserveFor(s, pid, type) {
    if (s.season.reserves[pid] !== undefined) return s.season.reserves[pid] && P(s.season.reserves[pid]);
    const owner = s.managers.find(m => m.slots.some(sl => sl.playerId === pid));
    const bp = owner && Bench.coverFor(s, owner, type);
    if (bp) { s.season.reserves[pid] = bp.id; return bp; }
    const cap = P(pid).rating - CONFIG.reserveStep[0];
    const natural = q => (q.positions[0] === SLOT_TYPES[type].accepts[0] ? 1 : 0);
    // One stand-in can't cover two starters (or also be a loaned prospect).
    const busy = new Set([...Object.values(s.season.reserves), ...Object.values(s.season.mods).map(m => m.prospect && m.prospect.pid), ...Bench.allPids(s)]);
    const r = allLeaguePlayerIds(s).map(P)
      .filter(q => !s.draft.drafted[q.id] && !busy.has(q.id) && fitsSlot(q, type) && q.rating <= cap)
      .sort((a, b) => natural(b) - natural(a) || b.rating - a.rating || a.id.localeCompare(b.id))[0] || null;
    s.season.reserves[pid] = r ? r.id : null;
    return r;
  },
  // Clear step-down: between reserveStep[0] and reserveStep[1] below the injured player.
  reserveRating: (p, r) => Math.max(p.rating - CONFIG.reserveStep[1], Math.min(r ? r.rating : 0, p.rating - CONFIG.reserveStep[0])),

  lineup(s, m) {
    const mods = s.season.mods[m.id] || {};
    const lu = m.slots.map((sl, idx) => {
      const p = P(sl.playerId);
      const base = { idx, type: sl.type, line: SLOT_TYPES[sl.type].line };
      if (mods.prospect && mods.prospect.slotIdx === idx) {
        const q = P(mods.prospect.pid);
        return { ...base, pid: q.id, name: q.name, eff: mods.prospect.rating, benched: p.id };
      }
      const f = Sim.fitness(s, p.id);
      if (f.status === 'injured') {
        const r = Sim.reserveFor(s, p.id, sl.type);
        if (r && Bench.isBench(s, m, r.id)) return { ...base, pid: r.id, name: r.name, eff: (r.rating + benchPlusOf(s, m)) * posFactor(r, sl.type), reserveFor: p.id, fromBench: true };
        return { ...base, pid: r ? r.id : null, name: r ? r.name : 'Reserve', eff: Sim.reserveRating(p, r) + scopePlus(m), reserveFor: p.id };
      }
      let eff = (p.rating + iconBonus(m, p)) * posFactor(p, sl.type);
      if (f.status === 'tired') eff *= 0.85;
      if (mods.rest === p.id) eff *= 0.75;
      if (mods.playerMult && mods.playerMult[p.id]) eff *= mods.playerMult[p.id];
      return { ...base, pid: p.id, name: p.name, eff, starter: true };
    });
    const mates = clubmates(xiPids(lu)); // team bonus: clubmates on the pitch
    for (const x of lu) {
      if (!x.pid || x.reserveFor) continue;
      const q = P(x.pid), g = mates.find(z => z.key === mateKey(q));
      if (g && g.bonus) x.eff += g.bonus * x.eff / Math.max(1, q.rating);
    }
    const RV = CONFIG.relic;
    if (m.relics.includes('boot')) { // Golden Boot: the best attacker on the pitch
      const star = lu.filter(x => x.pid && POS_GROUPS.ATTK.positions.includes(P(x.pid).positions[0])).sort((a, b) => b.eff - a.eff)[0];
      if (star) { star.eff *= 1 + RV.boot; star.boot = true; }
    }
    const has = r => m.relics.includes(r), WIDE = ['RB', 'LB', 'RWB', 'LWB', 'RM', 'LM', 'RW', 'LW'];
    for (const x of lu) {
      if (!x.pid) continue;
      const age = P(x.pid).age;
      if (has('gloves') && x.type === 'GK') x.eff *= 1 + RV.gloves;
      if (has('academy') && age <= 23) x.eff *= 1 + RV.academy;
      if (has('oldguard') && age >= 30) x.eff *= 1 + RV.oldguard;
      if (has('chalk') && WIDE.includes(x.type)) x.eff *= 1 + RV.chalk;
    }
    return lu;
  },

  // Team strength split by role. Each slot feeds the three phases with its own weights and
  // the results are weighted averages, so stacking forwards does not raise strength by itself:
  // attackers drive chance creation, midfielders drive control, defenders + keeper drive solidity.
  power(lineup, mods = {}) {
    const W = { att: [1, 0.3, 0.1], mid: [0.35, 1, 0.4], def: [0.1, 0.3, 1], gk: [0, 0.1, 1.4] }; // slot → [attack, control, defence]
    // A player's own type limits what he gives in each phase (a winger at wing-back defends worse than a full-back).
    const APT = { ATTK: [1, 0.95, 0.85], MD: [0.95, 1, 0.95], DF: [0.85, 0.95, 1], GK: [0.5, 0.6, 1] };
    const primary = x => (x.pid ? P(x.pid).positions[0] : SLOT_TYPES[x.type].accepts[0]);
    const group = x => Object.keys(POS_GROUPS).find(g => inGroup({ positions: [primary(x)] }, g));
    const phase = i => lineup.reduce((a, x) => a + x.eff * APT[group(x)][i] * W[x.line][i], 0) / lineup.reduce((a, x) => a + W[x.line][i], 0);
    const all = (mods.all || 1) * (mods.duel || 1) * (mods.cup || 1) * (mods.golden || 1); // duel prize / declined-duel bonus stacks on top of card effects
    // Counter-attack exposure: count players by their own primary position, not the slot they fill.
    const attackers = lineup.filter(x => group(x) === 'ATTK').length;
    const defenders = lineup.filter(x => group(x) === 'DF').length;
    const exposure = Math.max(0, attackers - 3) + Math.max(0, 4 - defenders);
    return {
      atk: phase(0) * (mods.att || 1) * all,
      ctl: phase(1) * all,
      dfn: phase(2) * (mods.def || 1) * all,
      attackers, exposure,
      ovr: lineup.reduce((a, x) => a + x.eff, 0) / lineup.length,
    };
  },

  // Expected goals for one side: chance quality vs the opponent's defence, scaled by midfield
  // control, with a small bonus for extra attackers and a larger penalty for being exposed on the counter.
  expectedGoals(me, opp, home, boost = 1) {
    const possession = Math.max(0.35, Math.min(0.65, 0.5 + (me.ctl - opp.ctl) / 40));
    const extraForwards = 1 + 0.025 * Math.max(0, me.attackers - 3);
    const counter = 1 + CONFIG.counterPerGap * opp.exposure; // the opponent left gaps behind
    const lambda = 1.3 * Math.exp((me.atk - opp.dfn) / CONFIG.strengthSpread) * Math.pow(possession / 0.5, 0.6) * extraForwards * counter * boost * (home ? 1.08 : 0.92);
    return Math.max(0.15, Math.min(4.5, lambda));
  },

  teamRating: (s, m) => Sim.power(Sim.lineup(s, m)).ovr,

  // null = no star (club or no band); true = the star starts fit; false = he is out, tired or rested.
  starPlays(s, id, lu) {
    const b = !isClub(id) && s.season.bands && s.season.bands[id];
    if (!b || !b.star) return null;
    return lu.some(x => x.pid === b.star && x.starter) && Sim.fitness(s, b.star).status === 'fit' && (s.season.mods[id] || {}).rest !== b.star;
  },
  playMatch(s, homeId, awayId, week) {
    const lineupOf = id => (isClub(id) ? clubLineup(id.slice(2)) : Sim.lineup(s, managerById(s, id)));
    const luH = lineupOf(homeId), luA = lineupOf(awayId);
    const pH = Sim.power(luH, s.season.mods[homeId]), pA = Sim.power(luA, s.season.mods[awayId]);
    for (const [id, me] of [[homeId, pH], [awayId, pA]]) {
      if (isClub(id) && isTopClub(s, id.slice(2))) { const f = topClubFactor(s.managers.filter(x => !x.isBot).length); me.atk *= f; me.ctl *= f; me.dfn *= f; }
    }
    const involvesManager = !isClub(homeId) || !isClub(awayId);
    // Relics: stat changes first (both sides), then chance boosts.
    for (const [id, me] of [[homeId, pH], [awayId, pA]]) {
      if (hasRelic(s, id, 'wall')) { me.dfn *= 1 + CONFIG.relic.wall; me.atk *= 1 - CONFIG.relic.wallAtk; }
    }
    // Star armband: the team plays for him. Fit and on the pitch: +3 % attack. Injured, tired, rested or benched: −3 %.
    for (const [id, me, lu] of [[homeId, pH, luH], [awayId, pA, luA]]) {
      if (Sim.starPlays(s, id, lu) !== null) me.atk *= 1 + (Sim.starPlays(s, id, lu) ? 1 : -1) * CONFIG.starTeamAtk;
    }
    // Icon morale: a fit Icon in the XI lifts everyone a little.
    for (const [id, me, lu] of [[homeId, pH, luH], [awayId, pA, luA]]) {
      if (!isClub(id) && lu.some(x => x.pid && P(x.pid).icon && !x.reserveFor && Sim.fitness(s, x.pid).status === 'fit')) { const f = 1 + CONFIG.iconMorale; me.atk *= f; me.ctl *= f; me.dfn *= f; }
    }
    // Hero boost: each fit Cult Hero in the XI lifts his own line (keepers: the whole team, a little).
    for (const [id, me, lu] of [[homeId, pH, luH], [awayId, pA, luA]]) {
      if (isClub(id)) continue;
      for (const x of lu) {
        if (!x.pid || x.reserveFor || !P(x.pid).hero || Sim.fitness(s, x.pid).status !== 'fit') continue;
        const [ph, v] = CONFIG.heroLine[primaryGroup(P(x.pid))];
        for (const k of ph === 'all' ? ['atk', 'ctl', 'dfn'] : [ph]) me[k] *= 1 + v;
      }
    }
    for (const [id, me, opp] of [[homeId, pH, pA], [awayId, pA, pH]]) {
      if (hasRelic(s, id, 'baton')) { const ahead = me.ctl > opp.ctl; me.ctl *= 1 + CONFIG.relic.baton; if (!ahead && me.ctl > opp.ctl) relicHit(s, id, 'baton'); }
    }
    const boost = (id, me, opp, home) => {
      let b = 1;
      const RV = CONFIG.relic;
      if (hasRelic(s, id, 'knife') && opp.atk > me.atk) { b *= 1 + RV.knife; relicHit(s, id, 'knife'); }
      if (home && hasRelic(s, id, 'magnet')) b *= 1 + RV.magnet;
      if (!home && hasRelic(s, id, 'scarf')) b *= 1 + RV.scarf;
      const oppId = home ? awayId : homeId;
      if (hasRelic(s, id, 'horn') && !isClub(oppId)) { b *= 1 + RV.horn; relicHit(s, id, 'horn'); }
      if (hasRelic(s, id, 'sling')) { const t = Sim.sortedTable(s); if (t.findIndex(r => r.id === oppId) < t.findIndex(r => r.id === id)) { b *= 1 + RV.sling; relicHit(s, id, 'sling'); } }
      if (hasRelic(s, id, 'drum') && s.season.table[id].form.slice(-1)[0] === 'W') { b *= 1 + RV.drum; relicHit(s, id, 'drum'); }
      const md = !isClub(id) && s.season.mods[id];
      if (md) { // one-block card effects on chances
        if (home && md.home) b *= md.home;
        if (!home && md.away) b *= md.away;
        if (md.vsMgr && !isClub(oppId)) b *= md.vsMgr;
      }
      return b;
    };
    const xh = Sim.expectedGoals(pH, pA, true, boost(homeId, pH, pA, true)), xa = Sim.expectedGoals(pA, pH, false, boost(awayId, pA, pH, false));
    const hg = poisson(s, xh), ag = poisson(s, xa);
    const goals = [];
    const addGoals = (n, lu, mid) => {
      for (let i = 0; i < n; i++) {
        const sc = weightedPick(s, lu.filter(x => x.pid), x => SCORE_WEIGHT[x.type] * Math.pow(x.eff / 80, 4) + 0.01);
        goals.push({ pid: sc.pid, mid, min: randInt(s, 1, 90) });
      }
    };
    addGoals(hg, luH, homeId); addGoals(ag, luA, awayId);
    goals.sort((a, b) => a.min - b.min);

    // Season stats (apps, goals, match ratings for MVP)
    const rate = (lu, mid, gf, ga) => lu.forEach(x => {
      if (!x.pid) return;
      const k = `${mid}|${x.pid}`; // same player can appear for his real club and a fantasy team
      const st = s.season.pstats[k] || (s.season.pstats[k] = { pid: x.pid, mid, apps: 0, goals: 0, rsum: 0 });
      const myGoals = goals.filter(g => g.pid === x.pid).length;
      st.apps++; st.goals += myGoals;
      let r = 6.4 + (x.eff - 75) * 0.05 + myGoals * 0.8 + (gf > ga ? 0.3 : gf < ga ? -0.3 : 0) + (rand(s) - 0.5) * 0.8;
      if (x.line === 'def' || x.line === 'gk') r += ga === 0 ? 0.6 : -0.15 * ga;
      st.rsum += r;
    });
    rate(luH, homeId, hg, ag); rate(luA, awayId, ag, hg);
    for (const [id, lu, gf, ga, home] of [[homeId, luH, hg, ag, true], [awayId, luA, ag, hg, false]]) {
      if (hasRelic(s, id, 'wall') && ga === 0) relicHit(s, id, 'wall');
      if (home && hasRelic(s, id, 'magnet') && gf > ga) relicHit(s, id, 'magnet');
      if (!home && hasRelic(s, id, 'scarf') && gf > ga) relicHit(s, id, 'scarf');
      if (hasRelic(s, id, 'gloves') && ga === 0) relicHit(s, id, 'gloves');
      const star = lu.find(x => x.boot), n = star ? goals.filter(g => g.pid === star.pid && g.mid === id).length : 0;
      if (n) relicHit(s, id, 'boot', n, star.name);
    }

    // Table
    const upd = (id, gf, ga) => {
      const t = s.season.table[id];
      t.mp++; t.gf += gf; t.ga += ga;
      if (gf > ga) { t.w++; t.pts += 3; t.form.push('W'); } else if (gf === ga) { t.d++; t.pts += 1; t.form.push('D'); } else { t.l++; t.form.push('L'); }
    };
    if (week < modeOf(s).leagueWeeks) { upd(homeId, hg, ag); upd(awayId, ag, hg); } // CL knockouts do not count in the table

    // Notable events
    const diff = Math.abs(hg - ag);
    if (diff >= 4 && involvesManager) {
      const [w, l] = hg > ag ? [homeId, awayId] : [awayId, homeId];
      s.season.log.push({ week, type: 'big', mids: [w, l], text: `${teamName(s, w)} thrashed ${teamName(s, l)} ${Math.max(hg, ag)}–${Math.min(hg, ag)}.` });
    }
    const perPlayer = {};
    goals.forEach(g => (perPlayer[g.pid] = (perPlayer[g.pid] || 0) + 1));
    for (const [pid, n] of Object.entries(perPlayer)) {
      const mid = goals.find(g => g.pid === pid).mid;
      if (n >= 3 && !isClub(mid)) s.season.log.push({ week, type: 'hattrick', mids: [homeId, awayId], text: `Hat-trick! ${P(pid).name} scored ${n} for ${teamName(s, mid)}.` });
    }
    const r1 = v => Math.round(v * 10) / 10, ph = p => [r1(p.atk), r1(p.ctl), r1(p.dfn)];
    // xg + phases kept for the block report (managers' matches only, to keep saves small)
    s.season.results.push({ week, home: homeId, away: awayId, hg, ag, goals, ...(involvesManager ? { xg: [Math.round(xh * 100) / 100, Math.round(xa * 100) / 100], ph: [ph(pH), ph(pA)] } : {}) });
  },

  injure(s, m, pid, weeks, kind, week, extra = '') {
    s.season.fitness[pid] = { status: 'injured', weeks };
    s.season.lostWeeks[pid] = (s.season.lostWeeks[pid] || 0) + weeks;
    delete s.season.reserves[pid];
    const r = Sim.reserveFor(s, pid, m.slots.find(sl => sl.playerId === pid).type);
    const fromBench = r && Bench.isBench(s, m, r.id);
    const cover = fromBench ? ` ${r.name} (${r.rating + benchPlusOf(s, m)}) comes in from the bench.` : ` ${r ? r.name : 'A reserve'} (${Sim.reserveRating(P(pid), r) + scopePlus(m)}) comes in instead.`;
    s.season.log.push({ week, type: 'injury', mids: [m.id], text: `${extra}${P(pid).name} (${m.teamName}) has ${kind} and is out for ${weeks} ${weeks === 1 ? 'round' : 'rounds'}.${cover}` });
  },

  updateFitness(s, week) {
    for (const m of s.managers) {
      const mods = s.season.mods[m.id] || {};
      m.slots.forEach((sl, idx) => {
        const pid = sl.playerId, p = P(pid), f = Sim.fitness(s, pid);
        if (f.status !== 'fit') {
          f.weeks--;
          if (f.weeks <= 0) {
            if (f.status === 'injured') s.season.log.push({ week, type: 'return', mids: [m.id], text: `${p.name} is back in the ${m.teamName} squad.` });
            delete s.season.fitness[pid]; delete s.season.reserves[pid];
          } else s.season.fitness[pid] = f;
          return;
        }
        if (mods.rest === pid || (mods.prospect && mods.prospect.slotIdx === idx)) return;
        const pending = s.season.pending.find(e => e.pid === pid && e.week === week);
        if (pending) { Sim.injure(s, m, pid, randInt(s, 3, 6), 'a muscle injury', week, 'Pushing him backfired: '); return; }
        const band = s.season.bands && s.season.bands[m.id];
        const bandMult = band && band.captain === pid ? CONFIG.captainInjuryMult : band && band.star === pid ? CONFIG.starInjuryMult : 1;
        let roll2;
        const age = Math.max(0, p.age - 29), roll = rand(s), chance = (0.011 + age * 0.0015) * bandMult;
        if (roll < chance && mods.noInjury) return; // physio prevention
        const tape = m.relics.includes('tape'), tapeKeep = 1 - CONFIG.relic.tape;
        if (roll < chance && tape && roll >= chance * tapeKeep) { relicHit(s, m.id, 'tape'); return; } // Lucky Tape removes part of the ordinary risk
        if (roll < chance && (mods.lowInjury || (s.season.lab || {})[m.id]) && roll >= chance / 2) return; // soft pitch / science lab: half the risk (same half as the tape, so they do not stack)
        if (roll < chance) {
          Sim.injure(s, m, pid, pickOne(s, [1, 1, 2, 2, 3, 3, 4, 5, 6, 8]), pickOne(s, INJURY_TYPES), week);
        } else if (mods.push !== pid && (roll2 = rand(s)) < 0.03 + age * 0.005) {
          if (tape && roll2 >= (0.03 + age * 0.005) * tapeKeep) { { const h = relicHit(s, m.id, 'tape', 0); h.tired = (h.tired || 0) + 1; } return; } // Lucky Tape: same share of ordinary fatigue
          s.season.fitness[pid] = { status: 'tired', weeks: randInt(s, 1, 2) };
          s.season.log.push({ week, type: 'tired', mids: [m.id], text: `${p.name} (${m.teamName}) is tired and plays at 85 %.` });
        }
      });
    }
  },

  startChunk(s) {
    const [a, b] = Sim.chunkBounds(s)[s.season.chunkIdx];
    if (s.season.week > 0) s.season.prevPos = Object.fromEntries(Sim.sortedTable(s).map((t, i) => [t.id, i + 1])); // table arrows (QoL, 13 Dec)
    for (const m of s.managers) {
      const mods = s.season.mods[m.id] || {};
      if (mods.push) {
        delete s.season.fitness[mods.push];
        if (rand(s) < CONFIG.pushInjuryChance) s.season.pending.push({ pid: mods.push, week: randInt(s, a, b - 1) });
      }
      if (mods.rest) delete s.season.fitness[mods.rest];
      if (mods.camp) {
        m.slots.forEach(sl => {
          if (Sim.fitness(s, sl.playerId).status === 'fit' && rand(s) < 0.2) s.season.fitness[sl.playerId] = { status: 'tired', weeks: randInt(s, 1, 2) };
        });
      }
    }
    s.season.stage = 'playing';
  },

  simulateWeek(s) {
    const week = s.season.week;
    for (const [h, a] of s.season.schedule[week]) Sim.playMatch(s, h, a, week);
    Sim.updateFitness(s, week);
    Duel.settle(s, week);
    s.season.week++;
    if (s.season.week >= Sim.chunkBounds(s)[s.season.chunkIdx][1]) { s.season.stage = 'summary'; Sim.logRelics(s, week); if (s.season.ko) CL.afterBlock(s); }
  },
  // One line per relic that fired during the block.
  logRelics(s, week) {
    const TXT = {
      boot: (h, t) => `Golden Boot: ${h.extra} scored ${h.n} ${h.n === 1 ? 'goal' : 'goals'} for ${t} this block.`,
      baton: (h, t) => `Conductor's Baton tipped the midfield battle in ${h.n} ${h.n === 1 ? 'match' : 'matches'} for ${t}.`,
      knife: (h, t) => `Counter Knife gave ${t} extra chances in ${h.n} ${h.n === 1 ? 'match' : 'matches'} against teams with a better attack.`,
      wall: (h, t) => `Concrete Wall: ${t} kept ${h.n} clean ${h.n === 1 ? 'sheet' : 'sheets'}.`,
      tape: (h, t) => `Lucky Tape prevented ${[h.n ? `${h.n} ${h.n === 1 ? 'injury' : 'injuries'}` : '', h.tired ? `${h.tired} ${h.tired === 1 ? 'spell' : 'spells'} of fatigue` : ''].filter(Boolean).join(' and ')} at ${t}.`,
      magnet: (h, t) => `The Cauldron: ${t} won ${h.n} home ${h.n === 1 ? 'match' : 'matches'}.`,
      scarf: (h, t) => `Away Day Scarf: ${t} won ${h.n} away ${h.n === 1 ? 'match' : 'matches'}.`,
      gloves: (h, t) => `Iron Gloves: the ${t} keeper kept ${h.n} clean ${h.n === 1 ? 'sheet' : 'sheets'}.`,
      horn: (h, t) => `Derby Horn: ${t} were fired up in ${h.n} ${h.n === 1 ? 'match' : 'matches'} against friends.`,
      sling: (h, t) => `Giant's Sling: ${t} got extra chances in ${h.n} ${h.n === 1 ? 'match' : 'matches'} against teams above them.`,
      drum: (h, t) => `Momentum Drum: ${t} rode a win into ${h.n} ${h.n === 1 ? 'match' : 'matches'}.`,
    };
    for (const [k, h] of Object.entries(s.season.relicHits)) {
      const [mid, rel] = k.split('|');
      if (TXT[rel]) s.season.log.push({ week, type: 'relic', mids: [mid], text: TXT[rel](h, teamName(s, mid)) });
    }
    s.season.relicHits = {};
  },

  sortedTable(s) {
    return Object.entries(s.season.table).map(([id, t]) => ({ id, ...t, gd: t.gf - t.ga }))
      .sort((x, y) => y.pts - x.pts || y.gd - x.gd || y.gf - x.gf || teamName(s, x.id).localeCompare(teamName(s, y.id)));
  },
  topScorers(s, n = 10, managersOnly = false) {
    return Object.values(s.season.pstats).filter(st => st.goals > 0 && (!managersOnly || !isClub(st.mid)))
      .sort((a, b) => b.goals - a.goals || a.apps - b.apps).slice(0, n);
  },
};

/* ---------------- 4c. Manager dilemmas ---------------- */
// build(s, m) → dilemma object or null (not applicable). apply(s, m, choice, ctx) → sets next-chunk mods.
function bestStarter(s, m, exclude = []) {
  return m.slots.map(sl => P(sl.playerId))
    .filter(p => Sim.fitness(s, p.id).status !== 'injured' && !exclude.includes(p.id))
    .sort((a, b) => b.rating - a.rating)[0];
}
// Make up to n fit starters tired for 1–2 weeks (seeded). Returns the players hit.
function tireRandom(s, m, n, exclude = []) {
  const fit = m.slots.map(sl => P(sl.playerId)).filter(p => Sim.fitness(s, p.id).status === 'fit' && !exclude.includes(p.id));
  return shuffle(s, fit).slice(0, n).map(p => { s.season.fitness[p.id] = { status: 'tired', weeks: randInt(s, 1, 2) }; return p; });
}
/* Relics: build-defining items, max CONFIG.maxRelics per manager. Each one is checked where it acts
   (lineup, playMatch, updateFitness, bench) and counts its triggers in season.relicHits, logged once per block. */
const relicPct = k => `${+(CONFIG.relic[k] * 100).toFixed(1)} %`; // 0.035 → "3.5 %"
const RELICS = {
  boot:   { emoji: '⚽', name: 'Golden Boot', build: 'Star striker', fx: `Best attacker +${relicPct('boot')}` },
  baton:  { emoji: '🎼', name: "Conductor's Baton", build: 'Midfield control', fx: `+${relicPct('baton')} midfield control` },
  knife:  { emoji: '🗡️', name: 'Counter Knife', build: 'Counter-attack', fx: `+${relicPct('knife')} chances vs teams with a better attack` },
  wall:   { emoji: '🧱', name: 'Concrete Wall', build: 'Low block', fx: `+${relicPct('wall')} defence, −${relicPct('wallAtk')} attack` },
  tape:   { emoji: '🩹', name: 'Lucky Tape', build: 'Iron fitness', fx: CONFIG.relic.tape === 0.5 ? 'Half the injury and fatigue risk' : `−${relicPct('tape')} injury and fatigue risk` },
  magnet: { emoji: '🏟️', name: 'The Cauldron', build: 'Home fortress', fx: `+${relicPct('magnet')} chances at home` },
  scope:  { emoji: '🔭', name: "Scout's Spyglass", build: 'Bench scout', fx: `Bench players and reserves +${CONFIG.relic.scope} when they cover an injury, and one bench re-spin` },
  // 13 Dec (Fredrik approved the list): eight more builds.
  gloves:   { name: 'Iron Gloves', build: 'Safe hands', fx: `Keeper +${relicPct('gloves')}` },
  sling:    { name: "Giant's Sling", build: 'Giant killer', fx: `+${relicPct('sling')} chances vs teams above you in the table` },
  academy:  { name: 'Academy Badge', build: 'Youth project', fx: `Players aged 23 or under +${relicPct('academy')}` },
  oldguard: { name: 'Old Guard Medal', build: 'Experience', fx: `Players aged 30 or over +${relicPct('oldguard')}` },
  chalk:    { name: 'Wing Chalk', build: 'Wing play', fx: `Wingers and full-backs +${relicPct('chalk')}` },
  scarf:    { name: 'Away Day Scarf', build: 'Road warriors', fx: `+${relicPct('scarf')} chances away from home` },
  horn:     { name: 'Derby Horn', build: 'Friend hunter', fx: `+${relicPct('horn')} chances vs other managers` },
  drum:     { name: 'Momentum Drum', build: 'Momentum', fx: `+${relicPct('drum')} chances in the match after a win` },
};
const RELIC_ICON = { boot: 'ball', baton: 'pulse', knife: 'bolt', wall: 'shield', tape: 'cross', magnet: 'home', scope: 'eye', gloves: 'shield', sling: 'down', academy: 'star', oldguard: 'trophy', chalk: 'arrow', scarf: 'home', horn: 'bolt', drum: 'pulse' }; // UI line icons
function addRelic(s, m, id) {
  // A relic is owned once: a duplicate changes nothing and never puts another relic away.
  if (m.relics.includes(id)) return `${m.teamName} already have ${RELICS[id].name}.`;
  let note = '';
  if (m.relics.length >= CONFIG.maxRelics) note = ` ${RELICS[m.relics[0]].name} was put away.`;
  if (note) m.relics.shift();
  m.relics.push(id);
  return `${RELICS[id].name} (${RELICS[id].build}) for ${m.teamName}: ${RELICS[id].fx}.${note}`;
}
const hasRelic = (s, id, r) => !isClub(id) && managerById(s, id).relics.includes(r);
// Scout's Spyglass is passive: read from the relic list every time, so it ends the moment the relic is put away
// and can never stack. bench.plus holds only the card/cup bench boosts.
const scopePlus = m => (m.relics.includes('scope') ? CONFIG.relic.scope : 0);
const benchPlusOf = (s, m) => ((s.season.bench[m.id] || {}).plus || 0) + scopePlus(m);
const relicHit = (s, mid, r, n = 1, extra) => {
  const k = `${mid}|${r}`, h = s.season.relicHits[k] || (s.season.relicHits[k] = { n: 0, tired: 0 });
  h.n += n; if (extra) h.extra = extra;
  return h;
};
// "?" events between blocks. kind: valg (trade-off), sjanse (gamble), gave (windfall), uflaks (setback/quirk).
// Events with a single option are gifts or setbacks: they resolve with one click or by themselves after a few seconds.
const EVENT_KINDS = {
  valg: { label: 'Choice', weight: 4 },
  sjanse: { label: 'Gamble', weight: 2 },
  gave: { label: 'Gift', weight: 2, quick: true },
  uflaks: { label: 'Setback', weight: 2, quick: true },
  relikvie: { label: 'Relic', weight: 0 },
  vinter: { label: 'Winter window', weight: 0 },
  sjelden: { label: 'Rare', weight: 1 },
  ikon: { label: 'Icon', weight: 1 },
  duell: { label: 'Duel', weight: 0 },
};
// Rarity wheel: every random "?" card first lands on a tier, then a card of that tier is dealt.
// Icon falls back to Rare when the manager has no bench left (or no icon would improve the XI).
const TIERS = {
  common: { label: 'Common', weight: 35, kinds: ['valg', 'uflaks'] },
  uncommon: { label: 'Uncommon', weight: 35, kinds: ['gave', 'sjanse'] }, // 13 Dec: one ladder everywhere, gambles are a card type here
  rare: { label: 'Rare', weight: 20, kinds: ['sjelden'] },
  icon: { label: 'Icon', weight: 10, kinds: ['ikon'] },
};
const tierOfKind = kind => Object.keys(TIERS).find(t => TIERS[t].kinds.includes(kind));
const isQuick = d => !!EVENT_KINDS[d.kind].quick; // gifts and setbacks: short timer, no hand-over screen
const DILEMMAS = {
  congested: {
    kind: 'valg',
    build(s, m) {
      const tired = m.slots.map(sl => P(sl.playerId)).filter(p => Sim.fitness(s, p.id).status === 'tired').sort((a, b) => b.rating - a.rating)[0];
      const star = tired || bestStarter(s, m);
      if (!star) return null;
      const n = shortName(star.name);
      return {
        emoji: '🗓️', title: 'Fixture pile-up',
        text: `Three games in eight days. ${star.name} felt his thigh after the last match, and the medical team wants to ease the load.`,
        options: [
          { key: 'rest', label: `Rest ${n}`, desc: `${n} is rotated in and out and plays at about 75 % next block, with zero injury risk.` },
          { key: 'push', label: 'Play him anyway', desc: `Full strength all block, but a 35 % chance that ${n} picks up a muscle injury lasting several weeks.` },
        ],
        safe: 'rest', ctx: { pid: star.id },
      };
    },
    apply(s, m, key, ctx) {
      const mods = s.season.mods[m.id];
      if (key === 'rest') mods.rest = ctx.pid; else mods.push = ctx.pid;
      return key === 'rest' ? `${m.teamName} rest ${P(ctx.pid).name} through the busy spell.` : `${m.teamName} push ${P(ctx.pid).name} through the pain.`;
    },
  },
  mentality: {
    kind: 'valg',
    build(s, m) {
      return {
        emoji: '🧠', title: 'Tactical crossroads',
        text: `The TV pundits call ${m.teamName} "toothless and predictable". The dressing room wants an answer. Which mentality do you take into the next block?`,
        options: [
          { key: 'attack', label: 'All-out attack', desc: 'Full-backs push high: more goals going forward, but more open at the back.' },
          { key: 'balanced', label: 'Stay the course', desc: 'No change. Safe, but the pundits will feel proven right.' },
          { key: 'bus', label: 'Park the bus', desc: 'Compact and cynical: tighter at the back, but fewer chances.' },
        ],
        safe: 'balanced', ctx: {},
      };
    },
    apply(s, m, key) {
      const mods = s.season.mods[m.id];
      if (key === 'attack') { mods.att = 1.035; mods.def = 0.965; return `${m.teamName} go all-out attack.`; }
      if (key === 'bus') { mods.att = 0.965; mods.def = 1.035; return `${m.teamName} park the bus.`; }
      return `${m.teamName} stay the course.`;
    },
  },
  prospect: {
    kind: 'sjanse',
    build(s, m) {
      if ((s.season.mods[m.id] || {}).prospect) return null; // a loan or a legend already plays in a slot this block
      const starters = m.slots.map((sl, idx) => ({ idx, type: sl.type, p: P(sl.playerId) })).filter(x => x.type !== 'GK').sort((a, b) => a.p.rating - b.p.rating);
      for (const weak of starters.slice(0, 4)) {
        const kids = allLeaguePlayerIds(s).map(P).filter(q => !s.draft.drafted[q.id] && !Object.values(s.season.reserves).includes(q.id) && !Bench.allPids(s).includes(q.id) && q.age <= 21 && fitsSlot(q, weak.type)).sort((a, b) => b.rating - a.rating).slice(0, 3);
        if (!kids.length) continue;
        const kid = pickOne(s, kids);
        return {
          emoji: '🌱', title: 'The kid knocks on the door',
          text: `${kid.name} (${kid.age}, ${DB.clubs[kid.club].name}) has been tearing up training and is with you on loan. He could go straight in for ${weak.p.name} next block. Nobody knows if he is ready.`,
          options: [
            { key: 'gamble', label: 'Give him a chance', desc: `Could explode (up to +12) or fall flat (–4) compared with his usual rating of ${kid.rating}.`, fx: `Replaces ${weak.p.name} (${weak.p.rating}) for one block. Plays at ${kid.rating - 4}–${kid.rating + 12}` },
            { key: 'keep', label: `Keep ${shortName(weak.p.name)}`, desc: `${weak.p.name} keeps his place. No change.` },
          ],
          safe: 'keep', swap: { in: kid.id, out: weak.p.id }, ctx: { slotIdx: weak.idx, pid: kid.id },
        };
      }
      return null;
    },
    apply(s, m, key, ctx) {
      if (key !== 'gamble') return `${m.teamName} trust the regulars.`;
      s.season.mods[m.id].prospect = { slotIdx: ctx.slotIdx, pid: ctx.pid, rating: P(ctx.pid).rating + randInt(s, -4, 12) };
      return `${m.teamName} throw young ${P(ctx.pid).name} in at the deep end.`;
    },
  },
  camp: {
    kind: 'valg',
    build() {
      return {
        emoji: '🏝️', title: 'Mid-season training camp',
        text: 'The club has been offered a brutal training camp in Marbella over the international break. The players are, to put it mildly, not thrilled.',
        options: [
          { key: 'hard', label: 'Work them hard', desc: 'A slightly stronger team all next block, but each player has a 20 % chance of starting it tired.' },
          { key: 'off', label: 'Give them time off', desc: 'No effect. The players love you.' },
        ],
        safe: 'off', ctx: {},
      };
    },
    apply(s, m, key) {
      if (key === 'hard') { s.season.mods[m.id].all = 1.02; s.season.mods[m.id].camp = true; return `${m.teamName} head to a tough camp in Marbella.`; }
      return `${m.teamName} give the players time off.`;
    },
  },
  contract: {
    kind: 'valg',
    build(s, m) {
      const star = bestStarter(s, m);
      const other = star && bestStarter(s, m, [star.id]);
      if (!star || !other) return null;
      const n = shortName(star.name);
      return {
        emoji: '✍️', title: 'Contract drama',
        text: `${star.name}'s agent has called five times today. He wants the armband and a new contract, or he is "considering his future".`,
        options: [
          { key: 'armband', label: 'Give him the armband', desc: `${n} lifts his game (+8 %), but ${other.name} sulks and plays worse (–8 %).` },
          { key: 'ignore', label: 'Ignore the agent', desc: `50 % chance that ${n} sulks (–12 %) all next block.` },
        ],
        safe: 'armband', ctx: { pid: star.id, other: other.id },
      };
    },
    apply(s, m, key, ctx) {
      const mods = s.season.mods[m.id];
      mods.playerMult = mods.playerMult || {};
      if (key === 'armband') {
        mods.playerMult[ctx.pid] = 1.08; mods.playerMult[ctx.other] = 0.92;
        return `©️ ${P(ctx.pid).name} is the new captain of ${m.teamName}. ${P(ctx.other).name} is not impressed.`;
      }
      if (rand(s) < 0.5) { mods.playerMult[ctx.pid] = 0.88; return `${P(ctx.pid).name} sulks after ${m.teamName} ignored his agent.`; }
      return `${P(ctx.pid).name} shrugged it off when ${m.teamName} ignored his agent.`;
    },
  },
  // --- New "?" events: lab/scout/sponsor are trade-offs, gifts and setbacks resolve with one click. ---
  lab: {
    kind: 'sjanse',
    build() {
      return {
        emoji: '🧪', title: 'Mystery training method',
        text: 'A sports scientist with far too many cables turns up at training. He promises "marginal gains". Nobody quite understands what the machine does.',
        options: [
          { key: 'skip', label: 'No, thanks', desc: 'No effect. Safe.' },
          { key: 'try', label: 'Try it carefully', desc: '60 % chance of a slightly stronger team (+3 %) next block, otherwise nothing happens.' },
          { key: 'allin', label: 'Whole squad in the machine', desc: '40 % chance of a much stronger team (+7 %). Otherwise the team gets weaker (–4 %) and one player gets tired.' },
        ],
        safe: 'skip', ctx: {},
      };
    },
    apply(s, m, key) {
      const mods = s.season.mods[m.id];
      if (key === 'try') {
        if (rand(s) < 0.6) { mods.all = 1.03; return `The careful test worked: ${m.teamName} are a bit sharper next block (+3 %).`; }
        return `${m.teamName} tested the machine. It beeped a bit and did nothing.`;
      }
      if (key === 'allin') {
        if (rand(s) < 0.4) { mods.all = 1.07; return `Jackpot! The machine made ${m.teamName} much stronger next block (+7 %).`; }
        mods.all = 0.96;
        const p = tireRandom(s, m, 1)[0];
        return `The machine broke mid-session. ${m.teamName} are weaker next block (–4 %)${p ? `, and ${p.name} is tired` : ''}.`;
      }
      return `${m.teamName} sent the sports scientist home.`;
    },
  },
  scout: {
    kind: 'valg',
    build() {
      return {
        emoji: '🕵️', title: 'Misplaced scouting report',
        text: 'An envelope marked "MANAGER ONLY" ended up in the wrong pigeonhole. Inside are detailed notes on next block\'s opponents.',
        options: [
          { key: 'file', label: 'Put it in a drawer', desc: 'No change.' },
          { key: 'counter', label: 'Play on the counter', desc: 'Tighter at the back (+4 %), slightly fewer chances going forward (–2 %).' },
          { key: 'dice', label: 'Let the assistant pick a note', desc: 'Completely unpredictable: could boost your attack or defence, or mess things up.' },
        ],
        safe: 'file', ctx: {},
      };
    },
    apply(s, m, key) {
      const mods = s.season.mods[m.id];
      if (key === 'counter') { mods.def = 1.04; mods.att = 0.98; return `${m.teamName} switch to counter-attacking football (+4 % at the back, –2 % going forward).`; }
      if (key === 'dice') {
        const roll = pickOne(s, [
          [() => (mods.att = 1.05), 'drew "attack down the left". It worked: +5 % going forward'],
          [() => (mods.def = 1.05), 'drew "double up on their striker". It worked: +5 % at the back'],
          [() => (mods.all = 1.03), 'drew "just go for it". The whole team lifts 3 %'],
          [() => (mods.all = 0.97), 'drew a shopping list. The team is confused: –3 %'],
        ]);
        roll[0]();
        return `The ${m.teamName} assistant ${roll[1]}.`;
      }
      return `${m.teamName} put the scouting report in a drawer.`;
    },
  },
  sponsor: {
    kind: 'valg',
    build(s, m) {
      const star = bestStarter(s, m);
      if (!star) return null;
      const n = shortName(star.name);
      return {
        emoji: '📸', title: 'The sponsor wants an advert',
        text: `The shirt sponsor wants to film ${star.name} in bubble wrap on a bouncy castle. The money is good, but filming takes a whole training day.`,
        options: [
          { key: 'decline', label: 'Say no', desc: 'No change.' },
          { key: 'film', label: `Send ${n}`, desc: `${n} gets a confidence boost (+6 %), but another player is tired after the extra session.` },
          { key: 'mascot', label: 'Send the mascot instead', desc: 'If it goes viral, the team gets a lift. If it flops, the whole league laughs at you.' },
        ],
        safe: 'decline', ctx: { pid: star.id },
      };
    },
    apply(s, m, key, ctx) {
      const mods = s.season.mods[m.id];
      if (key === 'film') {
        mods.playerMult = mods.playerMult || {};
        mods.playerMult[ctx.pid] = 1.06;
        const p = tireRandom(s, m, 1, [ctx.pid])[0];
        return `${P(ctx.pid).name} loved the camera (+6 %)${p ? `, but ${p.name} is tired after the extra session` : ''}.`;
      }
      if (key === 'mascot') {
        if (rand(s) < 0.5) { mods.all = 1.02; return `The ${m.teamName} mascot video went viral. The dressing room is in a great mood (+2 %).`; }
        mods.all = 0.98; return `The ${m.teamName} mascot video flopped. The whole league is laughing (–2 %).`;
      }
      return `${m.teamName} turned the sponsor down.`;
    },
  },
  physio: {
    kind: 'gave',
    build(s, m) {
      const hurt = m.slots.filter(sl => Sim.fitness(s, sl.playerId).status === 'injured').length;
      return { emoji: '🩺', title: 'The miracle physio', text: `A retired physio with magic hands spends a week with you.${hurt ? ` ${hurt} ${hurt === 1 ? 'player is' : 'players are'} injured.` : ''}`,
        options: [{ key: 'heal', label: 'Treat the injuries', desc: '' }, { key: 'prevent', label: 'Prevention', desc: '' }], safe: 'heal', ctx: {} };
    },
    apply(s, m, key) {
      if (key === 'prevent') { s.season.mods[m.id].noInjury = true; return `The ${m.teamName} physio works on prevention: no new injuries next block.`; }
      const healed = [];
      for (const sl of m.slots) {
        const f = s.season.fitness[sl.playerId];
        if (f) { if (f.status === 'injured') s.season.lostWeeks[sl.playerId] -= f.weeks; healed.push(P(sl.playerId).name); delete s.season.fitness[sl.playerId]; delete s.season.reserves[sl.playerId]; }
      }
      return healed.length ? `The miracle physio got ${healed.join(' and ')} at ${m.teamName} fully fit.` : `Everyone at ${m.teamName} was fit. The physio drank coffee.`;
    },
  },
  hotstreak: {
    kind: 'gave',
    build(s, m) {
      const fit = shuffle(s, m.slots.map(sl => P(sl.playerId)).filter(p => Sim.fitness(s, p.id).status === 'fit')).slice(0, 2);
      if (fit.length < 2) return null;
      return { emoji: '🔥', title: 'Purple patch', text: 'Two players are hitting everything in training. Who gets to ride the wave?',
        options: fit.map((p, i) => ({ key: 'p' + i, label: shortName(p.name), desc: '', fx: `${shortName(p.name)} +10 %` })), safe: 'p0', ctx: { pids: fit.map(p => p.id) } };
    },
    apply(s, m, key, ctx) {
      const pid = ctx.pids[key === 'p1' ? 1 : 0], mods = s.season.mods[m.id];
      mods.playerMult = mods.playerMult || {};
      mods.playerMult[pid] = 1.1;
      return `${P(pid).name} is in red-hot form for ${m.teamName} (+10 %).`;
    },
  },
  fanfund: {
    kind: 'gave',
    build() {
      return { emoji: '🎉', title: 'The fans chip in', text: 'The supporters club has raised some money. What should it go on?',
        options: [{ key: 'flight', label: 'Charter flights', desc: '' }, { key: 'scout', label: 'Bench training', desc: '', fx: 'Bench players +2 when they come in' }], safe: 'flight', ctx: {} };
    },
    apply(s, m, key) {
      if (key === 'scout') { if (s.season.bench[m.id]) s.season.bench[m.id].plus = (s.season.bench[m.id].plus || 0) + CONFIG.benchPlus; return `The ${m.teamName} fans paid for bench training (+2 for bench players).`; }
      s.season.mods[m.id].all = 1.02; return `The ${m.teamName} fans chipped in for charter flights (+2 %).`;
    },
  },
  mystery: {
    kind: 'gave',
    build(s, m) {
      const full = m.relics.length >= CONFIG.maxRelics;
      return { emoji: '📦', title: 'Mystery parcel in the dressing room', text: 'No sender, just a sticker: "For the manager".',
        options: [{ key: 'open', label: 'Open it', desc: '', fx: `Random relic${full ? `, replaces ${RELICS[m.relics[0]].name}` : ''}` }, { key: 'sell', label: 'Sell it online', desc: '' }],
        safe: full ? 'sell' : 'open', ctx: {} };
    },
    apply(s, m, key) {
      if (key === 'sell') { s.season.mods[m.id].all = 1.02; return `${m.teamName} sold the parcel and bought new balls (+2 %).`; }
      const id = pickOne(s, Object.keys(RELICS).filter(r => !m.relics.includes(r)));
      return `The parcel contained ${addRelic(s, m, id)}`;
    },
  },
  flu: {
    kind: 'uflaks',
    build() {
      return { emoji: '🤢', title: 'Stomach bug in the camp', text: 'Someone ate a petrol station prawn sandwich on the bus.',
        options: [{ key: 'shield', label: 'Protect the star', desc: '' }, { key: 'isolate', label: 'Isolate the squad', desc: '' }], safe: 'shield', ctx: {} };
    },
    apply(s, m, key) {
      if (key === 'isolate') { s.season.mods[m.id].all = 0.98; return `${m.teamName} isolated the squad. Nobody got ill, but training suffered (–2 %).`; }
      const star = bestStarter(s, m);
      const ps = tireRandom(s, m, 2, star ? [star.id] : []);
      return ps.length ? `Stomach bug at ${m.teamName}: ${ps.map(p => p.name).join(' and ')} ${ps.length === 1 ? 'is' : 'are'} tired${star ? `, but ${star.name} escaped` : ''}.` : `The bug passed ${m.teamName} by.`;
    },
  },
  boots: {
    kind: 'uflaks',
    build() {
      return { emoji: '👟', title: 'Wrong boots delivered', text: 'The supplier sent indoor trainers. For grass. In November.',
        options: [{ key: 'wear', label: 'Play in them', desc: '' }, { key: 'borrow', label: 'Borrow from the youth team', desc: '' }], safe: 'wear', ctx: {} };
    },
    apply(s, m, key) {
      if (key === 'borrow') {
        if (rand(s) < 0.5) return `The youth team had the right boots. ${m.teamName} got away with it.`;
        s.season.mods[m.id].att = 0.95; return `The youth boots were two sizes too small. ${m.teamName} get –5 % going forward.`;
      }
      s.season.mods[m.id].att = 0.97; return `${m.teamName} slide around in the wrong boots (–3 % going forward).`;
    },
  },
  haircut: {
    kind: 'uflaks',
    build(s, m) {
      const gk = m.slots.find(sl => sl.type === 'GK');
      return { emoji: '💇', title: 'The keeper has a new haircut', text: `${P(gk.playerId).name} has a bold new hairdo. Will it help, or ruin his focus?`,
        options: [{ key: 'praise', label: 'Praise the haircut', desc: '' }, { key: 'barber', label: 'Send him to the barber', desc: '' }], safe: 'barber', ctx: { pid: gk.playerId } };
    },
    apply(s, m, key, ctx) {
      const mods = s.season.mods[m.id];
      mods.playerMult = mods.playerMult || {};
      if (key === 'barber') { mods.playerMult[ctx.pid] = 0.98; return `${P(ctx.pid).name} has his old haircut back, but is a bit grumpy (–2 %).`; }
      const up = rand(s) < 0.5;
      mods.playerMult[ctx.pid] = up ? 1.06 : 0.94;
      return up ? `The new haircut gave ${P(ctx.pid).name} superpowers (+6 %).` : `${P(ctx.pid).name} keeps checking himself in the mirror (–6 %).`;
    },
  },
  // ---- 13 Dec (Fredrik approved): ten more cards ----
  mindgames: {
    kind: 'valg',
    build(s, m) {
      const rivals = s.managers.filter(x => x.id !== m.id);
      if (!rivals.length) return null;
      const r = pickOne(s, rivals);
      return { title: 'Mind games', text: `${r.name} told the papers that ${m.teamName} "would struggle in a pub league". The cameras are waiting for your answer.`,
        options: [{ key: 'fire', label: 'Fire back', desc: 'Your players are fired up for the friends, but lose their shape a little.' },
          { key: 'calm', label: 'Stay calm', desc: '"No comment." Nothing changes.' }], safe: 'calm', ctx: {} };
    },
    apply(s, m, key) {
      if (key !== 'fire') return `${m.teamName} kept quiet in the press.`;
      const mods = s.season.mods[m.id];
      mods.vsMgr = (mods.vsMgr || 1) * 1.06; mods.def = (mods.def || 1) * 0.98;
      return `${m.teamName} fired back in the press. The friends had better watch out.`;
    },
  },
  party: {
    kind: 'valg',
    build(s, m) {
      const cap = (s.season.bands && s.season.bands[m.id] && s.season.bands[m.id].captain && P(s.season.bands[m.id].captain)) || bestStarter(s, m);
      if (!cap) return null;
      return { title: "The captain's birthday", text: `${cap.name} turns ${cap.age + 1} and has booked a karaoke room for the whole squad. On a Tuesday.`,
        options: [{ key: 'allow', label: 'Let them party', desc: 'Great for team spirit, but someone might not be fresh on Saturday.' },
          { key: 'cancel', label: 'Cancel it', desc: 'Cake in the canteen instead. No change.' }], safe: 'cancel', ctx: {} };
    },
    apply(s, m, key) {
      if (key !== 'allow') return `${m.teamName} had cake in the canteen.`;
      const mods = s.season.mods[m.id];
      mods.all = (mods.all || 1) * 1.02;
      const hit = rand(s) < 0.15 ? tireRandom(s, m, 1) : [];
      return `${m.teamName} partied (+2 %).${hit.length ? ` ${hit[0].name} is still tired.` : ' Everyone made it to training.'}`;
    },
  },
  penalties: {
    kind: 'sjanse',
    build(s, m) {
      const st = m.slots.map(sl => P(sl.playerId)).filter(p => POS_GROUPS.ATTK.positions.includes(p.positions[0])).sort((a, b) => b.rating - a.rating)[0] || bestStarter(s, m);
      if (!st) return null;
      return { title: 'Penalty row', text: `${st.name} grabbed the ball from the regular taker in training and scored ten in a row. Now he wants the job.`,
        options: [{ key: 'striker', label: `Give ${shortName(st.name)} the job`, desc: 'He could be ice cold, or he could freeze.' },
          { key: 'keep', label: 'Keep the old taker', desc: 'No change.' }], safe: 'keep', ctx: {} };
    },
    apply(s, m, key) {
      if (key !== 'striker') return `${m.teamName} kept their penalty taker.`;
      const mods = s.season.mods[m.id], up = rand(s) < 0.5;
      mods.att = (mods.att || 1) * (up ? 1.06 : 0.97);
      return up ? `The new penalty taker at ${m.teamName} is ice cold (+6 % attack).` : `The new penalty taker at ${m.teamName} froze (−3 % attack).`;
    },
  },
  storm: {
    kind: 'sjanse',
    build() {
      return { title: 'Storm warning', text: 'Gale-force winds are forecast for the whole block. The assistant wants to go long and play for second balls.',
        options: [{ key: 'long', label: 'Go long', desc: 'Works well in the wind, unless it does not.' },
          { key: 'pass', label: 'Keep passing', desc: 'No change.' }], safe: 'pass', ctx: {} };
    },
    apply(s, m, key) {
      if (key !== 'long') return `${m.teamName} kept passing through the storm.`;
      const mods = s.season.mods[m.id], up = rand(s) < 0.6;
      mods.all = (mods.all || 1) * (up ? 1.04 : 0.97);
      return up ? `${m.teamName} went long and the wind was on their side (+4 %).` : `${m.teamName} went long and the ball kept blowing out (−3 %).`;
    },
  },
  viral: {
    kind: 'gave',
    build(s, m) {
      const st = m.slots.map(sl => P(sl.playerId)).filter(p => POS_GROUPS.ATTK.positions.includes(p.positions[0]) && Sim.fitness(s, p.id).status !== 'injured').sort((a, b) => b.rating - a.rating)[0];
      if (!st) return null;
      return { title: 'Viral celebration', text: `${st.name}'s goal celebration has 40 million views. The whole country is copying it.`,
        options: [{ key: 'star', label: `Let ${shortName(st.name)} enjoy it`, desc: '', fx: `${shortName(st.name)} +6 %` }, { key: 'team', label: 'Make it a team dance', desc: '', fx: '+2 % team' }], safe: 'team', ctx: { pid: st.id } };
    },
    apply(s, m, key, ctx) {
      const mods = s.season.mods[m.id];
      if (key === 'star') { mods.playerMult = mods.playerMult || {}; mods.playerMult[ctx.pid] = (mods.playerMult[ctx.pid] || 1) * 1.06; return `${P(ctx.pid).name} is on top of the world (+6 %).`; }
      mods.all = (mods.all || 1) * 1.02; return `The whole ${m.teamName} squad does the dance (+2 %).`;
    },
  },
  pitch: {
    kind: 'gave',
    build() {
      return { title: 'The perfect pitch', text: 'The groundsman has had the best month of his life. What should he do with the grass?',
        options: [{ key: 'fast', label: 'Short and fast', desc: '', fx: '+5 % chances at home' }, { key: 'soft', label: 'Soft and deep', desc: '', fx: 'Half the injury risk' }], safe: 'fast', ctx: {} };
    },
    apply(s, m, key) {
      const mods = s.season.mods[m.id];
      if (key === 'soft') { mods.lowInjury = true; return `${m.teamName} play on a soft pitch: half the injury risk next block.`; }
      mods.home = (mods.home || 1) * 1.05; return `${m.teamName} play on a fast pitch at home (+5 % chances).`;
    },
  },
  bus: {
    kind: 'uflaks',
    build() {
      return { title: 'The team bus broke down', text: 'Smoke from the engine, two hours from the next away ground. The driver says "probably the gearbox".',
        options: [{ key: 'walk', label: 'Walk the last bit', desc: '', fx: '1–2 players tired' }, { key: 'taxi', label: 'Order taxis', desc: '', fx: '−2 % chances away' }], safe: 'taxi', ctx: {} };
    },
    apply(s, m, key) {
      if (key === 'walk') { const ps = tireRandom(s, m, randInt(s, 1, 2)); return `${m.teamName} walked in. ${ps.length ? `${ps.map(p => p.name).join(' and ')} ${ps.length === 1 ? 'is' : 'are'} tired.` : 'Nobody minded.'}`; }
      const mods = s.season.mods[m.id];
      mods.away = (mods.away || 1) * 0.98; return `${m.teamName} spent the block in taxis (−2 % away).`;
    },
  },
  referee: {
    kind: 'uflaks',
    build() {
      return { title: 'The referee has it in for you', text: 'Three penalties against you in two games. The same referee has your next block.',
        options: [{ key: 'accept', label: 'Accept it', desc: '', fx: '−3 % team' }, { key: 'complain', label: 'Complain to the league', desc: '', fx: '50 %: nothing. 50 %: −5 % team' }], safe: 'accept', ctx: {} };
    },
    apply(s, m, key) {
      const mods = s.season.mods[m.id];
      if (key === 'complain' && rand(s) < 0.5) return `The league agreed with ${m.teamName}. A new referee takes over.`;
      const f = key === 'complain' ? 0.95 : 0.97;
      mods.all = (mods.all || 1) * f;
      return key === 'complain' ? `The league ignored ${m.teamName}, and the referee heard about it (−5 %).` : `${m.teamName} bite their tongue (−3 %).`;
    },
  },
  relic: {
    kind: 'relikvie', special: true, // only dealt at RELIC_PAUSES, never drawn at random
    build(s, m) {
      const offer = shuffle(s, Object.keys(RELICS).filter(r => !m.relics.includes(r))).slice(0, 3);
      if (!offer.length) return null;
      const full = m.relics.length >= CONFIG.maxRelics;
      return { emoji: '🏺', title: 'Choose a relic', text: `Relics give your team a clear identity for the rest of the season. You can hold ${CONFIG.maxRelics}.${full ? ` A new pick replaces ${RELICS[m.relics[0]].name}.` : ''}`,
        options: [...offer.map(r => ({ key: r, label: RELICS[r].name, icon: RELIC_ICON[r], desc: RELICS[r].build, fx: RELICS[r].fx })), ...(full ? [{ key: 'skip', label: 'Keep what I have', desc: '', fx: 'No change' }] : [])],
        safe: full ? 'skip' : offer[0], ctx: {} };
    },
    apply(s, m, key) { return key === 'skip' || !RELICS[key] ? `${m.teamName} kept their relics.` : `${addRelic(s, m, key)}`; },
  },
  winter: {
    kind: 'vinter', special: true, // only dealt after block CONFIG.winterAfter
    build(s, m) {
      const offers = Winter.offers(s, m);
      if (!offers.length) return null;
      return { title: 'Winter window', text: `Three spots in your XI are up for review. Sign any of the ${offers.length} targets, or none. Signings stay for the rest of the season; the player you let go returns to the pool.`,
        options: [{ key: 'done', label: 'Confirm', desc: '', fx: '' }], safe: 'done', ctx: { offers } };
    },
    apply(s, m, key, ctx, picks = []) {
      const done = Winter.execute(s, m, ctx.offers, picks);
      return done.length ? `Winter window: ${m.teamName} signed ${done.map(t => `${P(t.in).name} (${P(t.in).rating}) for ${P(t.out).name} (${P(t.out).rating})`).join(', ')}.` : `Winter window: ${m.teamName} kept their squad.`;
    },
  },
  // ---- Rare tier: bigger effects than common cards, still a choice between two good things ----
  masterclass: {
    kind: 'sjelden',
    build(s, m) {
      const hurt = m.slots.filter(sl => Sim.fitness(s, sl.playerId).status !== 'fit').length;
      return { title: 'A legend runs training', text: `${s.settings.leagueId === 'CL' ? 'A Champions League' : 'A Premier League'} great spends a week at ${m.teamName}. ${hurt ? `${hurt} of your starters ${hurt === 1 ? 'is' : 'are'} injured or tired.` : 'The whole squad is fit.'} What should he work on?`,
        options: [{ key: 'drills', label: 'Finishing drills', desc: 'Sharper in front of goal and in every duel.' }, { key: 'recovery', label: 'Recovery week', desc: 'Ice baths, sleep coaching and his old physio.' }], safe: 'drills', ctx: {} };
    },
    apply(s, m, key) {
      const mods = s.season.mods[m.id];
      if (key === 'drills') { mods.all = (mods.all || 1) * 1.05; return `A legend ran finishing drills at ${m.teamName}: +5 % next block.`; }
      for (const sl of m.slots) {
        const f = s.season.fitness[sl.playerId];
        if (f) { if (f.status === 'injured') s.season.lostWeeks[sl.playerId] -= f.weeks; delete s.season.fitness[sl.playerId]; delete s.season.reserves[sl.playerId]; }
      }
      mods.noInjury = true;
      return `A legend ran a recovery week at ${m.teamName}: everyone fit, and no new injuries next block.`;
    },
  },
  superagent: {
    kind: 'sjelden',
    build(s, m) {
      const busy = new Set([...Bench.allPids(s), ...Object.values(s.season.reserves).filter(Boolean)]);
      const weak = m.slots.map((sl, idx) => ({ idx, type: sl.type, p: P(sl.playerId) })).sort((a, b) => a.p.rating - b.p.rating);
      for (const w of weak.slice(0, 4)) {
        const t = allLeaguePlayerIds(s).map(P).filter(q => !s.draft.drafted[q.id] && !busy.has(q.id) && q.positions[0] === SLOT_TYPES[w.type].accepts[0] && q.rating > w.p.rating).sort((a, b) => b.rating - a.rating || a.id.localeCompare(b.id))[0];
        if (!t) continue;
        return { title: 'The super-agent calls', text: `"I can get you ${t.name} (${t.rating}, ${DB.clubs[t.club].name}) for ${w.p.name}. Today only. Or I owe you a favour."`,
          options: [{ key: 'sign', label: `Sign ${shortName(t.name)}`, desc: `${t.name} replaces ${w.p.name} (${w.p.rating}) for the rest of the season.`, fx: `+${t.rating - w.p.rating} rating in that spot, for good` },
            { key: 'favour', label: 'Take the favour', desc: 'He gets your bench players in shape.', fx: 'Bench players +2 when they come in' }],
          safe: 'favour', ctx: { offers: [{ slotIdx: w.idx, type: w.type, out: w.p.id, in: t.id }] } };
      }
      return null;
    },
    apply(s, m, key, ctx) {
      if (key === 'sign') {
        const done = Winter.execute(s, m, ctx.offers, [0]);
        if (done.length) return `Super-agent: ${m.teamName} signed ${P(done[0].in).name} (${P(done[0].in).rating}) for ${P(done[0].out).name}.`;
      }
      if (s.season.bench[m.id]) s.season.bench[m.id].plus = (s.season.bench[m.id].plus || 0) + CONFIG.benchPlus;
      return `Super-agent: ${m.teamName} took the favour, bench players +2.`;
    },
  },
  genius: {
    kind: 'sjelden',
    build(s, m) {
      return { title: 'Tactical masterplan', text: `Your analyst has found the same weakness in every team you face next block. ${m.teamName} know exactly where to hurt them.`,
        options: [{ key: 'total', label: 'Total football', desc: 'Press high and pass through them.' }, { key: 'jugular', label: 'Go for the jugular', desc: 'Everything into attack.' }], safe: 'total', ctx: {} };
    },
    apply(s, m, key) {
      const mods = s.season.mods[m.id];
      if (key === 'total') { mods.att = (mods.att || 1) * 1.04; mods.def = (mods.def || 1) * 1.04; return `${m.teamName} play total football next block.`; }
      mods.att = (mods.att || 1) * 1.08;
      return `${m.teamName} go for the jugular next block.`;
    },
  },
  science: {
    kind: 'sjelden',
    build(s, m) {
      if ((s.season.lab || {})[m.id]) return null;
      return { title: 'Sports science lab', text: `A university offers ${m.teamName} a full sports science lab: sleep trackers, cryo chambers, the lot. Or they can lend you their analyst for a block.`,
        options: [{ key: 'lab', label: 'Build the lab', desc: 'Lasts for the rest of the season.', fx: 'Half the injury risk all season' },
          { key: 'analyst', label: 'Borrow the analyst', desc: 'Short-term, but sharp.', fx: '+4 % team next block' }], safe: 'lab', ctx: {} };
    },
    apply(s, m, key) {
      if (key === 'analyst') { const mods = s.season.mods[m.id]; mods.all = (mods.all || 1) * 1.04; return `${m.teamName} borrowed a top analyst (+4 % next block).`; }
      (s.season.lab || (s.season.lab = {}))[m.id] = true;
      return `${m.teamName} built a sports science lab: half the injury risk for the rest of the season.`;
    },
  },
  loan: {
    kind: 'sjelden',
    build(s, m) {
      const busy = new Set([...Bench.allPids(s), ...Object.values(s.season.reserves).filter(Boolean), ...Object.values(s.season.mods).map(x => x.prospect && x.prospect.pid)]);
      const weak = m.slots.map((sl, idx) => ({ idx, type: sl.type, p: P(sl.playerId) })).filter(x => Sim.fitness(s, x.p.id).status !== 'injured').sort((a, b) => a.p.rating - b.p.rating);
      for (const w of weak.slice(0, 4)) {
        const t = leagueClubIds(s).filter(cid => isTopClub(s, cid)).flatMap(cid => DB.clubs[cid].playerIds).map(P)
          .filter(q => !s.draft.drafted[q.id] && !busy.has(q.id) && q.positions[0] === SLOT_TYPES[w.type].accepts[0] && q.rating > w.p.rating)
          .sort((a, b) => b.rating - a.rating || a.id.localeCompare(b.id))[0];
        if (!t) continue;
        return { title: 'Loan from a giant', text: `${DB.clubs[t.club].name} want ${t.name} to get some games. He can play one block for ${m.teamName}.`,
          options: [{ key: 'loan', label: `Take ${shortName(t.name)} on loan`, desc: `${t.name} (${t.rating}) plays instead of ${w.p.name} (${w.p.rating}) next block.`, fx: `+${t.rating - w.p.rating} rating in that spot for one block` },
            { key: 'favour', label: 'Ask for a favour instead', desc: 'Their coaches lend you a set piece routine.', fx: '+3 % attack next block' }],
          safe: 'loan', swap: { in: t.id, out: w.p.id }, ctx: { slotIdx: w.idx, pid: t.id } };
      }
      return null;
    },
    apply(s, m, key, ctx) {
      const mods = s.season.mods[m.id];
      if (key === 'loan' && !s.draft.drafted[ctx.pid] && !mods.prospect) {
        mods.prospect = { slotIdx: ctx.slotIdx, pid: ctx.pid, rating: P(ctx.pid).rating, loan: true };
        return `${P(ctx.pid).name} joins ${m.teamName} on loan for one block, instead of ${P(m.slots[ctx.slotIdx].playerId).name}.`;
      }
      mods.att = (mods.att || 1) * 1.03; return `${m.teamName} learned a new set piece routine (+3 % attack).`;
    },
  },
  chest: {
    kind: 'sjelden',
    build(s, m) {
      const offer = shuffle(s, Object.keys(RELICS).filter(r => !m.relics.includes(r))).slice(0, 2);
      if (offer.length < 2) return null;
      const full = m.relics.length >= CONFIG.maxRelics;
      return { title: 'The old kit room', text: `Clearing out the kit room at ${m.teamName}, the staff found two old relics behind the washing machine.${full ? ` Taking one puts ${RELICS[m.relics[0]].name} away.` : ''}`,
        options: offer.map(r => ({ key: r, label: RELICS[r].name, desc: RELICS[r].build, fx: RELICS[r].fx })), safe: offer[0], ctx: {} };
    },
    apply(s, m, key) { return RELICS[key] ? `In the kit room: ${addRelic(s, m, key)}` : `${m.teamName} left the kit room as it was.`; },
  },
  // ---- Icon tier: give up the whole bench for a historic great who stays for the rest of the season ----
  icon: {
    kind: 'ikon',
    build(s, m) {
      const b = s.season.bench[m.id];
      if (!b || !b.pids.length) return null;
      const offers = [];
      for (const id of shuffle(s, modePids(s, 'ICN'))) {
        if (s.draft.drafted[id]) continue;
        const fits = m.slots.map((sl, idx) => ({ sl, idx })).filter(x => fitsSlot(P(id), x.sl.type) && P(x.sl.playerId).rating < P(id).rating && !offers.some(o => o.slotIdx === x.idx));
        if (!fits.length) continue;
        const t = fits.sort((a, c) => P(a.sl.playerId).rating - P(c.sl.playerId).rating)[0]; // the weakest starter he can replace
        offers.push({ slotIdx: t.idx, type: t.sl.type, out: t.sl.playerId, in: id });
        if (offers.length === 2) break;
      }
      if (!offers.length) return null;
      return { title: s.settings.leagueId === 'CL' ? 'A Champions League Icon is available' : 'An Icon is available', text: `A legend wants one last season, at ${m.teamName}. The price: your whole bench. The Icon stays for the rest of the season, lifts the whole team ${Math.round(CONFIG.iconMorale * 100)} % while he plays fit, and the player he replaces goes back to the pool.`,
        options: [...offers.map((o, i) => ({ key: String(i), label: `Sign ${P(o.in).name}`, desc: `Replaces ${P(o.out).name} (${P(o.out).rating}).`, fx: `${P(o.in).rating} rating. Team +${Math.round(CONFIG.iconMorale * 100)} % while he plays. Bench gone`, pid: o.in })),
          { key: 'keep', label: 'Keep my bench', desc: 'Your three bench players stay.', fx: 'No change' }],
        safe: 'keep', ctx: { offers } };
    },
    apply(s, m, key, ctx) {
      if (key === 'keep' || !ctx.offers[+key]) return `${m.teamName} kept their bench and let the Icon go.`;
      const done = Winter.execute(s, m, ctx.offers, [+key]);
      if (!done.length) return `${m.teamName} kept their bench.`;
      const reunion = iconBonus(m, P(done[0].in)) ? ` Reunited with his old clubs: +${CONFIG.iconLinkBonus} rating.` : '';
      const b = s.season.bench[m.id];
      b.pids = []; b.icon = done[0].in;
      return `${m.teamName} gave up their bench for ${P(done[0].in).name} (${P(done[0].in).rating}). ${P(done[0].out).name} leaves.${reunion}`;
    },
  },
  // ---- Duel: dealt by Duel.card, never at random ----
  duel: {
    kind: 'duell', special: true,
    build: () => null,
    apply(s, m, key, ctx) {
      const opp = managerById(s, ctx.opp);
      if (ctx.step === 'offer') {
        if (key !== 'challenge') return `${m.teamName} play ${opp.teamName} as a normal match.`;
        if (opp.isBot) return Duel.start(s, ctx.pair);
        s.dilemma.duelQ.unshift({ ...ctx.pair, reply: true, from: m.id, to: opp.id });
        return `${m.teamName} challenged ${opp.teamName} to a duel.`;
      }
      if (key === 'accept') return Duel.start(s, ctx.pair);
      const mods = s.season.mods[opp.id] || (s.season.mods[opp.id] = {});
      mods.duel = (mods.duel || 1) * CONFIG.duelDeclineBonus;
      return `${m.teamName} turned the duel down. ${opp.teamName} get +${Math.round((CONFIG.duelDeclineBonus - 1) * 100)} % next block.`;
    },
  },
};

/* Duels: manager pairs that meet in the next block get a duel card (humans) or decide by chance (two bots).
   The match is played as normal; the winner gets CONFIG.duelPrize for the block after. A draw gives nothing. */
const Duel = {
  pairs(s) {
    const next = s.season.chunkIdx + 1;
    if (next >= modeOf(s).chunks.length - 1) return [];
    const [a, b] = Sim.chunkBounds(s)[next], out = [];
    for (let w = a; w < b; w++) for (const [h, aw] of s.season.schedule[w]) {
      if (!isClub(h) && !isClub(aw) && !out.some(p => [p.a, p.b].includes(h) || [p.a, p.b].includes(aw))) out.push({ a: h, b: aw, week: w }); // max one duel per manager per block
    }
    return out;
  },
  label: (s, p) => `${teamName(s, p.a)} v ${teamName(s, p.b)} in week ${p.week + 1}`,
  start(s, p) {
    if (!s.season.duels.some(d => d.week === p.week && d.a === p.a)) s.season.duels.push({ a: p.a, b: p.b, week: p.week, winner: undefined });
    return `Duel on: ${Duel.label(s, p)}. The winner spins the prize wheel.`;
  },
  // Turn one queue entry into a card for a human, or settle it right away for bots. Returns null when no card is needed.
  card(s, e) {
    const A = managerById(s, e.a), B = managerById(s, e.b), prize = 'a spin on the prize wheel';
    const base = { id: 'duel', kind: 'duell', seconds: eventSeconds(s, false) };
    if (e.reply) {
      const me = managerById(s, e.to), from = managerById(s, e.from), pair = { a: e.a, b: e.b, week: e.week };
      return { ...base, managerId: me.id, title: `${from.teamName} want a duel`, text: `${from.name} has challenged you for week ${e.week + 1}. The winner gets ${prize} (Common to Icon). A draw: nothing.`,
        options: [{ key: 'accept', label: 'Accept the duel', desc: 'Win the match, win the prize.', fx: 'Win: prize spin, Common to Icon' },
          { key: 'decline', label: 'Chicken out', desc: `${from.name} gets a small boost for free.`, fx: `${from.teamName} +${Math.round((CONFIG.duelDeclineBonus - 1) * 100)} % next block` }],
        safe: 'accept', ctx: { step: 'reply', pair, opp: from.id } };
    }
    const hs = [A, B].filter(m => !m.isBot);
    if (!hs.length) {
      if (rand(s) < CONFIG.botDuelChance) s.season.log.push({ week: s.season.week, type: 'duel', mids: [A.id, B.id], text: Duel.start(s, e) });
      return null;
    }
    const me = hs[0], opp = me === A ? B : A;
    return { ...base, managerId: me.id, title: `Duel ${opp.teamName}?`, text: `You meet ${opp.teamName} in week ${e.week + 1}. Challenge ${opp.name} to a duel: the winner gets ${prize} (Common to Icon). A draw: nothing.`,
      options: [{ key: 'challenge', label: 'Challenge', desc: opp.isBot ? `${opp.name} always accepts.` : `${opp.name} can accept or chicken out.`, fx: 'Win: prize spin, Common to Icon' },
        { key: 'pass', label: 'Not this time', desc: 'Just a normal match.', fx: 'No change' }],
      safe: 'pass', ctx: { step: 'offer', pair: { a: e.a, b: e.b, week: e.week }, opp: opp.id } };
  },
  // After each week: decide duels played that week and bank the prize for the next CONTINUE.
  settle(s, week) {
    for (const d of s.season.duels.filter(x => x.week === week && x.winner === undefined)) {
      const r = s.season.results.find(x => x.week === week && x.home === d.a && x.away === d.b);
      if (!r) continue;
      d.winner = r.hg > r.ag ? d.a : r.ag > r.hg ? d.b : null;
      if (d.winner) s.season.duelPrize[d.winner] = d.winner === d.a ? d.b : d.a; // winner → loser
      s.season.log.push({ week, type: 'duel', mids: [d.a, d.b], text: d.winner ? `Duel won: ${teamName(s, d.winner)} beat ${teamName(s, d.winner === d.a ? d.b : d.a)} ${Math.max(r.hg, r.ag)}–${Math.min(r.hg, r.ag)} and spin the prize wheel.` : `Duel drawn: ${teamName(s, d.a)} ${r.hg}–${r.ag} ${teamName(s, d.b)}. No prize.` });
    }
  },
};

/* Duel prizes (Fredrik, 13 Dec): the winner spins a rarity wheel (Common, Uncommon, Rare, Icon) and gets a
   prize from that tier. Applied when the next block's mods are set up (CONTINUE). */
const DUEL_PRIZES = {
  buzz:     { tier: 'common', label: 'Duel buzz', fx: '+3 % team next block', apply: (s, m) => { s.season.mods[m.id].duel = 1.03; } },
  icebath:  { tier: 'common', label: 'Ice bath', fx: 'Injured and tired players fit now', apply: (s, m) => healAll(s, m) },
  extrasub: { tier: 'uncommon', label: 'Sharp bench', fx: 'Bench players +2 when they come in', apply: (s, m) => { if (s.season.bench[m.id]) s.season.bench[m.id].plus = (s.season.bench[m.id].plus || 0) + CONFIG.benchPlus; } },
  fired:    { tier: 'uncommon', label: 'Fired up', fx: '+5 % team next block', apply: (s, m) => { s.season.mods[m.id].duel = 1.05; } },
  bragging: { tier: 'rare', label: 'Bragging rights', fx: '+7 % team next block', apply: (s, m) => { s.season.mods[m.id].duel = 1.07; } },
  shelf:    { tier: 'rare', label: 'Trophy shelf', fx: 'A random relic', ok: (s, m) => Object.keys(RELICS).some(r => !m.relics.includes(r)),
              apply: (s, m) => addRelic(s, m, pickOne(s, Object.keys(RELICS).filter(r => !m.relics.includes(r)))) },
  sore:     { tier: 'rare', label: 'Sore loser', fx: 'Your rival −4 % next block', apply: (s, m, loser) => { const md = s.season.mods[loser]; if (md) md.duel = (md.duel || 1) * 0.96; } },
  legend:   { tier: 'icon', label: "Legend's visit", fx: 'An Icon plays one block in your weakest spot', ok: (s, m) => !!legendFor(s, m),
              apply: (s, m) => { const l = legendFor(s, m); if (l) s.season.mods[m.id].prospect = { slotIdx: l.slotIdx, pid: l.pid, rating: P(l.pid).rating, legend: true }; } },
  golden:   { tier: 'icon', label: 'Golden duel', fx: '+3 % team for the rest of the season', apply: (s, m) => { (s.season.golden || (s.season.golden = {}))[m.id] = true; s.season.mods[m.id].golden = 1.03; } },
};
const DUEL_TIER_LABEL = { common: 'Common', uncommon: 'Uncommon', rare: 'Rare', icon: 'Icon' };
function healAll(s, m) {
  for (const sl of m.slots) {
    const f = s.season.fitness[sl.playerId];
    if (f) { if (f.status === 'injured') s.season.lostWeeks[sl.playerId] -= f.weeks; delete s.season.fitness[sl.playerId]; delete s.season.reserves[sl.playerId]; }
  }
}
// Best free Icon who naturally fits the manager's weakest fitting slot, for one block.
function legendFor(s, m) {
  const busy = new Set(Object.values(s.season.mods).map(x => x.prospect && x.prospect.pid));
  const weak = m.slots.map((sl, idx) => ({ idx, type: sl.type, p: P(sl.playerId) })).sort((a, b) => a.p.rating - b.p.rating);
  for (const w of weak) {
    const ic = modePids(s, 'ICN').filter(id => !s.draft.drafted[id] && !busy.has(id) && P(id).positions[0] === SLOT_TYPES[w.type].accepts[0]).sort((a, b) => P(b).rating - P(a).rating)[0];
    if (ic) return { slotIdx: w.idx, pid: ic };
  }
  return null;
}
function drawDuelPrize(s, m) {
  const tier = weightedPick(s, Object.keys(CONFIG.duelTiers), t => CONFIG.duelTiers[t]);
  const keys = Object.keys(DUEL_PRIZES).filter(k => DUEL_PRIZES[k].tier === tier && (!DUEL_PRIZES[k].ok || DUEL_PRIZES[k].ok(s, m)));
  return { tier, key: keys.length ? pickOne(s, keys) : 'buzz' };
}

/* Penalty shootout (Fredrik, 14 Dec). Five kicks each, then sudden death. A human side aims its own kicks and
   picks the keeper's dive on the other side's kicks; bots and clubs choose with the seeded RNG. Shootouts with no
   human are played the same way in one go. Every taker gets Left / Centre / Right; takers rated
   CONFIG.pens.eliteRating+ (or Icons / Cult Heroes) also get the top corners and the chip. */
const PEN_AIMS = ['L', 'C', 'R'], PEN_ELITE = ['TL', 'chip', 'TR'], PEN_DIVES = ['L', 'C', 'R'];
const PEN_COL = { L: 'L', C: 'C', R: 'R', TL: 'L', TR: 'R', chip: 'C' };
// Keepers with a real-world name for stopping penalties: shootout heroics for club or country.
const SPOT_STOPPERS = new Set(['HRO-tim-krul', 'CHE-emiliano-martinez', 'POR-diogo-costa', 'EVE-jordan-pickford', 'BAR-dominik-livakovic',
  'CLB-yann-sommer', 'MCI-gianluigi-donnarumma', 'RMA-andriy-lunin', 'HRO-kasper-schmeichel', 'HRO-jerzy-dudek', 'ICN-iker-casillas', 'ARS-kepa-arrizabalaga']);
const Shootout = {
  isHuman: (s, id) => !isClub(id) && !managerById(s, id).isBot,
  lineup: (s, id) => (isClub(id) ? clubLineup(id.slice(2)) : Sim.lineup(s, managerById(s, id))).filter(x => x.pid),
  // Penalty rating: own rating, or what a stand-in plays at; keepers taking a kick count 15 lower.
  rating: x => Math.round(x.reserveFor ? x.eff : P(x.pid).rating) - (x.type === 'GK' ? 15 : 0),
  elite: (s, pid, r) => r >= CONFIG.pens.eliteRating || ['ICN', 'HRO'].includes(P(pid).club),
  create(s, a, b, ctx) {
    const side = id => { const lu = Shootout.lineup(s, id), gk = lu.find(x => x.type === 'GK') || lu[0];
      return { takers: [...lu.filter(x => x !== gk).sort((x, y) => Shootout.rating(y) - Shootout.rating(x)), gk].map(x => ({ pid: x.pid, r: Shootout.rating(x) })), gk: { pid: gk.pid, r: Shootout.rating({ ...gk, type: '' }) } }; };
    const first = rand(s) < 0.5 ? a : b;
    return { ...ctx, a, b, order: [first, first === a ? b : a], sides: { [a]: side(a), [b]: side(b) }, kicks: [], aim: null, winner: null };
  },
  // Who kicks next, who keeps, and which aims the taker has.
  next(s, sh) {
    const n = sh.kicks.length, by = sh.order[n % 2], vs = sh.order[1 - n % 2], T = sh.sides[by].takers, t = T[Math.floor(n / 2) % T.length];
    return { n, by, vs, taker: t, gk: sh.sides[vs].gk, aims: Shootout.elite(s, t.pid, t.r) ? [...PEN_AIMS, ...PEN_ELITE] : PEN_AIMS };
  },
  goals: (sh, id) => sh.kicks.filter(k => k.by === id && k.res === 'goal').length,
  // Chance the kick goes in for an aim and a dive.
  chance(s, taker, gk, aim, dive) {
    const C = CONFIG.pens, base = C.aim[aim], spec = SPOT_STOPPERS.has(gk.pid), clamp = (v, lo, hi) => Math.max(lo, Math.min(hi, v));
    const miss = clamp(base.miss * clamp(1 + (82 - taker.r) / 12, 0.5, 2.2) + (spec ? C.spec.pressure : 0), 0, 0.5);
    const col = PEN_COL[aim], high = aim === 'TL' || aim === 'TR';
    let save = dive === col ? base.save : aim === 'chip' ? 0 : col === 'C' ? C.legs : dive === 'C' && !high ? C.reach : 0;
    if (spec) save = dive === col ? save * C.spec.save + (high ? C.spec.reach : 0) : save + (save ? C.spec.reach / 2 : 0);
    save *= clamp(1 + (gk.r - 80) / 40, 0.75, 1.25) * clamp(1 - (taker.r - 80) / 80, 0.85, 1.1);
    return { miss, save: clamp(save, 0, 0.95), goal: (1 - miss) * (1 - clamp(save, 0, 0.95)) };
  },
  aiAim: (s, aims) => weightedPick(s, aims, a => ({ L: 3, C: 1.2, R: 3, TL: 1.2, TR: 1.2, chip: 0.3 })[a]),
  aiDive: s => weightedPick(s, PEN_DIVES, d => (d === 'C' ? 1.5 : 4)),
  kick(s, sh, aim, dive) {
    const k = Shootout.next(s, sh), c = Shootout.chance(s, k.taker, k.gk, aim, dive), u = rand(s);
    const res = u < c.miss ? 'miss' : u < c.miss + (1 - c.miss) * c.save ? 'save' : 'goal';
    sh.kicks.push({ by: k.by, pid: k.taker.pid, gk: k.gk.pid, aim, dive, res });
    sh.aim = null;
    const [x, y] = sh.order, tx = sh.kicks.filter(q => q.by === x).length, ty = sh.kicks.filter(q => q.by === y).length, gx = Shootout.goals(sh, x), gy = Shootout.goals(sh, y);
    const over = tx <= 5 && ty <= 5 ? gx + 5 - tx < gy || gy + 5 - ty < gx || (tx === 5 && ty === 5 && gx !== gy) : tx === ty && gx !== gy;
    if (over) sh.winner = gx > gy ? x : y;
  },
  // Whole shootout with no human in it.
  auto(s, sh) { while (!sh.winner) { const k = Shootout.next(s, sh); Shootout.kick(s, sh, Shootout.aiAim(s, k.aims), Shootout.aiDive(s)); } return sh; },
  score: (sh, id) => `${Shootout.goals(sh, id)}–${Shootout.goals(sh, id === sh.a ? sh.b : sh.a)}`,
  current: s => (s.season && s.season.shoots && s.season.shoots[0]) || null,
  // A human side's input for the coming kick: the taker's aim, or the keeper's dive. The other side is the RNG.
  aim(s, zone) {
    const sh = Shootout.current(s); if (!sh || sh.winner || sh.aim) return;
    const k = Shootout.next(s, sh); if (!Shootout.isHuman(s, k.by) || !k.aims.includes(zone)) return;
    if (Shootout.isHuman(s, k.vs)) sh.aim = zone; // both human: the aim stays hidden until the keeper has dived
    else Shootout.kick(s, sh, zone, Shootout.aiDive(s));
  },
  dive(s, zone) {
    const sh = Shootout.current(s); if (!sh || sh.winner || !PEN_DIVES.includes(zone)) return;
    const k = Shootout.next(s, sh); if (!Shootout.isHuman(s, k.vs)) return;
    if (Shootout.isHuman(s, k.by)) { if (sh.aim) Shootout.kick(s, sh, sh.aim, zone); }
    else Shootout.kick(s, sh, Shootout.aiAim(s, k.aims), zone);
  },
  // Done: the winner goes into the tie, and the cup round / CL round goes on once the last shootout is over.
  finish(s) {
    const sh = Shootout.current(s); if (!sh || !sh.winner) return;
    s.season.shoots.shift();
    const so = Shootout.line(s, sh), out = sh.kicks.filter(k => k.res !== 'goal').map(k => `${shortName(P(k.pid).name)} (${k.res === 'save' ? `saved by ${shortName(P(k.gk).name)}` : 'missed'})`);
    s.season.log.push({ week: s.season.week, type: 'cup', mids: [sh.a, sh.b].filter(id => !isClub(id)), text: `Shootout, ${teamName(s, sh.a)} v ${teamName(s, sh.b)}: ${teamName(s, sh.winner)} win ${Shootout.score(sh, sh.winner)}.${out.length ? ` Not scored: ${out.join(', ')}.` : ''}` });
    if (sh.ctx === 'cup') {
      const cn = s.dilemma.cupNight, t = cn.ties[sh.tie];
      t.winner = t.pens = sh.winner; t.so = so;
      if (!s.season.shoots.length) s.dilemma.cupNight = Cup.settle(s, cn);
    } else {
      const t = s.season.ko.rounds[sh.round].ties[sh.tie];
      t.winner = sh.winner; t.so = so;
      if (!s.season.shoots.length) CL.advance(s);
    }
  },
  // A short line for logs: "4–3 on penalties (Krul saved 2)".
  line(s, sh) {
    const saves = {}; sh.kicks.filter(k => k.res === 'save').forEach(k => (saves[k.gk] = (saves[k.gk] || 0) + 1));
    const hero = Object.entries(saves).sort((x, y) => y[1] - x[1])[0];
    return `${Shootout.score(sh, sh.winner)} on penalties${hero && hero[1] >= 2 ? ` (${shortName(P(hero[0]).name)} saved ${hero[1]})` : ''}`;
  },
};

/* Cup: 16-team knockout played in the pauses. Matches use the match engine strength but never touch the table.
   Before each round a manager is in, every human picks a plan (CONFIG.cupPlans); bots play Normal.
   Every cup win by a manager spins a prize that lasts the next block. */
const CUP_ROUNDS = ['Round of 16', 'Quarter-final', 'Semi-final', 'Final'];
const CUP_PRIZES = {
  // tier: same rarity ladder as the other wheels (Fredrik, 13 Dec); bad prizes show as Setback.
  boost: { good: true, tier: 'common', label: 'Cup buzz', fx: '+3 % team next block' },
  swap: { good: true, tier: 'uncommon', label: 'Sharp bench', fx: 'Bench players +2 when they come in' },
  heal: { good: true, tier: 'uncommon', label: 'Ice bath', fx: 'Injured and tired players fit now' },
  magic: { good: true, tier: 'rare', label: 'Cup magic', fx: '+6 % team next block' },
  shelf: { good: true, tier: 'rare', label: 'Trophy shelf', fx: 'A random relic' },
  legend: { good: true, tier: 'icon', label: "Legend's visit", fx: 'An Icon plays one block in your weakest spot' },
};
const Cup = {
  create(s) {
    const clubs = Object.keys(s.season.table).filter(isClub).sort((a, b) => clubStrength(b.slice(2)) - clubStrength(a.slice(2)) || a.localeCompare(b));
    const teams = [...s.managers.map(m => m.id), ...clubs].slice(0, 16);
    return { alive: shuffle(s, teams), rounds: [], winner: null };
  },
  roundIdx: s => CONFIG.cupAfter.indexOf(s.season.chunkIdx),
  strength(s, id, plans = {}) {
    const lu = isClub(id) ? clubLineup(id.slice(2)) : Sim.lineup(s, managerById(s, id));
    const p = Sim.power(lu, s.season.mods[id]);
    let f = (CONFIG.cupPlans[plans[id]] || CONFIG.cupPlans.norm).cup;
    if (isClub(id) && isTopClub(s, id.slice(2))) f *= topClubFactor(s.managers.filter(x => !x.isBot).length);
    p.atk *= f; p.ctl *= f; p.dfn *= f;
    return p;
  },
  // This round's ties (a = home), known before kick-off.
  pairs: s => { const al = s.season.cup.alive, out = []; for (let i = 0; i + 1 < al.length; i += 2) out.push([al[i], al[i + 1]]); return out; },
  // Chance that id goes through with a given plan (draw = penalties, 50/50). Opponent plays Normal.
  winChance(s, id, plan) {
    const pr = Cup.pairs(s).find(x => x.includes(id)); if (!pr) return 0;
    const home = pr[0] === id, opp = home ? pr[1] : pr[0];
    const me = Cup.strength(s, id, { [id]: plan }), them = Cup.strength(s, opp);
    const lm = Sim.expectedGoals(me, them, home), lo = Sim.expectedGoals(them, me, !home);
    const pmf = l => { const a = [Math.exp(-l)]; for (let k = 1; k <= 10; k++) a.push(a[k - 1] * l / k); return a; };
    const A = pmf(lm), B = pmf(lo); let w = 0, d = 0;
    for (let i = 0; i <= 10; i++) for (let j = 0; j <= 10; j++) { if (i > j) w += A[i] * B[j]; else if (i === j) d += A[i] * B[j]; }
    return Math.round((w + d / 2) * 100);
  },
  // Humans who play a tie this round and still owe a plan.
  needsPlan: s => { const r = Cup.roundIdx(s), cup = s.season.cup; if (!cup || r < 0 || cup.rounds.length !== r || cup.alive.length < 2) return [];
    const inTie = new Set(Cup.pairs(s).flat()); return s.managers.filter(m => !m.isBot && inTie.has(m.id)).map(m => m.id); },
  match(s, a, b, plans = {}) {
    const pa = Cup.strength(s, a, plans), pb = Cup.strength(s, b, plans);
    const hg = poisson(s, Sim.expectedGoals(pa, pb, true)), ag = poisson(s, Sim.expectedGoals(pb, pa, false));
    if (hg !== ag) return { a, b, hg, ag, pens: null, winner: hg > ag ? a : b };
    // Level: penalties. A human side plays them on the shootout screen, otherwise they are kicked here.
    const sh = Shootout.create(s, a, b, { ctx: 'cup' });
    if (Shootout.isHuman(s, a) || Shootout.isHuman(s, b)) return { a, b, hg, ag, pens: null, winner: null, sh };
    Shootout.auto(s, sh);
    return { a, b, hg, ag, pens: sh.winner, winner: sh.winner, so: Shootout.line(s, sh) };
  },
  // One prize spin for a manager who won a tie. Swap/heal fall back to a buzz when they would do nothing.
  prize(s, m, plan) {
    const odds = (CONFIG.cupPlans[plan] || {}).tiers || CONFIG.cupTiers;
    const tier = weightedPick(s, Object.keys(odds), t => odds[t]);
    let key = pickOne(s, Object.keys(CUP_PRIZES).filter(k => CUP_PRIZES[k].tier === tier));
    const hurt = m.slots.some(sl => Sim.fitness(s, sl.playerId).status !== 'fit');
    if ((key === 'swap' && !s.season.bench[m.id].pids.length) || (key === 'heal' && !hurt)) key = 'boost';
    const freeRelics = Object.keys(RELICS).filter(r => !m.relics.includes(r));
    if (key === 'shelf' && !freeRelics.length) key = 'magic';
    const mods = s.season.mods[m.id], leg = key === 'legend' && !mods.prospect && legendFor(s, m);
    if (key === 'legend' && !leg) key = 'magic';
    if (key === 'shelf') addRelic(s, m, pickOne(s, freeRelics));
    if (leg) mods.prospect = { slotIdx: leg.slotIdx, pid: leg.pid, rating: P(leg.pid).rating, legend: true };
    if (key === 'boost') mods.cup = (mods.cup || 1) * 1.03;
    if (key === 'magic') mods.cup = (mods.cup || 1) * 1.06;
    if (key === 'swap') s.season.bench[m.id].plus = (s.season.bench[m.id].plus || 0) + CONFIG.benchPlus;
    if (key === 'heal') for (const sl of m.slots) { const f = s.season.fitness[sl.playerId]; if (f) { if (f.status === 'injured') s.season.lostWeeks[sl.playerId] -= f.weeks; delete s.season.fitness[sl.playerId]; delete s.season.reserves[sl.playerId]; } }
    return key;
  },
  // No human left in the cup (Fredrik, 14 Dec): the round is played and logged, but no cup night screen.
  quietRound(s) {
    const cn = Cup.playRound(s), hum = new Set(s.managers.filter(m => !m.isBot).map(m => m.id));
    return cn && cn.ties.some(t => hum.has(t.a) || hum.has(t.b)) ? cn : null;
  },
  // Called from CONTINUE after the block's mods are reset, so prizes land on the coming block.
  playRound(s, plans = {}) {
    const cup = s.season.cup, r = Cup.roundIdx(s);
    if (!cup || r < 0 || cup.rounds.length !== r || cup.alive.length < 2) return null;
    const ties = [], prizes = {};
    // Plan costs land whatever the result: rest = fresher league block, all in = 2 tired starters.
    for (const [mid, pl] of Object.entries(plans)) {
      const c = CONFIG.cupPlans[pl] || {}, m = managerById(s, mid);
      if (c.league) s.season.mods[mid].cup = (s.season.mods[mid].cup || 1) * c.league;
      if (c.tired) tireRandom(s, m, c.tired);
      if (pl !== 'norm') s.season.log.push({ week: s.season.week, type: 'cup', mids: [mid], text: `${CUP_ROUNDS[r]}: ${teamName(s, mid)} ${pl === 'all' ? 'go all in (2 starters tired next block)' : 'rest the stars (+2 % in the league next block)'}.` });
    }
    for (const [a, b] of Cup.pairs(s)) ties.push(Cup.match(s, a, b, plans));
    // Human shootouts are played first; Cup.settle runs when the last one is done (Shootout.finish).
    ties.forEach((t, i) => { if (t.sh) { (s.season.shoots ||= []).push({ ...t.sh, tie: i, week: s.season.week }); delete t.sh; } });
    const cn = { round: r, ties, prizes, plans };
    return (s.season.shoots || []).length ? { ...cn, wait: true } : Cup.settle(s, cn);
  },
  settle(s, cn) {
    const cup = s.season.cup, r = cn.round, { ties, prizes, plans } = cn;
    cup.alive = ties.map(t => t.winner);
    cup.rounds.push(ties);
    const week = s.season.week;
    for (const t of ties) {
      const loser = t.winner === t.a ? t.b : t.a, score = `${t.hg}–${t.ag}${t.pens ? `, ${t.so}` : ''}`;
      if (!isClub(t.winner)) { const k = Cup.prize(s, managerById(s, t.winner), plans[t.winner]); prizes[t.winner] = k;
        s.season.log.push({ week, type: 'cup', mids: [t.winner], text: `${CUP_ROUNDS[r]}: ${teamName(s, t.winner)} beat ${teamName(s, loser)} ${score}. Prize: ${CUP_PRIZES[k].label} (${CUP_PRIZES[k].fx}).` }); }
      else if (!isClub(loser)) s.season.log.push({ week, type: 'cup', mids: [loser], text: `${CUP_ROUNDS[r]}: ${teamName(s, loser)} knocked out by ${teamName(s, t.winner)} ${score}.` });
    }
    if (cup.alive.length === 1) {
      cup.winner = cup.alive[0];
      if (!isClub(cup.winner)) { const md = s.season.mods[cup.winner]; md.cup = (md.cup || 1) * CONFIG.cupWinnerBoost; }
      s.season.log.push({ week, type: 'cup', mids: isClub(cup.winner) ? [] : [cup.winner], text: `${teamName(s, cup.winner)} win the cup!${isClub(cup.winner) ? '' : ` +${Math.round((CONFIG.cupWinnerBoost - 1) * 100)} % for the last block.`}` });
    }
    return { round: r, ties, prizes, plans: cn.plans };
  },
};

/* Champions League (Fredrik, 13 Dec: the real format). League phase: 36 teams in 4 pots of 9 by strength,
   2 opponents from every pot (1 home, 1 away). Knockouts seeded by league position: 9–24 play-off, 1–8 meet
   the play-off winners in the Round of 16, then a fixed bracket. Two legs, the better seed at home in the 2nd;
   level on aggregate = penalties. The final is one match. */
const CL = {
  KO: ['Play-off', 'Round of 16', 'Quarter-finals', 'Semi-finals', 'Final'],
  // Paper strength for the pots, taken before the season exists (drafted XI as picked, everyone fit).
  power(s, id) {
    const xi = id => managerById(s, id).slots.map(sl => { const p = P(sl.playerId); return { type: sl.type, line: SLOT_TYPES[sl.type].line, pid: p.id, name: p.name, eff: p.rating * posFactor(p, sl.type) }; });
    const p = Sim.power(isClub(id) ? clubLineup(id.slice(2)) : xi(id)); return (p.atk + p.ctl + p.dfn) / 3;
  },
  draw(s, teams) {
    const ranked = teams.slice().sort((a, b) => CL.power(s, b) - CL.power(s, a) || a.localeCompare(b));
    for (let t = 0; t < 200; t++) { const r = CL.tryDraw(s, ranked); if (r) return r; }
    throw new Error('CL draw failed');
  },
  tryDraw(s, ranked) {
    const pots = [0, 1, 2, 3].map(i => shuffle(s, ranked.slice(i * 9, i * 9 + 9))), games = [];
    for (let i = 0; i < 4; i++) for (let j = i; j < 4; j++) {
      const A = pots[i], B = pots[j];
      if (i === j) for (let k = 0; k < 9; k++) games.push([A[k], A[(k + 1) % 9]]); // a ring: one home, one away inside the pot
      else { const o = randInt(s, 1, 8); for (let k = 0; k < 9; k++) games.push([A[k], B[k]], [B[(k + o) % 9], A[k]]); }
    }
    // 8 matchdays = 8 rounds where everyone plays once. Ejection chain: give a game a day that is free for one
    // team; if the other team already plays that day, that game is bumped and placed next.
    const at = {}, day = new Map(), queue = shuffle(s, games);
    ranked.forEach(id => (at[id] = {}));
    for (let step = 0; queue.length && step < 20000; step++) {
      const g = queue.pop(), [u, v] = rand(s) < 0.5 ? g : [g[1], g[0]];
      const freeU = [0, 1, 2, 3, 4, 5, 6, 7].filter(d => !at[u][d]), both = freeU.filter(d => !at[v][d]);
      const d = pickOne(s, both.length ? both : freeU), clash = at[v][d];
      if (clash) { delete at[clash[0]][d]; delete at[clash[1]][d]; day.delete(clash); queue.push(clash); }
      at[u][d] = g; at[v][d] = g; day.set(g, d);
    }
    if (queue.length) return null;
    return { pots: Object.fromEntries(pots.flatMap((p, i) => p.map(id => [id, i]))), schedule: [0, 1, 2, 3, 4, 5, 6, 7].map(d => games.filter(g => day.get(g) === d)) };
  },
  // When a block ends: settle the knockout round just played, then put the next round in the schedule.
  afterBlock(s) {
    const se = s.season, ko = se.ko, r = se.chunkIdx - 2; // knockout round just played (−1 = league phase done)
    if (r < -1) return; // first half of the league phase
    if (r >= 0) {
      const round = ko.rounds[r];
      round.ties.forEach((t, i) => {
        const gl = id => se.results.filter(x => round.weeks.includes(x.week) && [x.home, x.away].includes(t.a) && [x.home, x.away].includes(t.b)).reduce((n, x) => n + (x.home === id ? x.hg : x.ag), 0);
        t.agg = [gl(t.a), gl(t.b)];
        t.pens = t.agg[0] === t.agg[1];
        if (!t.pens) { t.winner = t.agg[0] > t.agg[1] ? t.a : t.b; return; }
        // Level on aggregate: penalties. With a human in the tie they wait for the shootout screen (Shootout.finish).
        const sh = Shootout.create(s, t.a, t.b, { ctx: 'cl', round: r, tie: i, week: round.weeks[round.weeks.length - 1] });
        if (Shootout.isHuman(s, t.a) || Shootout.isHuman(s, t.b)) { t.winner = null; (se.shoots ||= []).push(sh); }
        else { Shootout.auto(s, sh); t.winner = sh.winner; t.so = Shootout.line(s, sh); }
      });
      if ((se.shoots || []).length) return;
    }
    CL.advance(s);
  },
  // Log the round just settled and put the next round in the schedule (after any human shootouts).
  advance(s) {
    const se = s.season, ko = se.ko, r = se.chunkIdx - 2;
    const week = se.week - 1, log = (mids, text) => s.season.log.push({ week, type: 'cup', mids, text });
    if (r >= 0) {
      const round = ko.rounds[r];
      for (const t of round.ties) {
        const loser = t.winner === t.a ? t.b : t.a, sc = `${Math.max(...t.agg)}–${Math.min(...t.agg)}${round.weeks.length > 1 ? ' on aggregate' : ''}${t.pens ? `, ${t.so}` : ''}`;
        if (!isClub(loser)) ko.out[loser] = round.name;
        if (!isClub(t.winner) || !isClub(loser)) log([t.winner, loser].filter(id => !isClub(id)), `${round.name}: ${teamName(s, t.winner)} beat ${teamName(s, loser)} ${sc}.`);
      }
      if (r === CL.KO.length - 1) { ko.winner = round.ties[0].winner; log(isClub(ko.winner) ? [] : [ko.winner], `${teamName(s, ko.winner)} win the Champions League!`); return; }
    }
    const next = r + 1, T = Sim.sortedTable(s).map(t => t.id), prev = ko.rounds[r];
    let ties;
    if (next === 0) {
      ko.seeds = Object.fromEntries(T.map((id, i) => [id, i + 1]));
      T.forEach((id, i) => { if (isClub(id)) return; const msg = i < 8 ? 'go straight to the Round of 16' : i < 24 ? 'go into the play-off' : 'are out'; if (i >= 24) ko.out[id] = 'League phase'; log([id], `League phase: ${teamName(s, id)} finish ${ordinal(i + 1)} and ${msg}.`); });
      ties = Array.from({ length: 8 }, (_, i) => ({ a: T[8 + i], b: T[23 - i] }));
    } else if (next === 1) ties = [0, 7, 3, 4, 1, 6, 2, 5].map(i => ({ a: T[i], b: prev.ties[7 - i].winner })); // bracket order
    else ties = Array.from({ length: prev.ties.length / 2 }, (_, i) => { const x = prev.ties[2 * i].winner, y = prev.ties[2 * i + 1].winner; return ko.seeds[x] < ko.seeds[y] ? { a: x, b: y } : { a: y, b: x }; });
    const [w0] = Sim.chunkBounds(s)[se.chunkIdx + 1], final = next === CL.KO.length - 1;
    if (final) se.schedule[w0] = ties.map(t => [t.a, t.b]);
    else { se.schedule[w0] = ties.map(t => [t.b, t.a]); se.schedule[w0 + 1] = ties.map(t => [t.a, t.b]); }
    ko.rounds.push({ name: CL.KO[next], ties, weeks: final ? [w0] : [w0, w0 + 1] });
  },
  allOut: s => !!s.season.ko && s.managers.filter(m => !m.isBot).every(m => s.season.ko.out[m.id]),
  // How far a team got: 'Winners', the round it went out in, or the round it is still in.
  stage(s, id) { const ko = s.season.ko, d = CL.depth(s, id); if (d === 10) return 'Winners'; if (ko.out[id]) return `Out in the ${ko.out[id] === 'League phase' ? 'league phase' : ko.out[id]}`; return d ? (d === 5 && ko.winner ? 'Runners-up' : CL.KO[d - 1]) : 'League phase'; },
  // Short form for tight spots (final screen): how far the team got.
  short(s, id) { const d = CL.depth(s, id); return d === 10 ? 'Won' : ['Out', 'PO', 'R16', 'QF', 'SF', s.season.ko.winner ? '2nd' : 'Final'][d]; },
  // Sort key for 'how far': winners first, then the last round reached, then league position.
  depth(s, id) { const ko = s.season.ko; if (ko.winner === id) return 10; let d = 0; ko.rounds.forEach((r, i) => { if (r.ties.some(t => t.a === id || t.b === id)) d = i + 1; }); return ko.seeds[id] <= 8 ? Math.max(d, 2) : d; }, // top 8 skip the play-off
};

/* Winter window: offers are built from seeded RNG; free = undrafted, not on a bench, not covering an injury, not offered to this manager already. */
const Winter = {
  offers(s, m) {
    const busy = new Set([...Bench.allPids(s), ...Object.values(s.season.reserves).filter(Boolean)]);
    const slots = shuffle(s, m.slots.map((sl, i) => i)).slice(0, CONFIG.winterSlots).sort((a, b) => a - b);
    const offers = [];
    for (const idx of slots) {
      const sl = m.slots[idx];
      const cur = P(sl.playerId).rating;
      // Targets close to the current player (nearest N by rating), so a signing is a real trade-off, not a free upgrade.
      const pool = allLeaguePlayerIds(s).filter(id => !s.draft.drafted[id] && !busy.has(id) && !offers.some(o => o.in === id) && fitsSlot(P(id), sl.type))
        .sort((a, b) => Math.abs(P(a).rating - cur - 1) - Math.abs(P(b).rating - cur - 1) || a.localeCompare(b)).slice(0, CONFIG.winterPool);
      // Team bonus (Fredrik, 13 Dec): if a close target plays for a club you already have 2+ of, offer him.
      const rest = m.slots.filter((x, i) => i !== idx).map(x => P(x.playerId).club), mate = pool.filter(id => rest.filter(c => c === P(id).club).length >= 2);
      if (pool.length) offers.push({ slotIdx: idx, type: sl.type, out: sl.playerId, in: pickOne(s, mate.length ? mate : pool) });
    }
    return offers;
  },
  // Re-checks every pick against the current state, so a stale or duplicate pick is skipped instead of breaking the squad.
  execute(s, m, offers, picks) {
    const done = [];
    for (const i of [...new Set(picks)].filter(i => offers[i])) {
      const o = offers[i], sl = m.slots[o.slotIdx];
      if (!sl || sl.playerId !== o.out || s.draft.drafted[o.in] || Bench.allPids(s).includes(o.in)) continue;
      const f = s.season.fitness[o.out];
      if (f && f.status === 'injured') s.season.lostWeeks[o.out] -= f.weeks; // only count rounds he actually missed for you
      delete s.draft.drafted[o.out];           // back to the pool
      delete s.season.fitness[o.out]; delete s.season.reserves[o.out];
      delete s.season.fitness[o.in];
      s.draft.drafted[o.in] = m.id;
      sl.playerId = o.in; sl.oop = false;
      const band = s.season.bands && s.season.bands[m.id];
      if (band) ['captain', 'star'].forEach(k => { if (band[k] === o.out) band[k] = o.in; }); // the armband passes to the signing
      const t = { mid: m.id, week: s.season.week, out: o.out, in: o.in, slotIdx: o.slotIdx };
      (s.season.transfers || (s.season.transfers = [])).push(t);
      done.push(t);
    }
    return done;
  },
  // Bots sign a target only if he is better than the player in the slot right now (injured counts as 0).
  botPicks(s, m, offers) {
    return offers.map((o, i) => {
      const cur = P(o.out), f = Sim.fitness(s, o.out);
      const now = f.status === 'injured' ? 0 : cur.rating * posFactor(cur, o.type);
      return P(o.in).rating > now ? i : -1;
    }).filter(i => i >= 0);
  },
};

// Seconds on the clock for an event card: more reading time for solo and small groups.
function eventSeconds(s, quick) {
  const [one, eight] = quick ? CONFIG.quickEventSeconds : CONFIG.dilemmaSeconds;
  const n = Math.min(8, Math.max(1, s.managers.filter(m => !m.isBot).length));
  return Math.round(one + (eight - one) * (n - 1) / 7);
}
// One-line mechanical effect per option, shown in bold on the card so the trade-off reads at a glance.
const EVENT_FX = {
  'congested.rest': 'Player at 75 %, no injury risk', 'congested.push': 'Full strength. 35 %: injured 3–6 rounds',
  'mentality.attack': '+3.5 % attack, −3.5 % defence', 'mentality.balanced': 'No change', 'mentality.bus': '+3.5 % defence, −3.5 % attack',
  'prospect.gamble': 'The kid plays at −4 to +12 rating', 'prospect.keep': 'No change',
  'camp.hard': '+2 % team. 20 % per player: tired', 'camp.off': 'No change',
  'contract.armband': 'Star +8 %, another player −8 %', 'contract.ignore': '50 %: star −12 %. 50 %: nothing',
  'lab.skip': 'No change', 'lab.try': '60 %: +3 % team. 40 %: nothing', 'lab.allin': '40 %: +7 % team. 60 %: −4 % team and 1 tired',
  'scout.file': 'No change', 'scout.counter': '+4 % defence, −2 % attack', 'scout.dice': '+5 % attack, +5 % defence, +3 % team or −3 % team',
  'sponsor.decline': 'No change', 'sponsor.film': 'Star +6 %, 1 other tired', 'sponsor.mascot': '50 %: +2 % team. 50 %: −2 % team',
  'physio.heal': 'Injured and tired players fit now', 'physio.prevent': 'No new injuries next block',
  'fanfund.flight': '+2 % team', 'fanfund.scout': '+1 bench swap', 'mystery.sell': '+2 % team',
  'flu.shield': 'Star is spared, 2 others tired', 'flu.isolate': 'Nobody ill, −2 % team',
  'boots.wear': '−3 % attack', 'boots.borrow': '50 %: nothing. 50 %: −5 % attack',
  'haircut.praise': 'Keeper +6 % or −6 %', 'haircut.barber': 'Keeper −2 %, no risk',
  'masterclass.drills': '+5 % team next block', 'masterclass.recovery': 'Everyone fit now. No new injuries next block',
  'genius.total': '+4 % attack, +4 % defence', 'genius.jugular': '+8 % attack',
  'mindgames.fire': '+6 % chances vs managers, −2 % defence', 'mindgames.calm': 'No change',
  'party.allow': '+2 % team. 15 %: 1 player tired', 'party.cancel': 'No change',
  'penalties.striker': '50 %: +6 % attack. 50 %: −3 % attack', 'penalties.keep': 'No change',
  'storm.long': '60 %: +4 % team. 40 %: −3 % team', 'storm.pass': 'No change',
};
// Draw a kind by weight (not the same kind as last time when possible), then an unused event of that kind.
// Falls back to any unused event, and only repeats an event once the whole pool is used up.
function buildDilemmaFor(s, m) {
  const build = id => {
    const d = DILEMMAS[id].build(s, m), kind = DILEMMAS[id].kind;
    return d && { id, kind, managerId: m.id, seconds: eventSeconds(s, !!EVENT_KINDS[kind].quick), ...d, options: d.options.map(o => ({ ...o, fx: o.fx || EVENT_FX[`${id}.${o.key}`] || '' })) };
  };
  // Relic picks replace the random card at fixed pauses (after block 2 and 4).
  if (modeOf(s).relicPauses.includes(s.season.chunkIdx)) { const d = build('relic'); if (d) return d; }
  if (s.season.chunkIdx === modeOf(s).winterAfter) { const d = build('winter'); if (d) return d; } // replaces the "?" card this pause
  // Rarity wheel: draw a tier, then a kind inside it (not the same kind as last time when possible), then an unused event.
  // Icon falls back to Rare, anything else empty falls back to Common. Events repeat only once every common/uncommon card is used.
  const pool = Object.keys(DILEMMAS).filter(k => !DILEMMAS[k].special);
  const unused = pool.filter(k => !m.usedDilemmas.includes(k));
  const lastKind = m.usedDilemmas.map(id => DILEMMAS[id].kind).filter(k => tierOfKind(k)).pop() || null;
  const tryIds = ids => { for (const id of ids) { const d = build(id); if (d) return d; } return null; };
  const tier = weightedPick(s, Object.keys(TIERS), t => TIERS[t].weight);
  for (const t of [...new Set([tier, ...(tier === 'icon' ? ['rare'] : []), 'common', 'uncommon'])]) {
    const ids = unused.filter(id => tierOfKind(DILEMMAS[id].kind) === t);
    if (!ids.length) continue;
    let kinds = [...new Set(ids.map(id => DILEMMAS[id].kind))];
    if (kinds.length > 1) kinds = kinds.filter(k => k !== lastKind);
    const kind = weightedPick(s, kinds, k => EVENT_KINDS[k].weight || 1);
    const d = tryIds([...shuffle(s, ids.filter(id => DILEMMAS[id].kind === kind)), ...shuffle(s, ids.filter(id => DILEMMAS[id].kind !== kind))]);
    if (d) return { ...d, tier: t };
  }
  const d = tryIds(shuffle(s, pool.filter(id => ['common', 'uncommon'].includes(tierOfKind(DILEMMAS[id].kind)))));
  return d && { ...d, tier: tierOfKind(d.kind) };
}
function applyDilemma(s, d, key, picks) {
  const m = managerById(s, d.managerId);
  if (d.id !== 'duel') m.usedDilemmas.push(d.id);
  const cur = s.season.mods[m.id] || {}, before = { ...cur, playerMult: { ...(cur.playerMult || {}) } };
  const text = DILEMMAS[d.id].apply(s, m, key, d.ctx, picks);
  s.dilemma.fx = { token: ((s.dilemma.fx || {}).token || 0) + 1, mid: m.id, items: dilemmaFx(before, s.season.mods[m.id] || {}, d.options.find(o => o.key === key)) };
  const tag = { rare: 'Rare card: ', icon: 'Icon card: ' }[d.tier] || '';
  s.season.log.push({ week: s.season.week, type: d.id === 'duel' ? 'duel' : 'dilemma', mids: [m.id], text: tag + text });
}

// What a choice actually did, for the floating text (Fredrik, 14 Dec): the real change in the team's modifiers,
// so a gamble shows the outcome that happened. Green = better, red = worse; no number → the option's own effect line.
const FX_LABEL = { att: 'attack', def: 'defence', all: 'team', duel: 'team', golden: 'team', cup: 'cup', home: 'at home', away: 'away' };
function dilemmaFx(before, after, opt) {
  const items = Object.keys(FX_LABEL).filter(k => typeof after[k] === 'number' && Math.abs(after[k] - (before[k] ?? 1)) > 1e-6).map(k => {
    const pct = Math.round((after[k] / (before[k] ?? 1) - 1) * 1000) / 10;
    return { t: `${pct > 0 ? '+' : '−'}${Math.abs(pct)} % ${FX_LABEL[k]}`, up: pct > 0 };
  });
  for (const [pid, v] of Object.entries(after.playerMult || {})) {
    const was = before.playerMult[pid] ?? 1, pct = Math.round((v / was - 1) * 1000) / 10;
    if (pct) items.push({ t: `${shortName(P(pid).name)} ${pct > 0 ? '+' : '−'}${Math.abs(pct)} %`, up: pct > 0 });
  }
  if (!items.length && opt && opt.fx && opt.fx !== 'No change') { const up = /\+\d/.test(opt.fx), down = /[−-]\d/.test(opt.fx); items.push({ t: opt.fx, up: up === down ? null : up }); }
  return items;
}

/* ---------------- 5. Store ---------------- */
function createInitialState() {
  return {
    phase: 'lobby', // lobby → formations → draft → draftDone → season ⇄ dilemmas → final
    rngState: (Date.now() ^ Math.floor(Math.random() * 1e9)) | 0,
    settings: { leagueId: 'PL', botStyle: 'smart' },
    managers: [],
    draft: { baseOrder: [], pickNo: 0, stage: 'idle', clubId: null, spinToken: 0, spinMs: 0, timerEndsAt: null, drafted: {}, picks: [], heroes: [] },
    season: null,
    dilemma: { queue: [], next: null, current: null, timerEndsAt: null },
  };
}

/* Armbands: defaults pick the best defender/midfielder/keeper as captain and the best attacker as star. Bots keep these. */
const Bands = {
  defaults(m) {
    const xi = m.slots.map(sl => P(sl.playerId)).sort((a, b) => b.rating - a.rating);
    const star = xi.find(p => primaryGroup(p) === 'ATTK') || xi[0];
    const captain = xi.find(p => p !== star && primaryGroup(p) !== 'ATTK') || xi.find(p => p !== star);
    return { captain: captain ? captain.id : null, star: star ? star.id : null };
  },
};

function newSeasonState(s) {
  const byStrength = leagueClubIds(s).slice().sort((a, b) => clubStrength(a) - clubStrength(b));
  const replaced = byStrength.slice(0, s.managers.length);
  const teams = [...s.managers.map(m => m.id), ...byStrength.slice(s.managers.length, modeOf(s).size).map(cid => 'c:' + cid)];
  const table = {};
  teams.forEach(id => (table[id] = { mp: 0, w: 0, d: 0, l: 0, gf: 0, ga: 0, pts: 0, form: [] }));
  const cl = s.settings.leagueId === 'CL' && CL.draw(s, teams);
  return {
    replaced,
    schedule: cl ? cl.schedule : Sim.buildSchedule(s, shuffle(s, teams)),
    ko: cl ? { pots: cl.pots, rounds: [], out: {}, seeds: {}, winner: null } : null,
    week: 0, chunkIdx: 0, stage: 'ready', table, results: [], log: [],
    pstats: {}, fitness: {}, lostWeeks: {}, reserves: {}, pending: [], mods: {}, relicHits: {}, bench: {}, bands: {}, duels: [], duelPrize: {}, cup: null, shoots: [],
  };
}

// Build the next human's card in advance (s.dilemma.next) so the UI knows whether it needs a hand-over screen.
// Online rooms (Fredrik, 14 Dec): all humans get their "?" card at once. Cards are built one after another and
// every free player a card offers is held while the next card is built, so two friends are never offered the same player.
