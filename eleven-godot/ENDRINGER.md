# Hva som er gjort med Volleyo Eleven

Sist oppdatert 21. desember 2026.

Alt ligger i git-grenen `claude/new-look`, som også er lastet opp til GitHub (github.com/dimmenfredrik/volleyo).

## Slik starter du spillet

Åpne «Volleyo i Godot» på skrivebordet og trykk F5. Du kommer til startskjermen. Trykk Start (A) eller Enter, og velg Play Run, Quick Match, Controls eller Quit.

## 1. Oppsett

- Spillet ligger i `C:\Users\dimme\Desktop\Volleyo`. Selve Godot-prosjektet er mappen `eleven-godot`.
- Godot 4.8 er installert, og prosjektet er oppdatert til den versjonen.
- 27 Godot-ferdigheter for Claude er lagt inn. De er bare til hjelp under utviklingen og er ikke en del av spillet.

## 2. Større bane og nyttigere sprint

- Banen er 46 × 70 meter. Før var den 36 × 54.
- Spilleren du styrer, løper 35 % raskere når du sprinter. Datastyrte spillere får bare 12 %, så du kan løpe fra dem.
- Posisjonene til de datastyrte spillerne er tilpasset den nye banen.
- I 24 simulerte kamper var det oftere god plass rundt ballføreren: over 4 meter til nærmeste motstander i 30 % av tiden, mot 12 % før.

## 3. Xbox-kontroller

| Knapp | Hva den gjør |
| --- | --- |
| Venstre stikke eller D-pad | Løpe, og bla i figurvalget |
| A | Pasning, eller bytte spiller uten ball |
| B | Skudd, eller takling uten ball |
| X | Innlegg, eller sklitakling uten ball |
| Y | Spesialtrekk |
| RB eller RT | Sprint |
| Start | Pause |
| View | Lyd av og på |

Hjelpeteksten på skjermen bytter mellom knapper og taster etter hva du bruker. Tastaturet virker fortsatt, og tastene står i `README.md`.

## 4. Nytt utseende: Oddballs

- Det ble laget tre utseender: Brawlers, Oddballs og Rowdies. **Oddballs ble valgt** og er nå det eneste i spillet.
- Alle ti figurene er tegnet på nytt, med store hoder, små kropper og tomme blikk.
- Stadion er en bakketopp under stjernehimmel, med skjeve hus, gjerder og et rart publikum som jubler.
- Poengtavle, menyer og hjelpetekster er tegnet i samme stil.
- Tegningene til Brawlers og Rowdies ligger fortsatt i prosjektet, men brukes ikke.

### Lett å se lagene

- Laget ditt har **blå** trekk på selve figuren: Gull har blå solskjerm, Troll har blå mose og blå graner, og Inky, The King og Bucket er blå.
- Motstanderne har **røde**: Skull har rød bandana, Hound har røde ører og rødt halsbånd, Moth og Chilli er røde, og Yeti har rødt ansikt.
- Dette erstatter de blå luene, som er fjernet. Fargene `BLUE` og `RED` ligger i `tools/figures/oddball_lib.py`.
- Under føttene har laget ditt en **blå** sirkel og motstanderne en **rød**. Den du styrer, har i tillegg en gul ring.

## 5. Figurvalg

- Hele laget står samlet på en scene. Den du velger, går fram og vises stort på et kort.
- Du kan starte kampen med Gull, Troll, Inky eller The King. Keeperen og motstanderne kan du bare se på.
- Tallene for fart, spesialtrekk og ventetid er de samme som spillet bruker. Den oransje linja er bare en vits.
- Du kommer tilbake hit med Y fra pausemenyen eller etter kampen.

## 6. Animasjoner

Figurene har egne bevegelser for å stå stille, løpe, sprinte, skyte, sende pasning, slå innlegg, takle, redde, falle, reise seg, juble og henge med hodet.

### Hver figur har sin egen gangart

| Figur | Slik beveger den seg |
| --- | --- |
| Gull | Hopper på begge bein og flakser med vingene |
| Troll | Tramper og vugger, og rister i bakken |
| Inky | Glir bortover mens armene bølger etter |
| The King | Tar lange froskehopp fra dypt knebøy |
| Bucket | Vagger stivt fra side til side |
| Skull | Skrangler med løse armer og hode |
| Hound | Galopperer framoverlent |
| Moth | Flagrer i sikksakk uten å røre bakken |
| Chilli | Tar raske, sinte steg og ruller når den sprinter |
| Yeti | Lunter med lange armsving, og rister i bakken |

### Gummikropper

- Figurene strekker seg når de sprinter.
- De klemmes sammen når de bråstopper eller blir truffet, og dirrer til de er i ro.
- Overkroppen henger litt etter når de skifter fart eller retning.

### Snuing

Figurene snur seg på ett enkelt bilde, omtrent en sekstidels sekund. Da ser du ikke lenger at de er flate. De snur seg heller ikke fram og tilbake når de løper rett opp eller ned banen.

### Risting i bakken

Når Troll og Yeti løper, kommer det støv ved føttene, kameraet rister svakt, og figurer i nærheten skvetter litt.

Gangartene og gummikroppene endrer bare hvordan figurene ser ut. Fart, taklinger og rekkevidde er som før.

## 7. Figurene er data

Dette endrer ikke noe du ser eller merker i spillet. Det gjør det mulig å bygge klubber, kapteiner og oppgraderinger senere.

- Før var hver figur låst til en plass på laget. Kampen visste at «spiller nummer 1» var Troll.
- Nå har hver figur en egen beskrivelse i `characters/roster.gd`: fart, spesialtrekk, ventetid, rekkevidde og hvordan datamaskinen bruker trekket.
- Kampen leser alt derfra. Samme figur kan spille for begge lag og stå flere ganger på samme lag.
- Åtte kamper på 90 sekunder ble spilt med de samme knappetrykkene før og etter endringen. Hver posisjon og hvert resultat var helt likt.

## 8. Filosofier og draft under panseret

Heller ikke dette ser du i spillet ennå. Det er motoren som klubb, kaptein og draft skal bygges på.

- **Fire fotballfilosofier** virker i kampen: Sunday League (nøytral), Bruisers, Counter Punch og Tiki-Taka. Gadget FC er med som eksempel på at en filosofi også kan endre figurene. De står i `run/philosophies.gd`, og tallene er bare utgangspunkt for testing.
- **Lagoppsett** (`run/loadout.gd`): fem figurer og lagets regler, satt sammen før kampen. Kampen trenger ikke vite noe om klubber, kapteiner eller oppgraderinger.
- **Kaptein og draft** (`run/draft.gd`): Your Favourite, Scout's Choice og Feeling Lucky, og tre draftrunder. Alle i en lobby får de samme tre kortene, og filosofien legger til ett eget. Samme frø gir alltid samme draft.
- Med Sunday League på begge lag er kampen helt lik som før. Det er sjekket med de samme åtte kampene.

## 9. Testskjerm for nytt løp

Trykk **X** (eller K) på figurvalget for å starte et testløp. Det gamle figurvalget er som før.

1. **Pick a style:** velg en av fire filosofier. Kortet viser hva du får, hva det koster, og hvilke figurer stilen passer.
2. **Who leads?:** velg kaptein på tre måter med opp og ned. Your Favourite viser alle åtte utespillerne. Scout's Choice gir tre å velge mellom og ett omkast i draften. Feeling Lucky snur ett kort.
3. **Sign a player** tre ganger: tre kort pluss ett som stilen din liker (rød ramme). X kaster om én gang hvis du har omkast.
4. **Pick a keeper**, og **Ready?** viser deg mot motstanderen og stilen deres.

Laget ditt vises som små bilder nederst mens du velger. B (eller J) går ett steg tilbake. I kampen spiller begge lag med sin stil, og figurer som bytter side, får lagfargen til det nye laget. Y i pausen eller etter kampen tar deg tilbake til det vanlige figurvalget.

## 10. Softcap for oppgraderinger

`run/stats.gd` regner ut hva en oppgradering faktisk er verdt når samme stat oppgraderes mange ganger. De tre første teller fullt, deretter blir hver ny litt mindre verdt, men aldri null. Den er ikke koblet til kampen ennå. Tabellen står i `PROGRESSION_DESIGN.md`, avsnitt 25.

## 10b. Mykere bevegelse

Spillerne bråstoppet og bråsnudde før, som klosser. Nå (`glide` i `match.gd`):
- De akselererer raskt fra stillestående, men myker av inn mot toppfart.
- Slipper du styringen, glir de ca. 1,4 m før de står (før 0,6 m).
- De svinger i en bue i stedet for å knekke, og holder farten gjennom svingen. Jo fortere de løper, jo videre bue.
- Snur du helt rundt, bremser de hardt og setter av den andre veien, så det fortsatt går kjapt.
- Dash og andre spesialtrekk er uendret.

## 10c. Lett første kamp og vanskelighetsgrader

- **Oppvarming:** første kamp i hvert løp trekkes fra en lett pulje (Pub Legends, Allotment Rovers, The Dozers). De løper litt saktere, venter lenger før de takler, tenker lenger på ballen og sikter dårligere. Kamp 2-4 er vanlige lag (The Heat, Granite Town, Short Passers), fra kamp 5 harde (Full Chaos, The Night Shift). Samme seed gir samme motstandere. Se `run/opponents.gd`.
- **Vanskelighetsgrad** velges på «Ready?»-skjermen med A/D (eller venstre stikke) og huskes til neste løp. Se `run/difficulty.gd`.
  - *Baby Mode:* motstanderen er treg, nøler og sikter dårlig, du løper litt fortere. Ingen achievements.
  - *Normal:* spillet slik det er ment.
  - *Hardcore:* motstanderen er raskere, presser tidligere, takler hardere og keeperen leser skudd bedre.
- Målt med et enkelt skriptet spill over fire kamper (målforskjell): Baby +28, Normal −1, Hardcore −19. Mot oppvarmingslag på Normal: +8.
- Poengtavla viser navnet på motstanderen.

## 10d. Naturlige farger, lagfarge bare på klær

- Figurene har sine egne farger igjen (Gull hvit, Troll stein og mose, Inky korall, The King grønn, Moth lilla, Yeti hvit og isblå).
- Drakter, shorts og tilbehør (Gulls skjerm, Skulls skaut, Hounds halsbånd, kongens kappe) er tegnet i én rosa nøkkelfarge (`KEY` i `tools/figures/oddball_lib.py`). `run/tint.gd` gjør den om til blått for ditt lag og rødt for det andre, både på banen og på hodene i menyene. Samme grep kan senere gi hver spiller sin egen farge.
- Ny tegning av figurene: `python tools/figures/oddball.py`. Hold kroppsfarger unna rosa (fargetone .81-.92), ellers blir de farget som drakt.

## 10e. Løpet fortsetter etter kampen

- Etter hver kamp velger du ett av tre oppgraderingskort og så hvem som får det. Kortet viser tallet før og etter, for eksempel «5.00 s → 4.55 s». Figurer som ikke kan bruke kortet, er grået ut.
- Kortene som finnes nå: Movement Speed, Shot Power, Special Cooldown, Special Power (lengre spesialtrekk, eller lengre rekkevidde for Snatch og Blast) og Goalkeeping. Strength, Ball Control, Passing og Acceleration kommer når kampen leser dem.
- Samme oppgradering kan tas flere ganger, med softcap fra `run/stats.gd`. Sjeldenhetene trekkes fra seed og runde, like for alle i en lobby.
- Filer: `run/run.gd` (løpet), `run/upgrades.gd` (kortene), `upgrade.gd` (skjermen). Ny figurverdi `shot` i `characters/character_def.gd`.

## 10f. Kampformat, sesong og overgangsvindu

- **Ingen liv.** Solo: ett tap, og løpet er over. Uavgjort går videre. I flerspiller (ikke bygget) er tap en del av sesongen, og poeng teller (3 for seier, 1 for uavgjort, `Run.points`).
- **Kampformat** velges på «Ready?»-skjermen (W/S for rad, A/D for valg) og huskes: *First to 3* (standard), *First to 5* og *Timed* (2 × 90 s). First to X er én periode med 3 minutter som tak. Står det likt når tiden er ute, avgjør neste mål («NEXT GOAL WINS»).
- **Sesong på 6 kamper:** oppvarming, vanlig lag, derby, så **vinterens overgangsvindu**, så to harde lag og finalen.
- **Overgangsvinduet** kommer etter oppgraderingen etter kamp 3. Velg én av tre: *Transfer* (signer én av tre nye spillere for hvem som helst unntatt kaptein og keeper; oppgraderingene følger den som går), *Star card* (Epic eller Legendary) eller *Training camp* (+5 % fart for alle utespillere).
- **Overtime i solo:** står det likt etter full tid i et solo-løp (også i Timed), blir det overtime der første mål vinner.
- **Nedtelling 3-2-1** før hvert avspark: kampstart, ny omgang, etter hvert mål og før overtime. Laget som skal starte, har ballen.
- Ikke med ennå: klubbperker i vinduet, flerspiller og «Long Season» med 8 kamper.

## 10g. Velg taster selv

- **Controls-skjerm:** trykk L (Y på kontrolleren) eller Tab på figurvalget. Piltaster blar, Enter endrer, trykk så tasten du vil ha. Esc avbryter eller lukker.
- Tastatur: alle ni handlingene kan endres (bevegelse, sprint, pasning, skudd, innlegg, spesial). Piltastene beveger alltid i tillegg.
- Kontroller: sprint, pasning, skudd, innlegg og spesial kan legges på A, B, X, Y, LB, RB eller stikkeklikk. Bevegelse er alltid venstre stikke og D-pad, og RT sprinter alltid.
- Tar du en tast som er i bruk, bytter de to handlingene plass. Menytastene (Enter, Esc, P, M, F11, piler, Start, View) kan ikke tas, så du kan aldri låse deg ute.
- Valgene lagres i `user://controls.cfg` og huskes til neste gang. «Reset to standard» gir standardoppsettet tilbake.
- Alle tastehint i menyer og kamp viser tastene du har valgt. Koden ligger i `controls.gd` og `controls_screen.gd`.

## 10h. Ny figur: Zazzo, kameleon og tryllekunstner

- Første figur med høyere ferdighetstak. Han er ikke på figurvalget, men dukker opp i draften, som kaptein og i overgangsvinduet.
- **Tongue** (L / Y, 6 s ventetid): tunga skytes 6 m rett dit du sikter. Treffer den ballen (løs eller hos en motstander), er den din, og motstanderen faller. Treffer den en lagkamerat, drar Zazzo seg bort til dem. Bom gir ingenting. Keepere og figurer i lufta beholder ballen.
- Tegnet i Oddballs-stil med flosshatt, sløyfe og hvite hansker (`tools/figures/oddball_more.py`). Klærne får lagfargen som alle andre.
- Datamaskinen bruker tunga når den presser, fra opptil 4,8 m.
- Testene ligger i `tests/test_chameleon.gd`.

## 10i. Tydeligere ball og tunge

- **Ballen** (`ball_view.gd`) er litt større og ruller som en ekte kule med svarte felt som snur seg i fartsretningen. Den strekkes når den flyr fort og klemmes flat et øyeblikk ved spark, sprett og mottak.
- Skudd får et gyllent spor, pasninger et hvitt. Skyggen blir mindre og lysere jo høyere ballen er, og en stiplet linje ned til skyggen viser høyden på lobber.
- Spark, sprett og spesialtrekk setter en ring på gresset (spesialtrekk i lagfargen), så du ser hva som skjedde, også i et hav av figurer.
- **Tunga til Zazzo** skytes ut med et lite svai, svaier og trekkes inn igjen med ballen klistret til tuppen. Ved bom flopper den ned med en liten «whiff». Mot en lagkamerat sitter den fast mens Zazzo flyr bort. Zazzo lener seg bakover og kaster hodet fram når han bruker den.

## 10j. Direkteavslutning og heading

- Trykk skyt (J / B) rett før en pasning eller et innlegg kommer, så skyter du ballen direkte uten å lade. Er ballen i luften, blir det heading, og den går ned mot mål.
- Timingen avgjør: best er et trykk omtrent 0,12 s før ballen treffer deg. For tidlig eller for sent gir et svakere skudd som trekker skjevt (tidlig den ene veien, sent den andre).
- Siker du ikke, går ballen mot hjørnet keeperen ikke dekker. Med stikka til siden velger du hjørne selv.
- Innlegg kommer nå i brysthøyde, så du kan enten ta dem ned (som før) eller heade dem.
- Hjelpeteksten nederst viser «Shoot first time» når det går an. Datamaskinen gjør det samme foran mål, litt mindre presist.
- Ladeskudd er som før og er fortsatt best fra distanse. Testene ligger i `tests/test_finish.gd`.

## 10k. Landsbyen mellom kampene

- Etter oppgraderingskortet kommer landsbyen før kamp 2, 3, 5 og 6. Før kamp 4 er det overgangsvinduet i stedet.
- Tre av fem boder er åpne, og du tar én ting:
  - **Training Ground:** et Rare-kort til en du velger.
  - **The Coach's Bar:** litt fart eller skuddkraft til alle utespillerne.
  - **Laboratory:** et Epic-kort, men samme spiller får en forbannelse (minus på en annen stat).
  - **Transfer Market:** signer én av tre nye spillere for hvem som helst unntatt kaptein og keeper.
  - **Mystery Tent:** velg hvem, og så får du se: et Legendary-kort (60 %) eller en forbannelse.
- Bodene og innholdet er seedet, så alle med samme seed får samme landsby (klart for flerspiller).
- Foreløpig er landsbyen en skjerm med boder. Å gå rundt i den kommer senere, slik designdokumentet anbefaler.

## 10l. Vær i kampene

- Ingen vær i oppvarmingskampen. Ellers har 40 % av kampene vær, aldri det samme to kamper på rad, og likt for alle med samme seed (`run/weather.gd`).
- Værmeldingen for neste kamp står nederst på oppgraderings-, landsby- og vinduskjermen, så du kan velge ut fra den. I kampen står været under klokka.
- **Rain:** ballen ruller lenger, sklitaklinger glir lenger. Inky og The King (slimy, hopper) +6 % fart, Chilli kortere Blast.
- **Wind:** baller i lufta driver sidelengs, og vinden snur ved pause. Gull og Moth (bird, flier) har lengre spesialtrekk, lettvektere litt tregere.
- **Heat:** spesialtrekk lader 10 % saktere. Chilli får lengre Blast, Yeti i mål reagerer litt senere.
- **Snow:** ballen stopper fortere. Yeti +8 % fart, Bucket (metal) litt tregere.
- Synlig vær over banen (`sky.gd`): regnstriper, snøfnugg, vindkast og varmeflimmer, holdt svakt nok til at ballen og figurene er lette å se.

## 10m. Føring: fem typer spillere

Alle figurene kjentes like ut med ballen, bortsett fra farten. Nå har hver utespiller én av fem føringstyper. Tallene ligger i `characters/handling.gd` og kan overstyres per figur i `characters/roster.gd` eller med oppgraderinger.

| Type | Figurer | Følelse |
| --- | --- | --- |
| Glider | Inky, Agent Bill | Ballen sitter fast på foten, svinger i full fart |
| Electric | Gull, Moth | Snur nesten momentant på et lite pinnedytt |
| Dancer | The King, Zazzo | Mange små touch, stopper på en femøring, lavere toppfart med ball |
| Freight Train | Troll, Chilli | Eksplosiv rett fram, men tung å bremse og svinge, ballen dyttes foran |
| Heavy Touch | Skull, Hound | Store, ville touch. Du jager din egen ball |

Tolv tall styrer det: `accel`, `burst`, `brake`, `turn`, `cut` (kroppen) og `carry`, `tether`, `touch`, `push`, `grip`, `soft`, `jitter` (ballen). Ballen er ikke lenger låst foran foten. Smidige spillere har den på strikk (`grip`), stive spillere sparker den fram (`touch`, `push`) og må løpe den inn. Kommer ballen mer enn 4 m unna, er den løs. Keepere har den gamle, faste følelsen.

## 10n. Agent Bill

Spion-nebbdyr i trenchcoat, solbriller, falsk bart og beret i lagfargen. Brun, ikke turkis. Glider-type.

- **Decoy:** trykk for å sette ned en pappfigur av seg selv (med en falsk ball hvis han har ballen). Trykk igjen innen 3 sekunder for å bytte plass med den. Ballen blir med.
- Motstandere mer enn 3,5 m unna tror pappfiguren har ballen og løper mot den. Takler de den, sprekker den og de blir forvirret et halvt sekund.
- Datamaskinen bruker den når den blir presset, og bytter plass når den er trengt opp i et hjørne.
- Finnes i draften, som kapitein og i overgangsvinduet, ikke i standardoppstillingen.

## 10o. Finalen: Gull Harbour Crew

Siste kamp i løpet er alltid mot en boss: måkehavnearbeidere med gul hjelm og refleksvest i lagfargen.

- **Introskjerm «Who are they?»** før avspark: lagnavn, format, tre linjer om triksene og de tre fasene på banen.
- **Sterke i lufta:** dokkerne når høye baller tidligere og heder hardere. De slår flere innlegg enn vanlige lag.
- **Kaia har tre faser.** Banen skifter etter mål nr. 2 og 4. I tidsformatet skifter den etter 1:00 og 2:00. Navnet på fasen vises under 3-2-1.
  1. **Low tide:** grå betongkai med pullerter langs sidelinjene. Ballen spretter av dem.
  2. **High tide:** to små pytter, ett i hver banehalvdel, speilet så det er rettferdig. Spillere og ball sklir i dem. Pyttene fyller seg i to sekunder før de blir glatte.
  3. **Crane drop:** omtrent hvert 6.–8. sekund slipper kranen en kasse 4–8 m fra ballen. Aldri oppå en spiller og aldri foran mål. En gul ring med voksende skygge vises 1,5 sekunder først. Kassene stopper ballen og spillerne. To harde treff eller én takling knuser dem. Maks tre kasser om gangen, og alt ryddes ved hvert avspark.
- Finalen spilles alltid uten vær, så kaia er lett å lese.
- Lydene er dempet og dype: et fjernt skipshorn ved faseskifte og et trebank når kasser lander.
- **Balanse:** i målinger mot en enkel testspiller scoret måkene først tre ganger så mye som de gamle finalelagene. Nå er de satt ned til fart 8,0 og dash hvert 8. sekund, uten ekstra tempo. Da scorer de 2,0 mål i minuttet mot 1,5 for de gamle finalelagene. Altså litt vanskeligere, ikke mye.
- Testene ligger i `tests/test_harbour.gd` (44 sjekker).

## 10p. Startskjerm

- Spillet åpner nå på en startskjerm: logo, hele gjengen på 13 og et blinkende «Press Start».
- Trykker du Start (A eller Enter), glir laget til høyre og menyen kommer inn til venstre: **Play Run**, **Quick Match**, **Controls** og **Quit**.
- Styr med venstre stikke, d-pad, piltaster eller WASD. A eller Enter velger, B går tilbake. B på figurvalget tar deg også tilbake til startskjermen.
- Figurene lever: de puster, blunker og jubler om hverandre, og hopper når menyen åpnes.
- Bakgrunnen er et stadion om kvelden, med flomlys som sveiper, publikum som vaier og blitzer fra tribunen. Himmelen er en shader med dis som driver sakte, slik Slay the Spire 2 gir liv til de malte bakgrunnene sine. Fredrik valgte denne av tre bakgrunner (natt, kai og flomlys).
- Koden ligger i `title.gd` og `title_sky.gdshader`. Testene ligger i `tests/test_title.gd` (10 sjekker).

## 10q. Ingen dobbeltvalg ved hamring på knappene

- I Slay the Spire 2 kunne du velge for mange kort med piltastene. Jeg har sjekket at Volleyo ikke har samme type feil.
- En ny test trykker tilfeldig på knappene i 300 oppgraderinger, overgangsvinduer og landsbybesøk, 60 oppsett av nytt løp og 50 runder på startskjermen.
- Den sjekker at hver skjerm gir én ting og ikke mer, at ingen får et kort de ikke kan ha (keeperen får bare keeperkort), at laget alltid er fem forskjellige spillere med kaptein og keeper på plass, at sesongen aldri hopper over en kamp, og at startskjermen aldri starter to ting.
- Ingen feil ble funnet. For sikkerhets skyld har oppgraderingsskjermen nå en ekstra sperre: trykker du OK på en spiller som ikke kan få kortet, skjer det ingenting.
- Testen ligger i `tests/test_limits.gd`.

## 10r. Testboten som spiller hele løp

- Inspirert av «Autoslayer» i Slay the Spire 2: en bot som spiller hele løp alene, fra draft til finale.
- Den drafter gjennom den ekte oppsettskjermen og velger oppgraderinger, overgangsvindu og landsbybesøk med tilfeldige knappetrykk. Kampene spiller den med en enkel spiller som jager ballen, løper mot mål og skyter.
- Hvert løp styres av et seed-nummer. Feiler et løp, kan det spilles nøyaktig likt igjen.
- Den sjekker at hvert løp ender med mesterskap eller tap, at ingen kamp henger, at ballen holder seg på banen, og at laget og oppgraderingene alltid er gyldige.
- 100 løp tar rundt 7 minutter. Etter rettelsen: 38 mesterskap og 62 tap. Løpene varte i snitt 4 kamper, og 43 av dem nådde finalen. Ingen hang.
- Boten fant én ekte feil: en keeper som ble dyttet ut i hjørnet med ballen, ble stående der. En spiss som lente seg på ham kunne holde kampen fast i det uendelige. Nå går keeperen med ballen tilbake foran mål før han spiller den.
- Kjør den slik fra mappen `eleven-godot`: `godot --headless -s tests/bot_run.gd -- 100 1` (100 løp fra seed 1). Legg til `trace` på slutten for å se hvor en kamp som henger, står fast.

## 10s. Stabile seeds

- Før kunne ny figur, nytt kort eller nytt lag endre alle løp med samme seed, fordi stokkingen hang på plassen i lista.
- Nå stokkes alt etter navnet på tingen, slik Slay the Spire 2 gjorde det. Legger vi til noe nytt, beholder alt det gamle rekkefølgen sin. Draft, oppgraderinger, motstandere, landsby, vindu og vær bruker dette.
- Det gjør at dere kan dele et seed med hverandre, og at testboten kan spille en gammel feil om igjen etter nye oppdateringer.
- Seedene gir andre løp enn før denne endringen, én gang. Etterpå holder de seg.
- Testen ligger i `tests/test_seeds.gd`.

## 10t. Speiding før kampen

- På oppgraderingsskjermen står det nå hva neste motstander gjør, og hvem du må passe på, for eksempel: «Tackles knock people down for longer. Watch out for Skull (Dash).»
- Den farligste spilleren er den raskeste og hardest skytende, med kortest ventetid på spesialen.
- Slik blir valget av oppgradering et ekte valg, som når Slay the Spire viser hva fienden skal gjøre.

## 10u. Heat: vanskeligere nivåer du låser opp

- Som Ascension i Slay the Spire. Vinn et løp (ikke i Baby Mode), så åpnes Heat 1. Vinn på ditt høyeste nivå, så åpnes neste. Det finnes fem.
- Hvert nivå beholder alle reglene under og legger til én ny:
  1. **Hard tackles:** taklingene deres holder deg nede lenger.
  2. **Sharp keepers:** keeperne deres leser skuddene tidligere.
  3. **Quick feet:** alle motstandere løper litt fortere.
  4. **Heavy legs:** ditt eget lag løper litt saktere.
  5. **No mercy:** de presser tidligere og spiller ballen raskere.
- Når du har låst opp et nivå, får Ready-skjermen en tredje rad, HEAT, under kampformat og vanskelighetsgrad. Velg med pilene.
- Det som er låst opp, lagres på PC-en (`user://progress.cfg`).
- Koden ligger i `run/heat.gd`, testen i `tests/test_heat.gd`.

## 10v. Løpshistorikk

- Startmenyen har fått et nytt valg: **RUN HISTORY**. Den viser alle løp du har spilt ferdig, med det nyeste øverst.
- Til venstre står listen: hvordan løpet endte (CHAMPIONS eller OUT IN MATCH 3), stilen og datoen. Til høyre står løpet du står på: laget med ansikter, stil, vanskelighetsgrad, kampformat og heat, hver kamp med resultat og motstander, de største oppgraderingene og seedet.
- Bla med opp og ned, B eller Esc går tilbake.
- De siste 60 løpene lagres på PC-en (`user://history.json`). Testene skriver aldri til den ekte historikken.
- Testboten kan skrive til samme format: legg til `history` når du kjører den, så havner løpene i `user://history_bot.json`.
- Teksten for Play Run sier nå «Six matches» i stedet for «Ten matches», siden en sesong er seks kamper.
- Koden ligger i `run/history.gd` og `history_screen.gd`, testen i `tests/test_history.gd`.

## 10w. Håndplukket første løp (bare solo)

- Det aller første løpet du spiller alene, bruker et fast seed (195) som er valgt for å vise det beste av spillet. Gull er blant kapteinene. De to første kampene er i godt vær, så du kan lære. Landsbyen har både markedet og mysterieteltet. Det kommer regn og vind senere, du møter seks forskjellige lag, og finalen er på kaia.
- Oppsettskjermen sier det nede til høyre: «Your first run is hand-picked to show you the best of the game.»
- Når du har spilt ett løp ferdig, er alle senere løp tilfeldige igjen. Gir du et seed selv, gjelder det.
- Flerspiller bruker det aldri, for der må alle spille samme sesong.

## 10x. Velg vei (bare solo)

- Erstattet av kartet i 10ab. De tøffe kampene på kartet tok over for bakveien.

- Før kamp 2, 3 og 5 velger du vei. Etter landsbyen kommer skjermen PICK A ROAD med to kort:
  - **Main road:** laget sesongen planla, uten noe ekstra.
  - **Back road:** et lag fra den tøffe gruppen. Vinner du, blir neste oppgradering Rare eller bedre. Før kamp 5, der motstanden allerede er tøff, blir de enda skarpere.
- Ingen veivalg før kampen etter overgangsvinduet eller før finalen.
- Flerspiller får det aldri, for der må alle spille samme sesong.
- Testboten og knappehamringstesten velger også vei. Testen ligger i `tests/test_roads.gd`.

## 10y. Levende stadion som følger været

- Idéen er fra Slay the Spire 2: malte bilder som får liv av en shader med støy og en maske, uten nye tegninger. Strekene og figurene er de samme.
- **Vindkast:** skyskygger driver over banen i to flate trinn, vinden lager lyse striper i gresset, og ett vindkast ruller over hele stadion, så flagg, trær og publikum lener seg sammen.
- **Publikumsbølge:** en bølge går rundt tribunene, og publikum hopper og løfter armene når den passerer.
- **Malt lys:** brede penselstrøk av lys glir over banen, og flomlys sveiper over tribunene i harde trinn.
- Været styrer alt:
  - Klart: lett vind, noen skyer, fullt lys og bølge.
  - Vind: kraftige vindkast og raske skyer.
  - Regn: mye skyskygge, svakt lys, og ingen bølge, for publikum gjemmer seg.
  - Snø: rolig vind, mange skyer og dempet lys.
  - Hete: ingen skyer, sterkt lys, og ingen bølge, for det er for varmt.
- Målt før endringen: en kamp går i over 200 bilder i sekundet. Stadion tegnes allerede i én stor batch, så effektene koster nesten ingenting.
- Koden ligger i `stadium/card.gdshader`, `stadium/ground.gdshader` og `stadium.gd` (`set_weather`).

## 10z. Balansesjekk med testboten

- Testboten har fått valg: `mode=0|1|2` (Baby, Normal, Hardcore), `heat=0..5`, `format=0|1|2` og `road=main|back|random`. Den skriver også ut hvor løpene ryker og målforskjellen per kamp.
- Første måling, 100 løp per oppsett, først til 3, seed 1000–1099:

| Oppsett | Vunnet | Ute i kamp 1 | Merknad |
|---|---|---|---|
| Baby | 95 % | 0 | |
| Normal | 6 % | 26 | |
| Hardcore | 0 % | 72 | |
| Normal, Heat 1 | 9 % | 29 | |
| Normal, Heat 3 | 5 % | 39 | |
| Normal, Heat 5 | 0 % | 55 | |
| Normal, alltid bakvei | 2 % | 26 | Bakveien ble vunnet 50 % av gangene |

- Boten spiller enkelt, så en menneskelig spiller vinner nok oftere. Det er forskjellene mellom oppsettene som teller.
- Fredrik sa ja til fire justeringer, og de er gjort:
  1. **Kamp 1 er en ekte oppvarming:** oppvarmingslaget er roligere, og Hardcore og Heat gjør det ikke tøffere.
  2. **Normal er lettere, og Hardcore er nærmere Normal.**
  3. **Like store Heat-trinn:** Hard tackles går også inn tidligere, mens No mercy er mildere.
  4. **Bakveien gir Epic i stedet for Rare.**
- Boten kan nå takle, som en spiller ville gjort. Før gjorde den ikke det, så taklinger og Hardcore-taklinger betydde nesten ingenting i målingene.
- Vanskelighet og Heat bruker nå fart, sikte, keeperrefleks og takling. Datamaskinens tenke- og ventetid brukes bare av lagene selv, fordi endringer der ga rare utslag (tregere tenking gjorde dem farligere).
- Målt på nytt, 100 løp per oppsett, seed 2000–2099, med relikvier:

| Oppsett | Vunnet | Ute i kamp 1 |
|---|---|---|
| Baby | 98 % | 0 |
| Normal | 39 % | 3 |
| Hardcore | 20 % | 3 |
| Normal, Heat 1 | 34 % | 3 |
| Normal, Heat 3 | 22 % | 3 |
| Normal, Heat 5 | 27 % | 3 |
| Normal, alltid bakvei | 38 % | 3 (bakveien vunnet 76 %) |

- Normal traff målet (35 %). Hardcore er 20 %, ikke 10 %. Heat 3 og 5 ligger innenfor støyen på 100 løp (±5 %), så Heat-trinnene er jevne opp til 3 og flater ut etter det. Boten er ikke et menneske; ekte spilletesting bør avgjøre resten.

## 10æ. Relikvier

- Én relikvie per figur, som relikviene i Slay the Spire. Det er tolv, én for hver figur du kan drafte.
- Kapteinen tar alltid med sin egen. Etter derbyet (kamp 3) velger du én til av tre, før overgangsvinduet. Samme seed gir de samme tre.
- Noen av dem bryr seg om været:

| Figur | Relikvie | Hva den gjør |
|---|---|---|
| Gull | Gull's Feather | Alle løper 4 % fortere, 8 % i vind |
| Troll | Mossy Boulder | Taklingene dine holder dem nede 25 % lenger |
| Inky | Ink Pot | Snatch, Blast og Tongue når 15 % lenger |
| The King | Golden Crown | Alle spesialer kommer 15 % raskere tilbake |
| Bucket | Lucky Bucket | Keeperen din leser skudd 20 % tidligere |
| Skull | Pirate Map | Alle skudd 8 % hardere |
| Hound | Old Bone | Ballen holder seg nærmere foten |
| Moth | Lamp Glow | Alle når 30 cm høyere i luftdueller |
| Chilli | Hot Sauce | Spesialer varer 20 % lenger, 35 % i hete |
| Yeti | Snow Globe | Laget løper 6 % fortere i regn og snø |
| Zazzo | Magic Wand | 8 % mer fraspark |
| Agent Bill | Spy Shades | Motstanderne venter lenger før de tør å takle |

- Ready-skjermen viser kapteinens relikvie, og løpshistorikken viser hvilke relikvier du hadde.
- Koden ligger i `run/relics.gd`, testen i `tests/test_relics.gd`.

## 10ø. Hendelser for relikvier og flere harde lag

- Relikvier kan nå reagere på det som skjer i kampen, slik som i Slay the Spire 2. `run/relic_hooks.gd` har en grunnklasse med tomme hendelser: før kampen, etter pause, «teller målet?» og etter mål. Hver relikvie fyller bare ut de den trenger.
- Hendelsene kjøres alltid i samme rekkefølge, uansett hvilken rekkefølge du fikk relikviene i. Tallendringer legges også sammen i fast rekkefølge: først pluss, så gange, så tak (`Loadout.modded`).
- Relikvielisten følger med lagets regler som vanlige data, og hendelsene leser bare kampens egen tilstand, så nettspill blir likt på begge maskiner.
- Tre nye relikvier som ikke hører til en figur:

| Relikvie | Hva den gjør |
|---|---|
| Half-time Orange | Laget ditt får 25 % mer fart etter pausen. I «først til N», når en av sidene har nådd halvparten av målene |
| Broken VAR Screen | Motstanderens første mål i hver kamp teller ikke |
| Grandma's Scarf | Regn og snø bremser ikke laget ditt. Hvis ingen på laget ville blitt bremset, får dere 5 % mer fart i regn og snø |

- Referee's Whistle ble ikke laget. I denne kampmodellen er «et skudd som ville gått inn» det samme som et mål, så den ville blitt lik VAR-skjermen.
- Etter derbyet tilbyr spillet nå inntil to relikvier fra figurene dine og minst én av de nye.
- En liten gull-plate under poengtavla viser når en relikvie slår til, for eksempel «VAR: NO GOAL!».
- **Flere harde lag:** Rush Hour (raskt), Wrecking Crew (tunge taklinger) og Brick Wall United (en mur foran Yeti). Hver pulje stokkes én gang per seed og deles ut i rekkefølge, så du møter aldri samme lag to ganger i ett løp. Det gjelder også lagene på bakveien.
- Testene ligger i `tests/test_relic_hooks.gd` og `tests/test_opponents.gd`.

## 10å. Relikvier synlige i kampen

- **En rad under poengtavla:** relikvier som virker på hele laget vises som små ikoner, bare i løpskamper. Når en relikvie slår til, spretter ikonet og lyser opp, og en tekst som «VAR: NO GOAL!» vises ved siden av raden. Det er lånt fra Slay the Spire.
- **Små ikoner under figurene:** effekter som gjelder bestemte spillere vises under dem, bare mens effekten virker. Lucky Bucket vises under keeperen og Ink Pot under spillere med en spesial som har rekkevidde. Half-time Orange vises under alle spillerne dine etter pausen, og Grandma's Scarf vises i regn og snø.
- **Hvor ikonet vises:** et felt `"who"` i `run/relics.gd` avgjør det, se kommentaren over `Relics.row()`.
- **15 tegnede ikoner**, ett for hver relikvie, ligger i `relics/icons/`.
  - De er tegnet med samme blekkbibliotek som figurene.
  - Strekene har tre tykkelser: tykk strek bare rundt omrisset, middels der delene ligger over hverandre, og tynn på detaljene.
  - Skriptet ligger i `tools/relics/icons.py`.
- **Valgkortet etter derbyet:** viser nå selve relikvien stort, med eierens ansikt lite i hjørnet.
- Testen ligger i `tests/test_relic_hud.gd`.

## 10aa. Balansesjekk av relikviene

- Boten kan nå spille med én bestemt relikvie: `relic=<id>` eller `relic=none`. Den kaller også `new_match()` og `half_time()` slik spillet gjør.
- Oppsett: 100 løp på Normal, først til 3, hovedveien, seed 3000–3099. Uten relikvier vinner boten 17 %.

| Relikvie | Før | Endring | Etter |
|---|---|---|---|
| Half-time Orange | 58 % | fart etter pause 25 % → 4 % | 28 % |
| Gull's Feather | 37 % | fart 4 % → 1 %, i vind 8 % → 3 % | 27 % |
| Magic Wand | 35 % | fraspark 8 % → 3 % | 27 % |
| Mossy Boulder | 31 % | taklinger 25 % → 15 % | 28 % |
| Spy Shades | 20 % | de sikter 10 % → 20 % bredere | 27 % |
| Grandma's Scarf | 19 % | 5 % → 8 % fart når ingen bremses | 23 % |
| Ink Pot | 17 % | rekkevidde 15 % → 35 % | 15 % |
| Golden Crown | 18 % | spesialer tilbake 15 % → 30 % raskere | 19 % |
| Lucky Bucket | 20 % | keeperen 20 % → 40 % raskere | 14 % |
| Pirate Map, Old Bone, Lamp Glow, Hot Sauce, Snow Globe, Broken VAR Screen | 23–27 % | ingen | 23–27 % |

- Målet er at hver relikvie gir omtrent 6–10 prosentpoeng.
- Ink Pot, Golden Crown og Lucky Bucket kan ikke måles med boten. Den bruker nesten aldri spesialer, og keeperen påvirker utfallet lite i dens kamper. De er derfor gjort sterkere ut fra skjønn, og bør prøves av en ekte spiller.
- Støyen på 100 løp er omtrent ±5 prosentpoeng.

## 10ab. Kart

- Når du spiller alene, velger du nå vei på et kart, som i Slay the Spire. Kartet erstatter veivalget (10x) og de faste besøkene i landsbyen.
- **13 etasjer** fra oppvarmingen nederst til finalen øverst. Stiene deler seg og møtes, men krysser aldri hverandre. Samme seed gir samme kart.
- **Faste etasjer:** første etasje er alltid en kamp (oppvarming). En skattekiste kommer rett før derbyet. Alle stier møtes i derbyet. En fysioterapeut kommer rett før finalen. Finalen og bosslaget vises øverst fra start.
- **Like mange kamper på alle veier:** mellom to kamper er det alltid ett stopp. Alle veier har seks kamper, i samme rekkefølge som før.
- **Hva som står på kartet:**
  - **Kamp:** laget sesongen planla. Været vises ved siden av.
  - **Tøff kamp:** et lag fra den tøffe gruppen. Vinner du, får du velge en sjelden relikvie.
  - **Landsby:** samme landsby som før.
  - **Mysterietelt (?):** en gave, en felle (skade), et bakhold (neste kamp blir tøff), en gammel trener eller en relikvie.
  - **Fysio:** få et liv tilbake, eller fjern den verste skaden eller forbannelsen. Har du ingenting å fikse, får du massasje.
  - **Skattekiste:** velg én av tre relikvier, gratis.
- **Liv:** Baby 3, Normal 2, Hardcore 1. Taper du, mister du et liv og går videre til neste etasje, uten oppgradering. Uten liv er løpet over. Taper du finalen, er løpet også over. Hjertene vises på kartet og ved poengtavla. Rusty Trophy betyr fortsatt at ett tap avslutter løpet. Lucky Rabbit's Foot gir deg tilbake livet når kampen spilles på nytt.
- **Heat** gjør flere kamper tøffe. Fra Heat 3 brenner én tøff kamp. Den er enda skarpere, men gir også en Epic-oppgradering eller bedre i tillegg til relikvien.
- **Triks fra Slay the Spire:**
  - Stiene er prikker tegnet for hånd.
  - Stiene du kan ta, pulserer, og der du har gått, er tegnet med blekk.
  - Peker du på et punkt, blir alle veier videre derfra mørkere.
  - Etasjene langt fremme ligger i tåke av blekkvask, som letter når du kommer nær.
  - Kartet åpnes med en rund blekkvisking, og hvert nytt steg tegnes inn med en egen.
  - Første gang starter kartet øverst ved bosslaget og glir ned til deg.
- **Styring:** venstre og høyre velger punkt, opp og ned ser fremover, Enter går. Mus og hjul virker også.
- **Nye lyder:** kartet åpnes (papir og horn), et steg (fjærpenn), et lite tikk når du peker, kisten (lokk og mynter), teltet (klokker), et tapt liv (tromme og fløyte) og en tøff kamp (to trommeslag).
- Historikken lagrer liv og veien du gikk.
- Boten går kartet med `route=safe|greedy|random`. Det gamle valget `road=main|back` betyr `safe` og `greedy`.
- Koden ligger i `run/map.gd`, `map_screen.gd` og `map_mask.gdshader`. Testen ligger i `tests/test_map.gd`.

## 10ac. Sjeldne relikvier og bossrelikvier

- Relikviene har nå tre sjeldenhetsgrader, slik som i Slay the Spire: **vanlig** (alle de gamle), **sjelden** og **boss**. Feltet `"rarity"` i `run/relics.gd` bestemmer det.
- **Valgkortene etter derbyet** viser sjeldenheten:
  - Vanlig: vanlig ramme og merket COMMON.
  - Sjelden: turkis ramme med en ekstra tynn linje, en liten edelsten og merket RARE.
  - Boss: rød ramme med horn på hjørnene, en hodeskalle og merket BOSS RELIC. Ulempen står i rødt.
- **Tilbudet etter derbyet** er nå én vanlig, én sjelden og én bossrelikvie. Samme seed gir de samme tre.
- `Relics.offer()` har fått valget `tier`, så annen kode kan be om bare sjeldne relikvier. `run.rare_reward()` gir tre sjeldne kort. Kartet skal bruke den etter seire mot elitelag og i mysterieteltet.
- **Pris uten penger.** Prisen står nederst på kortet, og knappen heter «Pay and take it»:
  - Vanlig: gratis.
  - Sjelden: du gir fra deg det siste oppgraderingskortet du tok, for eksempel «Give up: Gull's Movement Speed upgrade». Har du ingen oppgraderinger, er den gratis.
  - Boss: en av de tre midtspillerne dine går, og en ledig spiller fra puljen kommer inn. Kortet sier hvem, for eksempel «The King leaves, Moth joins». Kapteinen og keeperen blir alltid.
  - Betalingen skjer i `run.take_relic()`, så den gjelder også relikvier du finner andre steder.
- **Seks nye relikvier** med tegnede ikoner:

| Relikvie | Sjeldenhet | Hva den gjør |
|---|---|---|
| Lucky Rabbit's Foot | Sjelden | Første tapte kamp i løpet spilles på nytt, én gang. Samme lag og samme vær. I finalen får kaia nye terninger |
| Magic Sponge | Sjelden, aktiv | Én gang per kamp: alle spillerne dine som ligger nede, reiser seg med en gang |
| Captain's Armband | Sjelden, aktiv | Én gang per kamp: hele laget får full spurt i 10 sekunder (25 % mer fart, 20 % mer fraspark) |
| Spare Kit | Sjelden, aktiv | Én gang per løp, mellom kampene: bytt neste motstander mot et annet lag fra samme pulje. Aldri et lag du har møtt |
| Rusty Trophy | Boss | Ett ekstra oppgraderingskort etter hver seier. Men taper du, er løpet over med en gang. Kaninfoten og eventuelle liv redder deg ikke |
| Golden Boot | Boss | Alle skudd 25 % hardere, men pasningene dine blir mye villere |

- **Relikvieknappen:** en ny handling, «Use relic». Den er Q på tastaturet og LB på kontrolleren, og kan endres på Controls-skjermen. Den virker bare for spiller 1 i et sololøp. Datamaskinen bruker aldri relikvier.
- **I kampen** står den aktive relikvien for seg selv i en gullramme bak raden under poengtavla, slik som drikkene i Slay the Spire:
  - Når den er klar, gløder den. Den har en grønn ladeprikk, og ved siden av står tasten og hva den gjør, for eksempel «2 down: get them all up».
  - Når den er brukt, blir den grå med tom prikk og teksten «Used. Back next match.».
  - Pausemenyen viser også relikvieknappen.
- **Spare Kit** brukes med samme knapp på skjermene mellom kampene. Nede til høyre står «Q Spare Kit: swap the next team» så lenge den kan brukes.
- **Lyder**, alle laget i `sound.gd` som de andre:
  - En lys klokke når du tar en relikvie.
  - Et glitrende arpeggio når et sjeldent kort dukker opp.
  - Et dypt, truende slag når et bosskort dukker opp.
  - Mynter og stoff når du betaler.
  - Plask for svampen.
  - Sus og jubel for kapteinsbindet.
  - En magisk spole-tilbake-lyd når kaninfoten gir en ny kamp.
  - Et mykt pling når den aktive relikvien er klar igjen ved avspark.
- **For kartet** (et annet arbeid som pågår samtidig) er dette laget som små funksjoner i `run/run.gd`:
  - `rare_reward()`: tre sjeldne relikviekort.
  - `second_chance()`: kall den etter et tap. Den gir `true` og setter opp samme kamp på nytt hvis kaninfoten kan brukes.
  - `no_second_chance()`: `true` med Rusty Trophy. Liv må spørre om denne først.
  - `extra_due()`, `extra_offer()` og `take_extra()`: trofeets ekstra kort.
  - `kit_ready(n)` og `use_kit(n)`: Spare Kit for kamp n.
  - `upgrade.open_relic_cards(kort)` viser hvilke som helst tre relikviekort.
- **Testboten** bruker de aktive relikviene slik en spiller ville gjort:
  - Svampen når minst to av dens egne ligger nede.
  - Bindet når den ligger under eller det er under 20 sekunder igjen.
  - Spare Kit mot det første harde laget.
  - Den tar også trofeets ekstra kort og spiller kaninfotens omkamp. `relic=<id>` virker for de nye relikviene, men da betaler boten ingen pris.
- **Balansesjekk:** 100 løp på Normal, først til 3, hovedveien, seed 3000–3099, slik som i 10aa. Uten relikvier vinner boten fortsatt 17 %.

| Relikvie | Første måling | Endring | Etter | Mot ingen relikvie |
|---|---|---|---|---|
| Ingen relikvie | 17 % | | 17 % | |
| Lucky Rabbit's Foot | 31 % | ingen | 31 % | +14 |
| Magic Sponge | 27 % | ingen | 27 % | +10 |
| Spare Kit | 26 % | ingen | 26 % | +9 |
| Captain's Armband | 16 % | 5 → 10 sekunder | 22 % | +5 |
| Rusty Trophy | 33 % | ingen | 33 % | +16 |
| Golden Boot | 35 % | skudd 30 % → 25 %, villere pasninger | 33 % | +16 |

- Målet var omtrent +8 til +15 prosentpoeng for de sjeldne. Bossrelikviene kan være sterkere, men har en risiko.
- Captain's Armband var for svak med 5 sekunder, så den varer nå i 10. Den ligger fortsatt litt under målet (+5), men innenfor støyen. Boten løper bare rett mot mål, så den får lite ut av ekstra fart. Den kan gjøres sterkere hvis ekte spilling viser det samme.
- Golden Boot var den sterkeste. Den gir nå 25 % i stedet for 30 % hardere skudd, og pasningene er enda villere. Boten passer nesten aldri, så ulempen viser seg lite i målingene. En ekte spiller vil merke den mer.
- Rusty Trophy har ingen ulempe i målingen, fordi et tap allerede avslutter et sololøp i dag. Ulempen betyr noe først når kartet får liv. Boten betaler heller ingen pris med `relic=`, så et ekte løp er litt tøffere.
- Støyen på 100 løp er omtrent ±5 prosentpoeng.
- Testene ligger i `tests/test_relics.gd`, `tests/test_relic_hooks.gd`, `tests/test_relic_hud.gd` og `tests/test_controls.gd`.

## 10ad. Balansesjekk med kart og liv

100 løp per oppsett, først til 3, seed 3000–3099. Før kartet vant boten 39 % på Normal.

| Oppsett | Mestere |
|---|---|
| Baby, tilfeldig rute | 100 % |
| Normal, tilfeldig rute | 61 % |
| Normal, trygg rute | 67 % |
| Normal, grådig rute (tøffe kamper) | 50 % |
| Normal, Heat 1 / 3 / 5 | 49 % / 41 % / 38 % |
| Hardcore, tilfeldig rute | 16 % |

- To liv gjør Normal mye lettere. Fysio før finalen gir ofte livet tilbake.
- Tøffe kamper vinnes 67 % av gangene, men den grådige ruten lønner seg ikke for boten ennå.
- Ingen tall er endret etter denne målingen.

## 10ae. Penere kart og ny balanse

- Nye kartikoner tegnet med samme blekkstil som relikviene: kamp, tøff kamp, brennende kamp, landsby, telt, fysio, kiste, derby, finale og et hake-stempel for stopp du har besøkt (`tools/map/map_icons.py`, `map/icons/`).
- Kartet har fått papir med fibre, brente kanter, flekker og bretter (`map/paper.gdshader`), skygger under stoppene, glød på stoppene du kan gå til og en fjær som driver over kartet.
- Fysio gir ikke liv tilbake lenger, bare behandler skader eller gir massasje.
- En vunnet tøff kamp gir en gratis sjelden relikvie og en Epic-oppgradering. En brennende gir en gratis sjelden relikvie og en Legendary-oppgradering.
- Ny måling (100 løp, Normal): tilfeldig rute 57 %, trygg 67 %, grådig 56 %. Boten bruker sjeldne relikvier dårlig, så den grådige ruten er nok bedre for en ekte spiller enn tallene viser.

## 10af. Finalen er sesongens sterkeste lag

- Finalen er alltid like vanskelig, uansett hvilken rute du tok (bare singleplayer): fart og fraspark +10 %, sikting +35 %, keeper +45 %, taklinger 20 % lengre.
- Ruten endrer ikke finalen. Det er belønningene fra tøffe kamper som skal gjøre deg sterk nok.
- Kartet sier: sesongens sterkeste lag, bli sterk på veien.
- En kort prøve der finalen ble mykere jo flere tøffe kamper du vant, ble tatt bort igjen.
- Måling (100 løp): Baby 95 %, Normal 45 % (trygg 55 %, grådig 49 %), Hardcore 11 %. Boten vinner rundt 73 % av finalene både med trygg og grådig rute, så belønningene fra tøffe kamper gjør ennå lite for den.

## 10ag. Driblingen holder ballen

- Tung touch (Skull og Hound) mistet ballen så lett at de ikke var verdt å bruke. Nå:
  - ballen ligger nærmere: 1,0 m i stedet for 1,1 m, mindre puff og mindre slingring;
  - når du snur tilbake mot ballen, rekker spilleren 1,2 m lenger og hekter ballen med seg, slik som i FIFA (`HOOK` i match.gd).
- De skyver fortsatt ballen foran seg på rett linje, men mister den ikke når de snur.

## 10ah. Triks: oppgraderinger som endrer reglene

- Spillet var litt kjedelig: nesten alle belønninger var små prosenter (+4 % fart, +8 % skudd) som du ikke merker i kampen. Nå finnes det **triks**: kort som endrer en regel i stedet for et tall, slik kortene i Slay the Spire endrer hvordan du spiller.
- Etter en vunnet kamp er det siste av de tre kortene et triks så lenge du har færre enn fire. Etter det kommer et triks bare av og til (40 %).
- Triksene hører til tre familier som virker sammen. Har du allerede et triks fra en familie, blir den familien tilbudt mye oftere (som i Slay the Spire). Alt følger seeden.
- Tar du samme triks igjen, blir det **Triks II**: halvparten sterkere. En vunnet tøff kamp gir et triks som er II med en gang.
- Triks gjelder bare ditt lag, som relikviene. Motstanderen får aldri noen, heller ikke i flerspiller.
- Triks-kortet har ramme i familiens farge (Kaos rødoransje, Tiki-taka grønn, Kanon gull), familiemerke og regelen i vanlige ord.
- I kampen ser du når et triks slår til: navnet spretter opp over spilleren, og familien har sin egen effekt og lyd:
  - Kaos: en ring av støv og et lite rist i kameraet, et tungt dunk og publikum som sier «oof».
  - Tiki-taka: en grønn stripe etter pasningen og en lys klimpring som går opp i tone for hver pasning på rad. Metronom viser telleren over spillerpanelet.
  - Kanon: flammer bak ballen, et smell og et sus.

| Triks | Familie | Regel (II: sterkere) |
|---|---|---|
| Bulldoser | Kaos | Vinn ballen i en takling og løp videre: ingen kan ta deg på 1 s (II: 1,5 s og raskere). |
| Haug-på | Kaos | Hver motstander du slår ned: laget løper 10 % fortere i 2,5 s, opptil 3 ganger (II: 3,75 s). |
| Sjokkbølge | Kaos | En glidetakling som treffer slår også ned andre motstandere innen 2 m (II: 3 m). |
| Beinrangling | Kaos, bare Skull | Skulls Dash slår ballen løs fra den han løper forbi (II: slår ham ned også). |
| En-to | Tiki-taka | Spill pasning og få den rett tilbake innen 2 s: skuddet er fulladet med en gang (II: 3 s). |
| Metronom | Tiki-taka | Hver pasning på rad: +3 % skuddkraft, opptil 5, til du mister ballen (II: +4,5 %). |
| Gjennombrudd | Tiki-taka | Pasning fremover til en som løper: ballen går foran ham og han får et lite rykk. |
| Feiende keeper | Tiki-taka, keeper | Keeperen legger ballen ned og dribler ut av feltet (II: helt til midtstreken). |
| Langskudd | Kanon | Mål skutt utenfra feltet teller dobbelt (II: de skuddene er også 15 % hardere). |
| Skru | Kanon | Ladde skudd skrur rundt keeperen, og han reagerer senere. |
| Retur | Kanon | Annenhver redning spretter tilbake til skytteren (II: hver redning). |
| Tungeskudd | Kanon, bare Zazzo | En ball Zazzos tunge fanger nær deres halvdel blir spyttet rett mot mål (II: fra hvor som helst). |

- Tungeskudd er knyttet til Zazzo, fordi det er han som har tungen (Inky har Snatch).

### Balanse (100 løp, Normal, først til 3, tilfeldig rute, seed 3000–3099)

| Måling | Mestere |
|---|---|
| Før triks | 47 % |
| Første versjon av triksene | 67 % |
| Første trimming | 57 % |
| Etter trimming (nå) | 56 % |

- Boten tar triks som passer familiene den har, og spiller litt etter dem slik en spiller ville: flere pasninger med Tiki-taka, en-to, langskudd, Skulls Dash mot ballføreren, glidetakling med Sjokkbølge.
- Trimmet etter første måling: Haug-på 15 % → 10 % og 3 s → 2,5 s, Metronom +4 % → +3 % og maks 5 pasninger, Gjennombrudd mindre rykk, Skru gir keeperen litt mer tid. Langskudd teller nå fra utenfor feltet (fra egen halvdel skjedde nesten aldri), og Tungeskudd virker uansett hvilken vei Zazzo ser.
- Slik slo triksene til per kamp der boten hadde dem: Metronom 18,5, Haug-på 11,8, Skru 11,3, Gjennombrudd 10,3, Bulldoser 9,4, Sjokkbølge 5,1, Beinrangling 4,9, Retur 4,1, En-to 2,8, Tungeskudd 2,4, Feiende keeper 0,4 og Langskudd 0,3 (doble mål).
- Løp der flest triks var fra én familie: Tiki-taka 22 av 35 mestere (63 %), Kaos 15 av 26 (58 %), Kanon 19 av 36 (53 %).
- Tiki-taka er den sterkeste familien for boten, mest fordi den spiller flere pasninger da. Målt før siste trimming: med like få pasninger som ellers vant Tiki-taka-løp 62 % i stedet for 70 %, og alt samlet 52 %.
- Langskudd og Feiende keeper slår sjelden til. De er med, men er de svakeste triksene nå.

## 10ai. Musikk i stedet for susing

- Susingen var en publikumslyd av ren støy som gikk i loop hele tiden, også i menyene. Den er fjernet.
- Egen musikk, uten jevn støy. Menylåten lages av `tools/music/music.py`, kamplåten av `tools/music/street.py`:
  - `music/menu.wav` (90 s): rolig havnevals til menyer og kart.
  - `music/match.wav` (137 s, 112 slag i minuttet): Gatefotball. Bassen bærer låten, og det som ligger oppå, byttes hver åttende takt.
  - `music/crowd.wav` (69 s): fotballaget oppå, i takt: tromme, klapping, messing og sang. Det skrus bare opp ved mål, redninger, skudd og litt ved angrep nær mål. I botkamper er det stille rundt 60 % av tiden og høyt rundt 3 %.
  - `music/ultras.wav` (69 s): ultras ved kampstart. Fire takter bygger opp med trommer, klapping og horn, så synger hele svingen. Spilles rundt 19 s ved avspark, 9 s etter pause, 7 s etter mål du scorer og 14 s ved sudden death.
- I pause, og når et annet vindu er fremst, går musikken ned til 30 % og publikum forsvinner.
- Låtene glir over i hverandre ved avspark og slutt.
- Jubelen ved mål er mørkere og mykere.
- Ny test: `tests/test_music.gd`.

## 10aj. Timing: gullsone, takling og «PERFECT!»

- Skudd: måleren har en gullsone på rundt et kvart sekund. Slipper du i gull, blir skuddet 12 % hardere, og keeperen ser det senere. Slipper du før, er det bare mykere. Holder du for lenge, blir det gradvis villere: først utenfor, så over.
- Målt mot keeper fra 14 m: halvt ladet 41 % mål, gull 55 %, litt for lenge 21 %, altfor lenge 0 %.
- Takling: tett på er perfekt og gir ball, et lite forsprang og fart. Litt lenger unna gir bare ball. På strak fot blir ballen løs. Treffer du ingenting, er du ustø i 0,55 s (0,8 s etter en glidetakling).
- «PERFECT!» med klokkelyd ved perfekt skudd, takling, volley og heading. «LOOSE BALL», «MISSED» og «HELD TOO LONG» forklarer resten.
- Gjelder bare spilleren du styrer. Datamaskinen spiller som før.
- Triksene følger med: One-two gir måleren rett i gull, og Curler virker oppå et perfekt skudd.
- Boten med gull på 4 av 10 skudd (100 løp per grad): Baby 97 %, Normal 47 %, Hardcore 19 %.
- Ny test: `tests/test_timing.gd`. Boten har fått valget `gold=<0..1>`.

## 10ak. Sesongen lagres

- Sesongen lagres mellom kampene og ved hvert stopp på kartet (`run/save.gd`, fil `user://season.sav`).
- Startskjermen får CONTINUE øverst når en sesong venter, og PLAY RUN blir til NEW RUN.
- Går du ut midt i en kamp, starter kampen på nytt fra avspark. Et tap er lagret med en gang.
- Pause i en sesong har fått «Save and leave», som går til startskjermen.
- Lagringen slettes når sesongen er over. En ødelagt fil gir bare ingen CONTINUE.
- Startskjermen sier ikke lenger «No second chances».
- Ny test: `tests/test_save.gd`.

## 10al. Curler, langskudd og 1 mot 1

Etter en spilletest der én kamp endte 20-1 på langskudd, mens 1 mot 1 nesten aldri ga mål. Tallene er perfekte skudd alene mot keeper.

- Curler startet rett mot keeperen. På kort hold rakk ikke ballen å svinge, så 1 mot 1 ga 0 til 3 % mål fra 4 til 9 m. Nå svinger skuddet utenfra og inn mot hjørnet, og på kort hold går det rett.
- Langskudd mister kraft fra 19 m, og fra 33 m er de på sitt svakeste. Keeperen ser dem også tidligere. Fra 38 m med Curler II og 30 % ekstra kraft: 46 % mål før. Med 60 % ekstra kraft: 2 % nå.
- Curler gir ikke lenger keeperen senere reaksjon oppå et perfekt skudd, bare den beste av de to.
- Keeperen trenger 0,3 s på å bre seg ut etter at skuddet går. 1 mot 1 i fart, uten triks: 4 m 23 til 52 %, 6 m 60 til 84 %, 9 m 68 til 75 %. Gjelder begge lag.
- Curler er fortsatt bedre enn et vanlig skudd fra 12 til 20 m (12 m: 75 mot 62 %).

## 10am. Lag med en plan, en tøffere finale, og ting som kan knuses

**Planer.** Alle lag fra kamp 2 har en plan, og den blir sterkere for hver kamp til og med kamp 5. Du får vite den på kartet og ved avspark, sammen med hvordan du slår den. Baby Mode møter lagene uten plan.

- Hunters: to jager ballen samtidig. Spill den før de kommer.
- Closed Doors: de stiller seg i veien for pasningene. Før ballen selv.
- Sharpshooters: harde skudd, litt lengre unna. Gå tidlig på dem.
- One Touch: ballen ligger aldri stille. Vent på pasningen og bryt den.

**Finalen.** Gull Harbour Crew jager i par, stenger pasninger, og keeperen heller mot hjørnet du skyter oftest i. Bland skuddene.

Boten vinner nå 33 av 100 sesonger på Normal (55 før) og 58 % av finalene (81 % før). Baby 97, Hardcore 3 (16 før).

**Ting som kan knuses.** Et hardt skudd mot kanten av banen slår et reklameskilt skjevt, og det neste knuser det i to. Veldig harde skudd knuser det med en gang. Bitene blir liggende til neste kamp. Hjørneflagg flyr når ballen eller en spiller i fart treffer dem. Dette påvirker ikke spillet.

## 10an. Keeper som holder ballen, ti Heat og ryddigere menyer

Etter en ny spilletest: motspilleren sto foran keeperen og skjøt til det ble mål.

- **Første harde skudd** kan fortsatt gi retur. **Skudd nummer to og videre** i samme angrep holder keeperen, og han rekker litt lenger for hver redning (`SIEGE`, `SETTLE` i `match.gd`). Etter fem rolige sekunder begynner det på nytt. Regelen gjelder begge keeperne.
- **Utkastet:** ingen motspiller kan ta ballen de første 0,4 sekundene (`THROW_SAFE`). Keeperen velger den som har mest plass, og løfter ballen over den som står i veien. Den som tar imot, får et øyeblikk til å snu seg.
- Motspillerne presser ikke lenger en keeper som har ballen i hendene. De løper hjem og markerer.
- Målt med én motspiller alene mot keeperen din, 150 forsøk per avstand: mål på retur gikk fra 50 til 28 % på 5 m, 43 til 14 % på 8 m og 32 til 10 % på 12 m.
- **Heat går nå til 10** (før 5). Uten Heat er motstanderne litt tregere, spiller bare en del av planen sin, og finalen holder igjen. Planene kommer for fullt på Heat 2 og 8, finalen på Heat 5, og Heat 10 koster et liv.
- Boten på Normal, 100 sesonger hver: Heat 0 vinner 72, Heat 3 51, Heat 5 32, Heat 7 28 og Heat 10 4. Før vant den 33 uten Heat.
- **Run History og Controls** ligger foran figurene på startskjermen.
- Ny test: `test_siege.gd`. `test_flow.gd` spiller videre etter pause, så den rekker å se alle bevegelsene.

## 10ao. Seks nye stadioner, hver med sin egen regel

Kamp 1 spilles hjemme i landsbyen og finalen på kaia, som før. Kampene mellom går på fire av seks nye baner. Hvilke det blir, avgjøres av sesongens nummer, og ingen bane kommer to ganger i samme sesong. Regelen gjelder likt for begge lag.

- **Dusty Dunes:** ørken med pyramider, kameler og ribbein langs banen. Ballen stopper fortere i sanden.
- **Hot Rock:** vulkan og svart stein. Du løper 20 % fortere over de glødende sprekkene, men mister ballen lettere der.
- **Rooftop Nine:** blå bane på et hustak i solnedgang. Nettinggjerdet gir ballen nesten all farten tilbake.
- **Crater Park:** månen. Halv tyngdekraft, så høye baller henger lenge.
- **Cold Corner:** is. Alle sklir, og ballen ruller langt. Den som har ballen, har litt bedre feste, så ingen mister den bare av å snu.
- **The Bog:** gjørmehull som bremser spillerne og stopper ballen.
- Figurene er i den gamle stilen. Alt nytt er tegnet med samme penn som landsbyen, og hver bane har egne reklameskilt som kan knuses.
- Været følger banen: snø bare på isen, regn på taket og i myra, og ikke noe vær på månen.
- Banen står på kartet, i laboratoriet og i teksten før avspark.

Boten vinner like ofte som før de nye banene (100 sesonger hver): 69 mot 72 på Heat 0, og 36 mot 32 på Heat 5.

Filer: `run/venues.gd` (reglene), `stadium/worlds.gd` (farger og ting), `stadium/worlds.py` (tegner `worlds.png`), `stadium.gd` og `ground.gdshader`. Test: `tests/test_venues.gd`.

## 10ap. Tre akter, hver med sin bane, sitt kart og sin boss

En sesong er nå tre akter med tre kamper hver, altså 9 kamper i stedet for 6. Hver akt spilles på én av to faste baner, og sesongens nummer avgjør hvilken.

| Akt | Enten | Eller | Boss |
|---|---|---|---|
| 1 | Dusty Dunes | The Bog | Thorn City (Spike) eller The Slow Coaches (Rocket) |
| 2 | Hot Rock | Cold Corner | The Eruption (Chilli) eller The Avalanche (Yeti) |
| 3 | Rooftop Nine | Crater Park | Finalen på kaia mot Gull Harbour Crew |

- **Kartet:** hver akt har sitt eget ark med farger og ting fra banen. Bossen står stor øverst fra første stund, og merkelappen forteller hvordan du slår den. Neste akt vises ikke før du er der.
- **Lagene:** hver bane har fire egne lag. To står på veien, og to er de tøffe kampene. Ingen lag kommer to ganger i en sesong.
- **Spike:** kaktus i mål. Ballen setter seg fast, så han gir aldri retur. Han er treg på beina og bruker tid på å få ballen løs.
- **Rocket:** den tregeste sneglen i ligaen, til han tenner raketten. Da farer han rett fram og velter alle i veien.
- **Før en boss** kommer en skjerm med laget, banen, hvordan du slår dem og hva du får.
- **Etter en boss:** vinner du, får du et tapt liv tilbake. Vinner du eller spiller uavgjort, velger du en relic. Overgangsvinduet åpner uansett.
- **Derbyet** er borte, for bossene har tatt plassen. En lagret sesong fra før kan ikke fortsettes.
- Sesongen starter ikke lenger på landsbybanen. Den brukes fortsatt i Quick Match.

Boten (100 sesonger hver): 63 vinner på Heat 0 (69 før) og 20 på Heat 5 (36 før). Tap per møte på Heat 0: Spike 4 av 52, Rocket 7 av 48, Chilli 2 av 50, Yeti 15 av 39, finalen 1 av 64. Yeti på isen er altså fortsatt den tøffeste, og finalen er lett for den som kommer dit på Heat 0 (16 av 36 på Heat 5).

Filer: `run/venues.gd` (parene), `run/map.gd`, `run/opponents.gd` (lagene), `run/run.gd`, `map_screen.gd` (temaene), `intro.gd`, `tools/figures/oddball_bosses.py` (Spike og Rocket). Test: `tests/test_acts.gd`.

## 10aq. Cinder, Wally, Bandit og Zorb

Fire nye karakterer, én til hver bane i akt 2 og 3. De er tegnet i den gamle stilen, og du møter dem bare som motstandere.

| Hvem | Hvor | Triks | Svakhet |
|---|---|---|---|
| **Cinder**, vulkanen | Boss på Hot Rock | Skyter hardere jo lenger ballen er hos Cinder. Etter ett sekund brenner skuddet gjennom alle unntatt keeperen. Gnistene viser hvor varmt det er. | Koker over etter 2,5 sekunder og mister ballen |
| **Wally**, hvalrossen | Boss på Cold Corner | Kaster seg på magen, sklir 15 meter og velter alle i veien | Kan ikke svinge, og blir liggende hvis han bommer |
| **Bandit**, vaskebjørnen | Rooftop Nine | Tar ballen fra deg uten å takle | Lett: ligger 70 % lenger når han blir veltet. Får ikke ballen fra en keeper |
| **Zorb**, romvesenet | Crater Park | Løfter ballen over alle og ned til en medspiller | Svakt skudd |

- Cinder har tatt over laget til Chilli, og Wally laget til Yeti. Yeti står fortsatt i mål på isen.
- Bandit og Zorb er med på tre av fire lag på sin bane, så du møter dem i hver sesong.

Boten (100 sesonger hver): 66 vinner på Heat 0 (63 før) og 27 på Heat 5 (20 før). Tap per møte på Heat 0: Cinder 5 av 50 og Wally 5 av 39 (Yeti hadde 15 av 39).

Filer: `tools/figures/oddball_worlds.py` (tegningene), `characters/roster.gd`, `match.gd` (`heat`, `boil_over`, `beam`), `brain.gd`, `figure.gd` (mageskliingen), `run/opponents.gd`. Test: `tests/test_acts.gd`.

## 10ar. Kartet i penselstreker

Ikonene på kartet er nå enkle penselstreker i én farge, og papiret synes mellom strekene. Forslaget med små figurer med ansikt ble forkastet.

| Sted | Tegn | Farge |
|---|---|---|
| **Match** | Fotball | Brun |
| **Tough match** | Sint ball med horn. Den brennende har flammer rundt seg | Rød, oransje når den brenner |
| **Village** | Hus | Grønn |
| **Mystery tent** | Spørsmålstegn | Oker |
| **Physio** | Kors | Blågrønn |
| **Treasure chest** | Kiste | Lilla |

- Bossen på toppen er tegnet på samme måte, bare stor: Spike, Rocket, Cinder, Wally og Docker i finalen. Strekene er hentet rett fra hodene deres.
- Finalen viser Docker i stedet for våpenskjoldet.
- LEGEND ligger på en papirlapp i samme farge som kartet, så strekene synes der også.
- Sirklene og skyggene bak ikonene er borte.

Filer: `tools/map/map_icons.py` (ikonene), `tools/map/boss_strokes.gd` (bossene), `map/icons/`, `map_screen.gd`.

## 10as. Lengre akter og svakere vind

Aktene føltes korte, og vinden var for tydelig på noen baner.

- Hver akt har nå fire kamper i stedet for tre, så en sesong er tolv kamper. Kartet i hver akt har åtte etasjer i stedet for seks: tre ganger kamp og stopp, så skattekiste og boss.
- Tolv nye lag, to til hver bane. Seks lag per bane gjør at ingen lag dukker opp to ganger i en sesong, heller ikke i de tøffe kampene.
- Motstanderne vokser over tolv kamper i stedet for ni.
- Vinden tegnes med 16 tynne streker som toner ut i endene, mot 40 tykke før. De er svakest på taket, der hvitt på mørkeblått syntes best. Flagg, gress og skyskygger rører seg også roligere. Selve vinden dytter ballen like mye som før.
- Tåka på kartet dekker ikke lenger haka på bossen.
- Nye spillere får en ny første sesong, for den gamle hadde ikke lenger regn og vind.
- En lagret sesong fra før passer ikke til det nye kartet, så den kan ikke fortsettes.

Boten (100 sesonger hver): 63 vinner på Heat 0 (66 før) og 19 på Heat 5 (27 før).

Filer: `run/venues.gd`, `run/run.gd`, `run/opponents.gd`, `run/save.gd`, `sky.gd`, `stadium.gd`, `map_screen.gd`, `setup.gd`.

## 10at. Keeperen dribler, pasninger dit du sikter, og løp i rom

**Keeperen.** Du styrer din egen keeper når han har ballen.

- I feltet har han ballen i hendene, og ingen kan ta den. Går han ut av feltet, eller holder den i mer enn seks sekunder, ligger den ved beina.
- Ved beina kan han drible hele banen, men også miste ballen. Da løper han hjem, og du får en utespiller.
- Rører du ingenting i tre sekunder, kaster han ut ballen selv, som før.
- Trikset Sweeper Keeper gir nå fart i stedet: 15 % raskere med ballen ved beina, 25 % på nivå II.

**Pasninger og innlegg.** Retningen du styrer i bestemmer hvem som får ballen. Før talte avstanden så mye at en annen kunne få den. En hvit stiplet ring viser mottakeren før du slår.

**Løp i rom.** Hold inne innlegg, så løper den du sikter på mot det ledige rommet. En stiplet linje viser hvor.

- Slipp knappen, og innlegget går dit han er på vei. Trykk pasning i stedet for å spille ballen langs bakken.
- Han fortsetter løpet selv til ballen kommer. Du kan trykke skudd for å avslutte på første touch.
- Et kort trykk er et vanlig innlegg, som før.

Boten (100 sesonger hver) vinner 55 på Heat 0 og 36 på Heat 5. Den bruker den nye siktingen, men verken keeperen eller løpene, så hvor sterke de er må prøves av en spiller.

Filer: `match.gd`, `brain.gd`, `main.gd`, `hud.gd`, `run/tricks.gd`, `run/relic_hooks.gd`, `tests/test_steering.gd`.

## 10au. Verdt å vinne, og ti forskjellige evner

**Når du vinner sesongen.**

- Pokalen løftes av kapteinen, med laget ditt rundt, konfetti og fanfare. Under står pokaler, seire, uavgjort, tap, mål og Heat.
- Så velger du én av lederne på veien din: bossen i akt 1, bossen i akt 2, den lokale i akt 3 (Bandit eller Zorb) eller Docker fra finalen.
- Den du velger blir med i klubben for alltid. Du kan velge den som kaptein, og den dukker opp i draften, landsbyen og overgangsvinduet.
- Det er sju å samle. Baby Mode gir pokal, men ingen ny spiller.
- En kaptein fra klubben har ikke sin egen relic, og får derfor en vanlig en.
- Pokaler fra før teller med. Klubben lagres i samme fil som Heat.

**Ingen like evner.** Tre par hadde samme evne. Nå har alle ti utespillerne hver sin.

| Karakter | Før | Nå |
|---|---|---|
| **Skull** | Dash, som Gull | **Slippery Bone:** legger et bein på gresset. Den første motstanderen som tråkker på det, sklir og mister ballen. To kan ligge ute samtidig |
| **Hound** | Snatch, som Inky | **Fetch:** med ballen sparker han den langt fram og løper etter. Uten ballen roper han på den: en løs ball ruller til ham, og en medspiller sender den |
| **Moth** | Leap, som The King | **Moth Dust:** en støvsky i fire sekunder. Motstandere i den går halvt så fort og kan ikke takle |

- Trikset Bone-rattle følger Skull: den som sklir på beinet, drar med seg motstanderne rundt.
- Motstanderne bruker de nye evnene også.

Boten (100 sesonger hver) vinner 49 på Heat 0 (55 før) og 23 på Heat 5 (36 før). Den bruker beina og støvet enkelt og Fetch nesten aldri, så tallene sier mest om motstanderne.

Filer: `victory.gd`, `run/club.gd`, `match.gd`, `ball_view.gd`, `characters/roster.gd`, `run/relic_hooks.gd`, `run/tricks.gd`, `setup.gd`, `select.gd`, `sound.gd`, `main.gd`, `tests/test_club.gd`, `tests/test_specials.gd`.

## 10av. Ny Docker, to nye bosser og en finale ingen varsler om

**Finalen er hemmelig.** Akt 3 slutter nå med en egen boss, og alt ser ut som om det er siste kamp: «Match 12 of 12», og kartet stopper der.

- Vinner du, kommer pokalen ned til kapteinen. Så flyr måkene inn, tar pokalen og dekker hele skjermen. Når de er borte, står du på kaia, kassene lander og Docker faller ned fra himmelen.
- Deretter får du oppgraderingen og en relic for bossen du slo, og så er det rett på finalen.
- Taper du mot bossen i akt 3 og har liv igjen, spiller du mot den på nytt. Den må slås.
- Et trykk hopper fram til Docker. Han kan ikke hoppes over.

**Tre nye å møte, hver med egen evne.** Alle kan bli med i klubben, så nå er det ni å samle.

| Karakter | Hvor | Evne |
|---|---|---|
| **Docker** (tegnet på nytt) | Finalen | **Special Delivery:** en kasse fra krana lander på motstanderen. Ringen på bakken varsler. Kassen blir liggende i fem sekunder |
| **Blorg** | Boss på månen | **Warp:** forsvinner og dukker opp sju meter lenger fram med ballen, eller foran den som har den |
| **Grim** | Boss på taket | **Stone Form:** blir til stein i 0,9 sekunder. Ingen tar ballen, skudd stopper, og den som løper inn i ham, faller |

- Docker er nå mørk og bred, med øyelapp, gulltann, tau og krankroker. Han har med seg tre vanlige måker i stedet for tre kopier av seg selv.

Boten vinner 57 av 100 sesonger på Heat 0 (49 før) og taper 4 av 61 finaler. I første forsøk tapte den aldri mot Docker, så laget hans ble raskere og skarpere, og Heat 0 ble litt lettere på veien dit. På Heat 5 vant den 29 av 100, målt rett før Grim ble gjort litt sterkere og Blorg litt svakere.

Filer: `invasion.gd`, `match.gd`, `run/run.gd`, `run/map.gd`, `run/opponents.gd`, `run/heat.gd`, `characters/roster.gd`, `harbour_view.gd`, `ball_view.gd`, `map_screen.gd`, `main.gd`, `tools/figures/oddball_more.py`, `tools/figures/oddball_worlds.py`, `tests/test_final.gd`.

## 10aw. Bosslagene kler seg som sjefen sin

Før var det bare måkelaget som så ut som ett lag. Nå har alle sju bosslagene egne klær og en egen draktfarge.

| Lag | Klær | Draktfarge |
|---|---|---|
| **Thorn City** (Spike) | Kaktuslue med blomst | Rosa |
| **The Slow Coaches** (Rocket) | Racinghjelm med øyne på stilk, sneglehus med rakett | Lilla |
| **The Eruption** (Cinder) | Vulkanhatt som ryker, sotete kropper | Oransje |
| **The Avalanche** (Wally) | Boblelue, litt frost på kroppen | Rød |
| **The Gargoyles** (Grim) | Horn, mose og steinvinger, kropper av stein | Mosegrønn |
| **The Mothership** (Blorg) | Hjernelue med øyne på stilk og stiv krage, grønnlig hud | Romgrønn |
| **Gull Harbour Crew** (Docker) | Sjømannslue. Bare Docker har hjelm | Refleksgul |

- Klærne er bare til pynt: lagene spiller som før, med de samme spillerne.
- Ringen under motstanderne og navnet på tavla er fortsatt rødt, så du ser hvem som er hvem.
- Laget ditt og de vanlige motstanderne er som før.

Filer: `looks/gear.gd`, `figure.gd`, `run/tint.gd`, `main.gd`, `intro.gd`, `invasion.gd`, `tools/figures/oddball_gear.py`, `tests/test_gear.gd`.

## 10ax. Stiler med personlighet, relics du låser opp, og opplæring

**Stilene** har nå tydelige styrker og svakheter, og kortet viser dem som streker for taklinger, pasninger, langpasninger, skudd og fart.

| Stil | God på | Dårlig på |
|---|---|---|
| **Sunday League** | Ett ekstra bytte når du signerer spillere | Ingenting, men heller ikke best på noe |
| **Bruisers** | Harde taklinger, raske langpasninger, 25 % hardere headinger | Trege korte pasninger, litt svakere skudd, treg i starten |
| **Counter Punch** | Hele laget løper 12 % fortere i 3 s etter at dere vinner ballen | Løper 3 % saktere ellers. Pasningene blir trege etter 6 s med ballen (før 8 s) |
| **Tiki-Taka** | Hver pasning på rad gjør neste pasning og skudd raskere | Svake taklinger, svakere skudd fra over 20 m |

- Motstandere med samme stil følger de samme reglene.
- Stilkortene har levende figurer: Tiki-Taka danser, Bruisers tramper og er sinte, Counter Punch bokser, og Sunday League gjesper.
- **Hver stil har sin egen Heat.** Heaten du hadde fra før gikk til stilene du har vunnet med.

**Åtte nye relics** låses opp ved å spille, to for hver stil. Slå bossen i act 1 med stilen for den første, og bossen i act 2 for den andre. Det teller ikke i Baby Mode. En relic du nettopp låste opp er alltid blant de tre neste du velger mellom, og etterpå kan den dukke opp med alle stiler. Sesonger som er vunnet før teller også.

| Relic | Stil | Hva den gjør |
|---|---|---|
| Battering Ram | Bruisers | Hvert 12. sekund: sprint med ballen, og den første du løper på faller |
| Air Horn | Bruisers | Headinger og volleyer er 35 % hardere, og keeperen reagerer sent |
| Boxing Glove | Counter Punch | Vinn ballen: i 4 s er neste skudd fulladet med en gang |
| Race Flag | Counter Punch | Når keeperen din får ballen løper hele laget 20 % fortere i 4 s |
| Springy Laces | Tiki-Taka | Den som slår en pasning løper 30 % fortere i 1,5 s |
| Disco Ball | Tiki-Taka | Fire pasninger på rad: keeperen deres faller ved neste skudd |
| Newspaper Pads | Sunday League | Spillerne dine reiser seg dobbelt så fort |
| Lucky Socks | Sunday League | Det første målet ditt i hver kamp teller dobbelt |

**Opplæring** (`lesson.gd`): første kamp viser ett tips om gangen, og tipset følger spillet. Klokka står stille og motstanderen løper saktere til du er ferdig. Du kan hoppe over fra pausen, og spille den igjen fra «Learn to play» på startskjermen.

**Målt med boten** på Heat 0 (60–100 sesonger hver, så tallene kan bomme med 5–7 prosentpoeng):

- Vunne sesonger: Sunday League 61 %, Bruisers 62 %, Tiki-Taka 59 %, Counter Punch 73 %. I første utkast var det 38 % for Bruisers og 79 % for Counter Punch.
- Heat 5: 35 av 100.
- Med bare én av de nye relicsene gjennom hele sesongen: 40–60 % seire, mot 52 % uten relic. Battering Ram ga 75 % i første utkast og er dempet til 58 %.
- Boten header nesten aldri og bygger ikke pasningsrekker med vilje, så Air Horn og Disco Ball må prøves av et menneske.

Rettet på veien: en ball som ble vunnet helt inne ved sidelinja kunne ligge 20 cm utenfor banen et øyeblikk.

## 10ay. Bare kamper på tid

Mål som teller dobbelt (Lucky Socks, Long Range) var for sterke når det bare trengtes tre mål for å vinne. Derfor er «First to 3» og «First to 5» borte.

- **Alle kamper er to omganger på 60 sekunder.** Før var det 90 sekunder per omgang, eller først til 3 med et tak på 3 minutter.
- **Står det likt, uansett stilling, blir det overtid, og første mål vinner.** Det gjelder også Quick Match.
- Finalen: banen snur etter 0:40 og 1:20, ikke lenger etter mål.
- Half-time Orange virker nå alltid fra pausen.
- «Ready» viser bare vanskelighet og Heat. Merket «Warm-up» ligger ikke lenger over lagnavnet.
- En sesong som var lagret før endringen, fortsetter med de nye reglene.

**Målt med boten:** rundt 7 mål i en kamp, og overtid i 6 av 100 kamper. Vunne sesonger er 65 av 100 på Heat 0 og 30 av 100 på Heat 5. Med bare Lucky Socks vinner den 70 % mot 60 % uten relic (60 sesonger hver, så usikkert).

## 10az. Stoppene på kartet er blitt ekte steder

Før åpnet alle stoppene den samme lilla skjermen med kort og tekst. Nå kommer du til et sted, og det som skjer, skjer med figurene dine.

- **Fysio:** den skadde ligger på benken mens to lagkamerater venter. Trykk OK, så blir skaden banket ut, og spilleren hopper ned og jubler. Er ingen skadet, blir det massasje. Fysioen er aldri en av dine egne.
- **Mystery-teltet:** laget går inn i teltet om natten. Inne sitter en spåkone med krystallkule. Gullsko lander foran spilleren, noen faller i et hull, neste motstander står i mørket med lysende øyne, en gammel trener lar laget løpe, eller en relic stiger opp av kula.
- **Kisten:** den rister og vil åpnes. Trykk OK, så spretter lokket opp, myntene flyr, og relicsene kommer ut én etter én.
- **Landsbyen:** et torg med tre boder. Hver bod har sin egen selger, og kapteinen din går bort til den du peker på. Tilbudet står under.
- **Tøff kamp:** de fem motstanderne tramper ut av tunnelen før avspark, med lagnavn og hva du får for å vinne.
- OK hopper over en scene som er i gang. Trykket som førte deg dit, hopper ikke over noe.
- Vanlige kamper går fortsatt rett til banen, og bossene har fortsatt sin egen skjerm. Hva stoppene gir, er ikke endret.

**For utviklere:** scenene ligger i `places.gd`, kulissene i `places/` (tegnet av `tools/places/props.py`), og testen er `tests/test_places.gd`. `place.live` er av i tester, og da går alt rett til resultatet. Boten godtar nå at bossen i act 3 spilles om igjen, slik reglene sier.

## 10ba. Relics for en situasjon, og en vekt som måler dem

Inspirert av artefacts i Tape to Tape: de beste virker i en bestemt situasjon, eller gir noe stort mot en ulempe. Navn, tegninger og tall er våre egne.

**Tolv nye**

| Relic | Type | Virkning |
|---|---|---|
| Dented Post | Vanlig | Skudd reddet eller i stolpen: laget løper 10 % fortere og skyter 20 % hardere i 6 s |
| Underdog Collar | Vanlig | Ligger du under: 10 % fortere og 15 % hardere skudd |
| First-aid Tin | Vanlig | Fysioen fikser alle skader på én gang, og massasje teller dobbelt |
| Chewed Die | Vanlig | Rull tre nye oppgraderingskort, én gang etter hver kamp (relic-knappen) |
| Snooze Button | Sjelden | Motstandere du slår ned, blir liggende dobbelt så lenge |
| Soggy Pretzel | Sjelden | Deres tre første skudd i hver kamp er 40 % svakere |
| Jukebox | Sjelden | Redder keeperen deres skuddet ditt, må laget hans danse i 1,5 s |
| Egg Timer | Sjelden | Siste 20 s av hver omgang, og overtid: 12 % fortere, og spesialene lader dobbelt så fort |
| Impatient Clock | Boss | Klokka går dobbelt så fort når du leder. Ulempe: 25 % fortere når de leder |
| Boil Wash | Boss | Laget krymper og løper 18 % fortere. Ulempe: 8 % svakere skudd, og taklinger holder deg nede lenger |
| Giant Porridge | Boss | Laget vokser: 25 % hardere skudd, tyngre taklinger, vinner høye baller. Ulempe: 3 % tregere |
| Photocopier | Boss | Alle oppgraderinger teller dobbelt. Ulempe: det gjør skadene også, og skuddene deres er 8 % hardere |

**Gjort om:** Gull's Feather (løs ball gir fart), Magic Wand (annenhver spesial er klar igjen med en gang) og Old Bone (den som mister ballen, løper fortere etter den). Før ga de noen prosent du ikke merket.

**Gjort sterkere:** Lucky Bucket, Lamp Glow, Magic Sponge, Captain's Armband, Race Flag, Springy Laces og Disco Ball (tre pasninger, ikke fire). Boxing Glove gjorde deg dårligere, fordi skuddet ble holdt for lenge. Det er rettet.

**Vekten:** `python tools/relics/scale.py GODOT 400` spiller 400 kamper med hver relic og sier hvor mange mål den er verdt. Mål: vanlig 0,1 til 0,9, sjelden 0,5 til 1,6, boss 0,7 til 2,2. Målingen har en usikkerhet på rundt 0,2 mål. Boten bruker sjelden spesialer, heading og pasninger på rad, så Golden Crown, Magic Wand, Hot Sauce, Air Horn, Disco Ball og Magic Sponge må vurderes av folk som spiller.

Hele sesonger på Heat 0: boten vinner 76 av 100 (før 65).

## 10bb. Alle beveger seg på sin måte

Før løp 8 av figurene helt likt, og 3 til delte bevegelse med noen andre. Nå har alle 21 sin egen
måte å løpe på, og de fleste har sin egen måte å vente på.

- **De med vinger bruker dem.** Gull, Moth og Grim flyr litt og løper litt om hverandre. Gull tar raske
  slag og glir, Moth flagrer urolig, og Grim klarer bare to tunge slag om gangen.
- **Med ballen løper de på bakken**, så det er lett å se hvem som har den.
- **Zorb** tar høye hopp nesten uten tyngdekraft, og lavere hopp med ballen. **Blorg** svever.
- Wally kaver seg fram på magen, Rocket kryper i bølger, Spike spretter som en hoppestokk, Agent Bill
  sniker seg, Bandit tripper, Zazzo vugger, Docker bærer en usynlig kasse og Cinder tramper.
- Alt dette er bare utseende. Fart, styrke og taklinger er som før.

Koden er `gait()`, `habit()` og `flutter()` i `figure.gd`. `tests/test_figure.gd` feiler hvis to figurer
løper likt.

### 10bc. Ny stilskjerm, ny hovedmeny og kapteinvalget på kontroller

- **Kapteinvalget:** Ned går nå til raden under. Før byttet det til Scout's Choice, så det så ut som du havnet i draften. Opp fra øverste rad går til de tre måtene å velge på, og der bytter du med høyre og venstre. A der oppe går ned til kortene og velger ingen. Musa kan også trykke på de tre måtene.
- **Stilskjermen:** Stilen du står på, spilles av laget i hele bakgrunnen. Sunday League holder ballen oppe på en søndagsbane, Bruisers takler og header, Counter Punch vinner ballen og løper banen lang, og Tiki-Taka slår ti pasninger på dansegulvet. Foran står navnet, styrkene, relicene og heat, og de fire stilene ligger som ansikter nederst.
- **Hovedmenyen:** De samme fire scenene går på rundgang bak menyen. Laget på Press Start er som før.
- Scenene tegnes av spillet selv i `showreel.gd`, så det er ingen videofiler. Hver scene er en liste i `REEL`: hvem som er med, hvor de løper, hvor ballen går og hva som skjer når.

### 10bd. Levende skjermer: spillere, tunnel, bosser, relics og oppgraderinger

- **Kaptein og signeringer:** Spilleren du står på, bruker evnen sin i bakgrunnen, også keeperne og bossene du har signert. Til venstre står evnen, tallene og taggene, og ansiktene du velger mellom ligger nederst. Det samme gjelder når du signerer i overgangsvinduet og i landsbyen.
- **Klar-skjermen:** De to lagene går inn i spillertunnelen fra hver sin side og stiller seg opp mot hverandre.
- **Bossene:** Hver boss kommer inn på sin egen bane før du får lese om laget. Spike vokser opp av sanden, Rocket kommer i full fart, Cinder kastes ut av vulkanen, Wally sklir inn på magen, Grim faller ned fra taket, Blorg stråles ned fra romskipet, og Docker kommer i en kasse. Et trykk hopper over, neste trykk starter kampen.
- **Relics, triks og oppgraderinger:** En film viser hva kortet gjør. Teksten, prisen og ulempen står til venstre, og kortene er små og ligger nederst. Reglene og prisene er uendret.
- Manusene ligger i `shows.gd`, banene og tingene i `arenas.gd`, platene i `plates.gd`, og `showreel.gd` spiller dem av. `tests/test_shows.gd` spiller alle filmene fra start til slutt.

### 10be. Ballen er sin egen ting

- **Føring:** Ballen er ikke lenger festet til foten. Figuren sparker den foran seg og løper etter: korte touch i vanlig fart, lange i full fart. Mellom touchene er det bare gresset som bremser den. Slipper du stikka, setter figuren foten på ballen.
- **Hitboks:** Ballen spretter av kropper, både medspillere og spillere som ligger nede. Er den fri, tar den som er nærmest, den uten å takle. Et skudd som treffer en forsvarer, blir en løs ball. Skudd fra eget lag går fortsatt gjennom medspillere.
- **Pasninger:** Mottakeren løper selv og møter ballen. Retningen du holder, bestemmer hvor førstetouchen triller, og hvor du sikter på et skudd på første touch.
- **Evner:** Dash, Charge, Leap og lignende tar ballen med seg gjennom motstandere. Grim beholder den som stein.
- **Dribling per stil:** `touch` er hvor langt figuren sparker ballen, og `stretch` hvor langt han når etter den i en sving. `grip` og `jitter` er borte. Skull når lenger enn de andre med tung touch.
- **Animasjoner:** Foten treffer ballen der den er, hver stil har sitt eget spark og sin egen vending, og ballen ruller uten å skli.
- **Balanse:** Boten vant 25 av 40 sesonger på Normal og 4 av 24 på Hardcore, mot 28 og 2 med den gamle ballen. Etter at ballen ble lagt inn, vant den 11 av 16 på Normal og 0 av 16 på Hardcore.

Reglene ligger i `match.gd` (`real_ball()`, `bump()`, `meeting()` og `swept()`), fotarbeidet i `figure.gd` (`footwork()`), og testen er `tests/test_ball.gd`. Den gamle ballen er lagret som Git-taggen `before-new-ball`.

## 11. Testing

Ni automatiske tester dekker kampreglene, kampforløpet, kontrolleren, figurvalget, animasjonene, figurdataene, filosofiene med draften, testskjermen for nytt løp og softcap-regnestykket. Alle er bestått. I tillegg er bevegelsene sett gjennom bilde for bilde.

Dette er ikke prøvd ennå:

- En hel kamp spilt med en ekte kontroller. Testene bruker simulerte knappetrykk.
- Nettversjonen og en ferdig eksportert versjon.
- Svakere PC-er.

## 12. Hvor ting ligger

| Fil eller mappe | Innhold |
| --- | --- |
| `figure.gd` | Animasjoner, gangarter og gummikropper |
| `looks/oddball/` | Tegningene av figurene |
| `stadium.gd` og `stadium/` | Stadion og publikum |
| `select.gd` | Figurvalget |
| `hud.gd` | Poengtavle, menyer og hjelpetekster |
| `main.gd` | Kamera, kontroller og kampforløp |
| `match.gd` og `brain.gd` | Kampregler og datastyrte spillere |
| `characters/` | Hva hver figur kan: fart, spesialtrekk og ventetid |
| `run/` | Filosofier, lagoppsett, draft, motstandere, vanskelighetsgrad og omfarging |
| `setup.gd` | Testskjermen for nytt løp |
| `pitch.gd` | Størrelsen på banen |
| `run/harbour.gd`, `harbour_view.gd` og `intro.gd` | Finalens kai, tegningen av den og introskjermen |
| `title.gd` og `title_sky.gdshader` | Startskjermen og den levende bakgrunnen |
| `tests/` | De automatiske testene |
| `PROGRESSION_DESIGN.md` | Forslag til klubber, kapteiner og progresjon. Ikke bygget ennå |
