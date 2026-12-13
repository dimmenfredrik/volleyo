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
