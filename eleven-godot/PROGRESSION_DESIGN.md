# Volleyo Eleven: forslag til progresjon (roguelike og flerspiller)

Utkast fra 20. desember 2026, oppdatert samme dag med del 2 om klubber, kapteiner og oppstart av løp, og del 3 om oppgraderinger etter kamp, softcap og spillerfarger.
Del 1 er forslag. Del 2 skiller mellom det Fredrik har **bekreftet** og det som fortsatt er forslag. Ingen progresjon er bygget inn i spillet ennå. Det eneste som er bygget, er at figurene nå er data (se avsnitt 1 og 14).
Alt som står i spillet (navn på oppgraderinger, steder og egenskaper) er på engelsk. Resten er på norsk.

Grunnlaget er koden på grenen `claude/new-look` (`match.gd`, `brain.gd`, `figure.gd`, `looks/SPEC.md`, `ENDRINGER.md`). Prosjektet har ingen `CLAUDE.md`.

---

## 0. Kort fortalt

1. **Lag beslutningene morsomme i en meny før dere bygger landsbyen.** Landsbyen er en presentasjon av et valg mellom tre tilbud. Er ikke valget spennende i en enkel meny, blir det ikke bedre av at man må gå bort til det. Bygg menyen først og legg landsbyen rundt den etterpå.
2. **Kampkoden må gjøres datadrevet før den første oppgraderingen.** I dag er hver evne knyttet til plassnummer (`if i == 1` betyr Troll) i `match.gd` og `brain.gd`. Uten en omskriving til figurdata kan ingen oppgradering legges til uten å endre selve kampreglene.
3. **Anbefalt system: oppgraderinger på figurene, og noen få lageffekter i en egen rad** (avsnitt 5). Relikvier skal ikke kunne flyttes fritt.
4. **Det største designproblemet** er at du styrer én figur av gangen. Oppgraderinger på figurer du sjelden styrer, merkes knapt. Tape to Tape får kritikk for nettopp dette: evnene «forsvinner i bakgrunnen».
5. **Balanse:** «vill makt med tydelig motspill». Kraftige ting skal være synlige, ha et varsel og en kostnad. Noen faste tak legges i én tabell som kan justeres etter testing.
6. **Minste prototype:** én spiller, tre kamper mot datamaskinen, tre tilbud etter hver kamp, omtrent 20 kort med innhold og to synlige påbygg. Ingen landsby og ingen nettverk ennå.

---

## 1. Hva som finnes i dag (og hva det betyr for progresjon)

| Ting i koden | Hva det betyr |
|---|---|
| `match.gd` er en ren simulering (`step(dt, input)`, `RefCounted`, uten grafikk) | Veldig bra. Den kan kjøres uten skjerm, testes og senere kjøres på en vert i flerspiller. Behold det skillet. |
| Evnene var hardkodet per plass (`COOLDOWN[i]`, `SPEED[i]`, `if i == 1` for Troll) | **Gjort 20. desember.** Figurene er nå beskrevet i `characters/roster.gd`, og kampen leser alt derfra. Se avsnitt 14. |
| `brain.gd` bruker evner enkelt: Hound bruker sin under pressing, andre trykker «skill» når presset er lavt | Datamaskinen må forstå oppgraderte evner, ellers er oppgraderinger på lagkamerater nesten verdiløse. |
| Det finnes ingen utholdenhet («stamina») | Eksempelet THE DEVIL'S CONTRACT («lavere stamina») har ingenting å virke på. Enten innfører dere utholdenhet (en stor endring i spillet), eller så bruker forbannelser verdiene som finnes: ventetid, sprint, taklingspause, hvor lenge man ligger nede, rekkevidde, skuddkraft og ladetid. Jeg anbefaler det siste. |
| `figure.gd` er en 2D-utklippsrigg der hver del tegnes med sin egen transform (`t_head`, `t_torso`, `t_back`, `t_hand_n` …) | Påbygg (jetmotorer, steinrustning) kan festes til en del og arve bevegelsen. Det passer godt med figurene som allerede finnes, se avsnitt 8. |
| `figure.gd` har allerede grupper: `FLIERS = [0,3,7]`, `HEAVY = [1,9]` | Det er starten på egenskaper (traits). Flytt dem ut i figurdata. |
| 5 mot 5, 2 × 90 sekunder | En kamp tar rundt fire minutter med pauser. Sju runder gir 35–45 minutter per løp. Det er en god lengde for «én runde til». |

---

## 2. Hva inspirasjonene faktisk gjør

### Tape to Tape (det nærmeste forbildet)
Kilder: [Steam](https://store.steampowered.com/app/1566200/Tape_to_Tape/), [nybegynnerguide](https://tapetotapewiki.vercel.app/guides/beginner-guide), [Mokool om 1.0](https://mokoolsportsgames.com/tape-to-tape-1-0-19-squads-and-new-hockey-gameplay/), [TechRaptor](https://techraptor.net/gaming/previews/tape-to-tape-preview-earning-your-skates), [Shacknews](https://www.shacknews.com/article/151132/tape-to-tape-review-score).

- Tre akter på et forgreinet kart. Hver akt slutter med en sjefskamp som gir en sjefsrelikvie.
- **Hvert stoppested gjør én type ting:** Training Center gir egenskapspoeng, No. 1 Fan gir en ny talent til én spiller, Blademaster gir en aktiv evne eller en oppgradering av den, Coach gir et valg mellom relikvier for hele laget, General Manager gir en ny spiller, Infirmary lar deg ofre en spiller for en lagfordel, Chaos gir en fordel med en ulempe, og Nurse leger skader.
- **Relikvier gjelder hele laget.** Talenter og evner hører til én spiller.
- Skader senker egenskaper til de er leget.
- 19 «squads» med egne regler er startvalgene som gir variasjon i hele løpet.
- **I versjon 1.0 fjernet de valutaen** og innførte opplåsing gjennom utfordringer. Det støtter valget deres om at alt skal være gratis i starten.
- **Kritikk:** evnene «forsvinner for ofte i bakgrunnen», noen kamper går uten at man bruker dem, og de tvinger ikke fram en ny spillestil.

**Lærdom:** Delingen i «én type ting per sted» er lett å lese og passer rett inn i landsbyen deres. Svakheten er at kjøpene ikke endrer hvordan man spiller. Oppgraderingene i Volleyo må derfor endre **knappene du trykker på**, ikke bare tallene.

### Balatro
- Fem plasser for jokere. Det fører til harde valg og en tydelig «build».
- Jokere reagerer på hendelser (et kort spilles, en hånd blir scoret) og påvirker hverandre. **Rekkefølgen betyr noe.**
- De sterkeste kombinasjonene kommer fra få regler som ganges med hverandre, ikke fra oppskrifter.
- **Lærdom:** Effekter må henge på hendelser i kampen (dash, skudd, takling, mottak), så kombinasjoner oppstår av seg selv. Få plasser gir harde valg.

### Slay the Spire
- Det er like viktig å fjerne kort som å legge dem til. Forbannelser er kort som tar plass.
- Elitekamper og ? -rom er valgfri risiko mot bedre belønning.
- **Lærdom:** Tilbudene trenger en egen «fjerne eller endre»-kategori, ikke bare «legg til». Risiko må være noe man velger.

### Mangler blant inspirasjonene: Super Auto Pets
Det er det nærmeste eksempelet på en vennevennlig roguelike der alle spiller samtidig: alle bygger samtidig, man møter hverandre, og man har **liv** i stedet for å ryke ut ved første tap. Det løser «hva gjør den som taper?» i flerspiller. Jeg anbefaler at dere ser på den før dere bestemmer turneringsformen.

---

## 3. Ærlig kritikk av ideene

1. **Landsby med ganging før menyen er bevist.** Å gå rundt er stemningsfullt de første gangene. Etter tjue løp går man bare rett til samme bod. *Forslag:* en liten landsby som får plass på én skjerm, valg på maks 10–15 sekunders gange, og en hurtigtast som åpner tilbudene direkte for den som spiller alene.
2. **En egen landsby per stadion er svært dyrt.** Hver landsby er et eget nivå med kunst, figurer og lyd. *Forslag:* én landsbyplan der dekor, vær og hvilke boder som står der, byttes per stadion. Egne landsbyer kommer i fase 6.
3. **Personlige tilbud i samme bod kan forvirre.** «Hvorfor fikk du jetmotorer og jeg ikke?» *Forslag:* tilbudet viser grunnen («Because your Gull has Dash»). Det gjør også at venner oppdager hvordan systemet virker.
4. **Oppgraderinger på figurer du ikke styrer.** Du har fire utespillere og styrer én av gangen. Stabler man alt på den man styrer mest, blir de tre andre pynt. *Forslag:* (a) datamaskinen må bruke evner smart, (b) noen oppgraderinger må virke på lagkamerater (pasninger, mottak, støtte), (c) lageffekter i egen rad, (d) relikvier kan **ikke** flyttes fritt.
5. **«Finn kombinasjonene selv» virker bare med felles hendelser.** Med 12 skreddersydde oppgraderinger blir det bare 12 oppskrifter. Med felles hendelser (`on_dash_end`, `on_tackle_won`, `on_receive`) og felles tagger (Bird, Heavy, Slimy) oppstår kombinasjonene av seg selv.
6. **Flerspiller og snøball.** Får vinneren både seier og bedre belønning, er løpet avgjort etter runde 2. Siden alle får én aktivitet uansett resultat er det allerede rettferdig. *Forslag:* taperen får **fire** tilbud i stedet for tre, eller velger først i delte boder.
7. **Samtidige kamper med ulik lengde.** Uavgjort, ekstraomganger eller straffer gjør at noen venter. *Forslag:* fast kamplengde. Uavgjort blir et halvt poeng eller «golden goal» på maks 30 sekunder.
8. **Seks systemer per figur er for mye** (verdier, aktiv, passiv, egenskaper, oppgraderinger og relikvieplasser). Ingen klarer å lese det på 70 piksler midt i kamp. *Forslag:* tre lag: **figuren** (verdier, aktiv, passiv, tagger), **mods** (maks tre per figur, synlige på kroppen) og **klubben** (maks tre lageffekter). Ingen egne utstyrsplasser i starten.
9. **«Utholdenhet» finnes ikke**, se over. Ikke legg til et nytt hovedsystem bare for å gi forbannelser noe å virke på.
10. **Fase 1 «perfekt kamp» kan aldri bli ferdig.** Sett en grense: fase 1 er ferdig når 10 testkamper med ekte kontroller føles bra og den datadrevne omskrivingen er gjort.

---

## 4. Tre alternative progresjonssystemer

### A. «Matchday Stalls», landsby med boder (deres forslag, strammet inn)
Hver bod er én kategori, som stoppestedene i Tape to Tape:

| Bod | Gir |
|---|---|
| Training Ground | En mod til én figur (endrer evnen) |
| Clubhouse Bar (Coach) | En lageffekt |
| Laboratory | En mutasjon: sterk mod med en forbannelse |
| Transfer Market | Bytt én figur mot en ny |
| Surgeon | Fjern en forbannelse eller en mod |
| Mystery | Hendelse med to–tre valg |

Etter hver kamp er tre boder åpne. Du ser alt og velger én.
- **Fordel:** lett å lese, og passer perfekt til landsbyen.
- **Ulempe:** hvilke boder som er åpne avgjør mye. Uten styring kan det bli tre «kjedelige» boder på rad.

### B. «Locker Room Draft», tre kort etter kampen
Ingen boder, bare tre kort av blandet type (mod, lageffekt, dilemma). Du velger ett, eller **hopper over** og får et lite pluss (for eksempel at neste runde får fire kort).
- **Fordel:** raskest å lage, raskest å spille, og godt egnet til å teste balanse.
- **Ulempe:** lite stemning og lite sosialt.
- **Bruk:** dette er prototypen. System A er det samme valget med en landsby rundt.

### C. «Evolution Boards», utviklingstre per figur
Hver figur har sitt eget lille brett (rundt 9 felt i tre greiner). Gull: Speed-grein, Thief-grein, Chaos-grein. Hver runde flytter du én figur ett felt fram.
- **Fordel:** sterkest identitet. Det blir *din* Gull, og det er lett å vise fram.
- **Ulempe:** man kan planlegge alt fra start, det blir lite overraskelse, og alle Gull-er blir like etter noen løp. Det er dyrt å lage brett for hver figur.

### Anbefaling
**B som motor, A som presentasjon.** Dataene er de samme: «tre tilbud, velg ett». Først en meny, så en landsby. Ta med *én* idé fra C: hver figur har noen få **signatur-mods** som bare den kan få. Det gir identitet uten et helt tre.

---

## 5. Anbefalt arkitektur for oppgraderinger og relikvier (ikke låst)

Vurdering av alternativene fra oppdraget:

| | Synergi | Identitet | Rettferd i flerspiller | Lite kompleksitet | Variasjon | Synlig |
|---|---|---|---|---|---|---|
| A. Relikvier per figur | Høy | Høy | Middels (stabling) | Middels | Høy | Høy (på kroppen) |
| B. Lagrelikvier | Middels | Lav | Høy | Høy | Middels | Lav |
| C. Klubbmaskot | Lav–middels | Middels (klubb) | Høy | Høy | Lav | Høy (én figur ved sidelinja) |
| D. Trenerteam | Middels | Lav | Høy | Middels | Middels | Lav |
| **E. Hybrid: mods på figurer og 3 klubbplasser** | **Høy** | **Høy** | **Høy med tak** | **Middels** | **Høy** | **Høy** |

**Forslag (E):**
- **Mods** hører til én figur, maks **3 per figur**. De endrer evnen eller bevegelsen og vises på kroppen. Det tilsvarer jokerne i Balatro, men er festet til én spiller.
- **Klubbeffekter** («Club Charms» eller «Staff»), maks **3 plasser**. Effektene virker på tagger eller hendelser for hele laget («Birds gain +10 % speed after a pass», «Every tackle won charges skills 0.5 s»). De vises på et banner eller en maskot ved sidelinja.
- **Forbannelser** er egne kort som tar en mod-plass. Det gjør dem merkbare og gir grunn til å fjerne dem, som i Slay the Spire.

**Flytting av relikvier:** ikke fritt. Fri flytting gir én åpenbart beste løsning: alt på den du styrer mest, ofte Gull. *Forslag:* flytting er en egen aktivitet (Trading Post) som koster rundens valg. Da blir det en reell avveining.

### Datamodell (for flerspiller fra starten)
Holdes adskilt i fire lag:

```
content/ (data, JSON eller Godot Resource)
  characters/gull.json  { id, name, tags:["Bird","Lightweight","Greedy"],
                          stats:{speed, sprint, skill_cd, tackle_reach, shot_power, charge_time, stun_resist},
                          active:"dash", passive:"loose_ball_magnet", attach_points:{...} }
  mods/double_trouble.json { id, name, for:{character:"gull"} | {tag:"Bird"} | {active:"dash"},
                          rarity, stat_ops:[{stat,op,value}], hooks:[{on:"dash_end", do:"shot_bonus", window:.6, value:.3}],
                          attachment:"gull_jets", tags_added:[], excludes:[], weight }
  club/, curses/, events/

RunState (serialiserbar Dictionary, eies av serveren i flerspiller)
  seed, round, players[ { id, club:[ids], team:[ {char, mods:[ids], curses:[ids]} ], history:[] } ]

Loadout (flatet ut før hver kamp: endelige verdier og en liste med hooks)
  -> det eneste kampen (match.gd) leser. Kan sendes over nettet ved kampstart.

Presentation (figure.gd, hud, landsby) leser RunState og Loadout, men skriver aldri.
```

- **Tilbud trekkes med frø:** `rng(seed, player, round, location)`. Da er de like ved hver ny innlasting, de kan sjekkes på serveren, og venner kan dele frø.
- **Hendelser i kampen:** `match.gd` sender korte signaler (`dash_start`, `dash_end`, `shot`, `pass`, `receive`, `tackle_won`, `knocked`, `loose_ball_near`, `goal`). Hooks svarer bare med tallendringer innen en fast tidsramme. Ingen hook kan starte en ny evne direkte. Det stopper uendelige løkker (avsnitt 7).
- **Taktabell** (`caps.json`) brukes etter alle mods, med egne verdier for alene og flerspiller. Den kan justeres uten å endre kode.
- **Økonomi senere:** gi hvert tilbud et `cost`-felt som er 0 nå. Da kan dere legge til penger uten å endre strukturen.

---

## 6. Fem eksempelbygg med figurene som finnes

Forslag til egenskaper (traits): Gull `Bird, Lightweight, Greedy` · Troll `Heavy, Stone, Grumpy` · Inky `Slimy, Sneaky, Many-Armed` · The King `Hopper, Royal, Vain` · Bucket `Metal, Keeper, Hollow` · Moth `Flier, Nervous` · Chilli `Hot, Angry` · Yeti `Heavy, Cold, Keeper`.
Koden kaller Gull, The King og Moth for «FLIERS», så de tre kan i tillegg dele taggen `Airborne`.

### 1. «Seagull Heist» (Gull)
- **Double Trouble:** to dash-ladninger.
- **Pickpocket:** dash gjennom ballfører stjeler ballen.
- **Greedy (trait)** og klubbeffekten **Finders Keepers:** etter et ballvinn får man 0,5 sekunder uten å kunne bli taklet.
- **Hvordan det spilles:** Gull blir et rovdyr på midtbanen som stjeler og går rett mot mål.
- **Motspill:** spill ballen raskt. Pickpocket virker bare på den som har hatt ballen i minst 0,3 sekunder (bruker `held` som allerede finnes). Etter to dash har Gull 1,2 sekunder med dårlig styring og kan bli taklet.
- **Fare:** to dash og tyveri gjør at Gull kan stjele, stjele igjen og score. *Grense:* bare ett tyveri per ladningssyklus.

### 2. «Landslide» (Troll)
- **Stone Armour:** kan ikke bli slått ned mens han løper i full fart (påbygg: steinplater).
- **Avalanche:** stormløpet varer 40 % lenger, men kan ikke svinge.
- **Aftershock:** det å stoppe et stormløp gir et lite støt (det rister allerede i bakken) som skyver figurer i nærheten.
- **Hvordan det spilles:** Troll går rett gjennom forsvaret.
- **Motspill:** han kan ikke svinge, så man går til side og spiller ballen bak ham. Lang ventetid. Rustningen gjelder ikke mens han står stille eller tar imot ballen.
- **Fare:** Aftershock og en klubbeffekt for knockback kan gi kontinuerlig «stun-lock». *Grense:* en figur kan ikke bli slått ned igjen før 1,0 sekunder etter at den har reist seg.

### 3. «Ink Cloud» (Inky)
- **Long Reach:** rekkevidden for å snappe øker fra 4,7 til 5,5 meter.
- **Ink Spill:** et vellykket snapp etterlater en blekkdam. Motstandere som går gjennom den, har dårlig grep i 1 sekund (tregere svinger).
- **Eight Arms:** mottak av pasninger er nesten umulig å bomme på (større mottaksradius).
- **Hvordan det spilles:** Inky står som en edderkopp i midten og gjør pasningslinjer til feller.
- **Motspill:** gå utenom dammene, spill lange og høye pasninger (snappet virker ikke over 2,1 meters høyde), og lokk henne til å bruke snappet før det trengs.
- **Fare:** flere dammer kan dekke midten. *Grense:* maks to dammer samtidig.

### 4. «Royal Bounce» (The King)
- **Spring Boots:** hoppet går 30 % lengre (påbygg: fjærstøvler).
- **Header King:** ballen kan tas i lufta mens han hopper (ny mulighet for innlegg og skuddmål).
- **Vain (trait)** og klubbeffekten **Showboat:** et mål med hodet gir lagkameratene 1 sekunds kortere ventetid.
- **Hvordan det spilles:** innlegg (X) blir et våpen. Laget spiller via kantene.
- **Motspill:** keeperen går ut, motstanderen stiller seg der han lander (landing tar 0,3 sekunder), og man presser innleggsspilleren.
- **Fare:** innlegg som alltid treffer kan gi mål man ikke kan stoppe. *Grense:* hodestøt er alltid svakere enn vanlige skudd, og keeperen rekker dem fra 9 meter.

### 5. «Bucket Brigade» (Bucket og klubben)
- **Cannon Throw:** keeperen kaster langt mot fremste spiller.
- **Hollow Echo:** etter en redning får laget 2 sekunder med ekstra fart.
- **Klubbeffekt Counter-Attack Club:** et mål innen 6 sekunder etter en redning teller som et mål og gir et kort stjerne-tegn i HUD (bare kosmetisk, uten ekstra poeng).
- **Hvordan det spilles:** forsvarslag som lever av kontringer.
- **Motspill:** ikke skyt fra lang avstand. Bygg tålmodig opp. Hold en spiller igjen bak.
- **Fare:** liten. Dette er et eksempel på et **forsvarsbygg**, som trengs for at ikke alt skal handle om fart.

### Bonus: «Flock» (lagtagger, med figurer fra motstanderlaget)
Med Gull, The King og Moth som `Airborne` og klubbeffekten **Migration** («Airborne teammates gain speed after passing to another Airborne»), blir laget et pasningslag. Dette viser hvordan tagger gir kombinasjoner uten oppskrift.

---

## 7. Kombinasjoner som kan ødelegge spillet, og motspill

| Kombinasjon | Hvorfor den blir ødelagt | Forslag til sperre |
|---|---|---|
| Kortere ventetid × flere ladninger × «ballvinn gir ladning tilbake» | Uendelig dash | Ventetid aldri under 2,0 sekunder. Maks 3 ladninger. Hooks kan ikke gi en ladning tilbake samme sekund som den brukes. |
| Knockback × stun-lengde × aura | Permanent kontroll av motstanderen | 1,0 sekunder etter at man har reist seg uten å kunne slås ned igjen. Stun maks 0,9 sekunder. |
| Fart × sprint × «fart etter ballvinn» | Ingen kan ta igjen spilleren | Maks fart er 1,6 × grunnfart. Over 1,4 × blir svingene kraftig dårligere. |
| Skuddkraft × ladetid ned × treff fra lang avstand | Mål man ikke kan stoppe | Skudd over 40 m/s trenger minst 0,6 sekunders lading (synlig i HUD). Keeperen rekker alltid skudd fra over 20 meter. |
| Skalering per mål eller per runde | Uendelig vekst. Den som leder, drar fra | Skalering bare innen én kamp, eller med tak. Ingenting skalerer på tvers av runder uten en kostnad. |
| Én tidlig mod som avgjør løpet | Lite variasjon | Første runde gir bare «vanlige» mods. Signatur-mods kommer tidligst etter runde 2. |
| Alt på den du styrer | Tre spillere blir pynt | Maks 3 mods per figur. Klubbeffekter på tagger. Ingen fri flytting. |

**Prinsipp for balansen:** *Loud power, fair counters.* Alt sterkt skal ha (1) et synlig varsel (glød, lyd, ladelinje), (2) et øyeblikk der figuren er sårbar etterpå, og (3) en grense i `caps.json`. Det svarer på «A mot C»: lag kraftige effekter, men ha tre faste regler som motspill.

**Alene og flerspiller:** tak og vekter må ligge i egne profiler. Alene kan taket være høyere, siden datamaskinen ikke klager. Mot venner skal taket være lavere. Ingen grense er endelig før den er testet.

---

## 8. Synlige påbygg på figurene

`figure.gd` tegner hver del med sin egen transform. Et påbygg kan derfor festes til en del uten at figuren tegnes på nytt:

```json
// i rig.json, per figur, eller i mods-dataene
"attachments": {
  "gull_jets":     {"part": "back",   "svg": "gull_jets.svg",     "at": [140,170], "layer": "behind", "flame_when": "active"},
  "troll_armour":  {"part": "torso",  "svg": "troll_plates.svg",  "at": [120,110], "layer": "front"},
  "inky_tentacles":{"part": "back",   "svg": "inky_extra.svg",    "at": [120,150], "layer": "behind", "flap": .4},
  "bucket_gear":   {"part": "head",   "svg": "bucket_cog.svg",    "at": [250,120], "layer": "front"},
  "king_springs":  {"part": "foot",   "svg": "king_spring.svg",   "at": [70,130],  "layer": "front", "both_feet": true}
}
```

- I `_draw()` stemples påbygget etter delen sin, med samme transform (`t_back`, `t_torso`, `t_head`, `t_foot_n`/`t_foot_f`). Det følger da gangarter, gummikropp og fall automatisk.
- Påbygg på den fjerne foten eller hånden får den samme mørkere `FAR`-fargen som delen.
- **Regler for stilen:** samme svarte omriss og palett som Oddballs. Maks to påbygg vises per figur, og den nyeste og sjeldneste vinner. Påbygg skal aldri dekke ansikt eller øyne. Omrisset (silhuetten) skal ikke vokse mer enn 15 %.
- **Lagfarge:** et påbygg skal ikke ta over fra drakta. Den andre tråden jobber med lagfarger. Påbygg bør bruke nøytrale materialer (stein, metall, blekk) og ikke draktfarger.
- **Billig tilbakemelding i kamp:** påbygget kan reagere på hendelser (jetmotorer flammer under dash, steinplater rister ved stormløp). Det er den beste måten å vise at «oppgraderingen min gjorde noe», som Tape to Tape manglet.

---

## 9. Turnering og flerspiller (forslag)

- **«Cup Night» med liv:** alle har 3 liv. Et tap koster ett liv. Turneringen varer 7 runder. Den som har flest poeng eller overlever til finalen, vinner. Ingen blir sendt ut i runde 2 mens vennene spiller i 40 minutter til.
- **Venner møtes:** runde 3 og 6 er alltid mot en venn hvis det er mulig. De andre rundene er mot datamaskinen, med vanskelighet som øker per runde.
- **Kamper spilles samtidig med fast lengde.** Den som blir ferdig først, ser på.
- **Nettverk (fase 5):** `match.gd` er allerede en ren simulering med fast steg. Det mest robuste er at verten kjører alle kamper og klientene sender inndata. Rollback (som i kampspill) gir best følelse mot venner, men flyttall i Godot er ikke garantert like på ulike maskiner. Velg vertsstyrt først.
- **Vise fram bygget:** hver spiller får et «build card» (figurer, mods, forbannelser, klubb). Det kan åpnes i landsbyen ved å gå bort til vennen og trykke på dem, og vises på VS-skjermen før kampen.

---

## 10. Minste spillbare progresjonsprototype

**Mål:** finne ut om valgene er spennende og om oppgraderingene merkes i kamp, før landsby og nettverk.

**Innhold:**
- Én spiller. Laget er Gull, Troll, Inky, The King og Bucket (som i dag).
- **Tre kamper** mot datamaskinen som blir vanskeligere (kvartfinale, semifinale, finale). Taper du, er løpet over.
- Etter hver kamp vises **tre kort** (system B): én mod, én klubbeffekt og ett dilemma. Velg ett eller hopp over.
- **Innholdet i alt:** 8 mods (2 per utespiller), 4 klubbeffekter, 3 dilemmaer (Mad Scientist, Surgeon, Gambler) og 3 forbannelser. Det blir 18 kort.
- **To påbygg:** Gull Jets og Troll Armour, for å teste systemet for påbygg.
- **Et enkelt «build card»** på pauseskjermen.
- `caps.json` med grensene fra avsnitt 7.

**Det som må gjøres først (forutsetninger):**
1. ~~Figurdata~~ (gjort, avsnitt 14). Det som gjenstår, er en Loadout per lag med lagregler.
2. Kamphendelser: `match.gd` sender signalene fra avsnitt 5.
3. `brain.gd` bruker evner ut fra en enkel «når er dette lurt»-regel per evne.

**Hva testen skal måle:**
- Brukte du oppgraderingen bevisst i kamp? (Spør etter hver kamp.)
- Var det minst ett vanskelig valg per løp?
- Ville du spilt en runde til med en annen bygg?
- Hvor lenge brukte du på valgskjermen? (Over 60 sekunder betyr for mye tekst.)

**Ikke med i prototypen:** landsby, flerspiller, valuta, skifte av figurer, unike landsbyer per stadion og flere enn to påbygg.

---

## 11. Rekkefølge (justert forslag)

| Fase | Innhold | Ferdig når |
|---|---|---|
| 1 | Kampen, figurdata og hendelser | 10 testkamper føles bra, og omskrivingen gir lik kamp |
| 2 | Identitet: én aktiv og én passiv per figur, smartere bruk av evner hos datamaskinen | Hver figur kan kjennes igjen med lukkede øyne |
| 3 | Prototypen i avsnitt 10 (meny) | Testerne vil spille en runde til |
| 4 | Landsby rundt menyen, påbygg, build cards | Valget tar like kort tid som i menyen |
| 5 | Flerspiller (vert), Cup Night med liv | Fire venner fullfører ett løp uten venting over 60 sekunder |
| 6 | Mer innhold, flere landsbyer, kanskje valuta | – |

---

## 12. Åpne spørsmål til Fredrik

1. ~~Startlag fra alle ti?~~ Besvart: kaptein og draft (del 2).
2. Skal man kunne bytte figurer i løpet av løpet (Transfer Market)? Kapteinen blir uansett (bekreftet). De tre andre kan være faste eller byttes.
3. Liv (Super Auto Pets) eller utslag (Tape to Tape) når man spiller alene?
4. Skal klubbeffektene ha en maskot ved sidelinja (synlig og morsomt, men mer kunst), eller holder et banner?

---
---

# Del 2: Klubber, kapteiner og oppstart av løp

## 13. Bekreftede beslutninger (20. desember)

Disse er bestemt av Fredrik og regnes som faste:

1. **Klubb og kaptein er to separate valg.** Alle figurer kan være kaptein i alle klubber.
2. **Klubb:** velg en oppdiktet klubb, eller lag din egen. Egne klubber har de samme spillmulighetene. Utseendet påvirker aldri balansen.
3. **Kapteinen** er en garantert figur som blir med hele løpet. Den får **ingen** ekstra evner, verdier eller lagbonuser.
4. **Laget:** kaptein, tre utespillere til og en keeper. Resten velges i en draft. Venner kan velge samme figur, og ingen får noe fordi de var raskest.
5. **Permanent opplåsing:** alene kan man låse opp figurer, klubber, filosofier, gjenstander, hendelser og kosmetikk. I flerspiller er alt som påvirker spillet, tilgjengelig fra start. Bare kosmetikk følger med.

Ting som fortsatt er forslag: filosofienes effekter og tall, belønningen for tilfeldig kaptein, og hvordan gjenstander eller relikvier skal fungere.

---

## 14. Omskrivingen som er gjort: figurene er data

Fredrik ga klarsignal til omskrivingen, så den er gjort. Den ligger på PC-en og er **ikke committet** ennå.

| Før | Nå |
|---|---|
| `match.gd` visste at plass 1 var Troll (`if i == 1`) | `match.gd` har `who[i]`, en figurdefinisjon per plass, og spør den: `who[i].rams`, `who[i].reach`, `who[i].cooldown` |
| `COOLDOWN` og `SPEED` var lister i `match.gd` | `characters/roster.gd` har én tabell per figur. `characters/character_def.gd` er en Godot Resource med alle feltene |
| `brain.gd` sjekket `i == 6` (Hound) og `i == 9` (Yeti) | `cpu_when_pressing`, `cpu_with_ball` og `keeper_reflex` står i figurens data |
| `hud.gd` og `select.gd` hadde egne navnelister | De leser navn, spesialtrekk og tall fra figurdataene |
| Samme figur kunne bare spille på én plass | `m.line_up([...])` setter hvilke som helst ti figurer på banen. To Gull-er på samme lag virker |

**Kontroll av at ingenting er endret:**
- Alle 100 eksisterende tester ble kjørt før og etter (Godot 4.8 for Linux). Alle besto begge gangene.
- Åtte hele kamper på 90 sekunder ble kjørt med de samme knappetrykkene før og etter, med alle spesialtrekk i bruk. Hver posisjon, hver ballfører og hvert resultat var **bit for bit likt**.
- En ny test, `tests/test_roster.gd`, sjekker at Troll kan takle på bortelaget, at Chilli bare treffer motstanderne, og at en kamp med to Gull-er og to Troll-er per lag går fint.
- Én test-linje i `test_select.gd` leser farten fra figuren i stedet for den gamle listen. Det den sjekker, er det samme.
- Én liten forskjell: lyden «gull» spilles nå når *Gull* bruker spesialtrekket. Før ble den spilt når hvem som helst brukte et trekk mens Gull var midt i sitt eget. Det var en feil, og den høres nesten aldri.

**Det som fortsatt er knyttet til plassnummer** (bevisst, ikke gjort nå):
- Keeperen står alltid på plass 4 og 9. Det er formasjon, ikke identitet, og det er greit.
- `figure.gd` velger gangart, «FLIERS» og «HEAVY» etter tegnings-id (`kind`). Det er utseende, og den andre tråden jobber i den fila. Nye figurer krever at gangarten flyttes inn i data, se 15.
- Laget du styrer, er alltid hjemmelaget (plass 0–3). Det må endres før flerspiller.
- Tekstene på figurkortene i `select.gd` (roller og vitser) er fortsatt en liste per plass.

---

## 15. Konflikter mellom beslutningene og arkitekturen

1. **Lagfarger og klubbdrakter.** Den andre tråden har nettopp gjort lagene tydelige ved å farge figurene blå og røde. Egne klubber med egne drakter bryter med det: to blå klubber kan møtes. *Forslag:* draktfarge er kosmetikk, men **lagfargen i kamp er alltid to faste farger som garantert skiller seg** (din klubb sin hovedfarge hvis den er tydelig nok, ellers reservedrakt). Det trengs en automatisk kontrastsjekk mellom drakter, som i FIFA.
2. **Klubbens fordel og ulempe mot filosofi.** Oppdiktede klubber skal ha «en egen fordel og ulempe», og egne klubber skal ha de samme mulighetene. Hvis klubben gir en fordel *og* filosofien gir en fordel, får egne klubber mindre. *Forslag:* **klubbens fordel og ulempe *er* filosofien.** En oppdiktet klubb er utseende, landsby og stemning, pluss en *anbefalt* filosofi som du kan bytte. Da er klubbvalget ren identitet og alltid rettferdig.
3. **Hvems landsby?** Det står at hver *klubb* har en unik landsby, og tidligere at hver *stadion* har en. I flerspiller er alle i *samme* landsby. Fire klubber kan ikke ha hjemmelandsby samtidig. *Forslag:* landsbyen hører til **turneringsarenaen** for runden og byttes per runde. Hjemmestadion vises når du spiller alene eller i intro og bussfilm.
4. **Ti figurer er for lite til en draft.** Med kaptein valgt er det sju utespillere igjen, og du trenger tre. Med tre tilbud per valg ser alle løp nesten like ut. *Anslag:* draften blir interessant først ved **14–16 utespillere og 3–4 keepere**. Hver ny figur koster mye kunst (10 SVG-deler og 4 ansikter) og en gangart. Det er den virkelige flaskehalsen, ikke koden.
5. **Gangarter er kode, ikke data.** `figure.gd` har egne grener per figur (`gait()`, `tumble()` for Chilli). Nye figurer må få en «gangartsprofil» (hopp, vagge, gli, galopp) som kan settes sammen av data. Det bør gjøres når figur nummer 11 lages.
6. **Kampen kjenner ikke til lag-regler.** Filosofier gir regler for hele laget, som «raskere etter ballvinn». Kampen må få en *loadout per lag* med slike regler og hendelser. Det er samme behov som for oppgraderinger (del 1, avsnitt 5), og det er bra: filosofiene blir den første testen av modifikasjonssystemet.
7. **Én spiller styrer alltid hjemmelaget.** `controlled`, `SPRINT_USER` og `i < 4` forutsetter at du er lag 0. To mennesker i samme kamp krever at «styrt spiller» finnes per lag.

---

## 16. Datastruktur for figurer og klubber

Det viktigste prinsippet: **én generell «Modifier»-type** for alt som endrer spillet: filosofi, oppgraderinger, forbannelser, belønning for tilfeldig kaptein og senere kanskje relikvier. Da er ingenting bygget rundt relikvier, og relikvier kan bli lagt til senere som én kilde blant flere.

```
INNHOLD (Godot Resource eller JSON, endres aldri under et løp)
  CharacterDef    characters/   id, navn, tegninger, tagger, fart, spesialtrekk, AI-vaner      [finnes]
  GaitProfile     characters/   hvordan figuren beveger seg (fra figure.gd senere)
  ClubIdentity    clubs/        navn, kortnavn, merke, drakter (hjemme, borte, keeper), mønster
  ClubDef         clubs/        identity + anbefalt filosofi + hjemmestadion + supportere
  PhilosophyDef   philosophies/ navn, beskrivelse, modifiers[], vekter for tilbud i draft og landsby
  ModifierDef     modifiers/    mål (figur | tag | lag), stat-endringer, hooks på hendelser, tak

TILSTAND I ET LØP (serialiserbar, eies av verten i flerspiller)
  RunState        seed, runde, regelsett ("solo" | "multiplayer"), spillere[]
  PlayerRun       club_identity, philosophy_id, captain_method, squad, modifiers[], historikk
  Squad           captain: CharacterState, outfield: [CharacterState × 3], keeper: CharacterState
  CharacterState  def_id, mods[], curses[]  (aldri kopi av hele definisjonen)
  DraftState      pakker per spiller per valg, hva som ble valgt

UTREGNET FØR KAMP
  TeamLoadout     ti flate CharacterDef-kopier med modifiers lagt på, pluss lagregler.
                  Det eneste match.gd ser. Kan sendes over nettet ved avspark.

PROFIL (per maskin, aldri brukt i flerspiller-balanse)
  Unlocks         solo: opplåste ids. Kosmetikk: delt mellom solo og flerspiller.

ØKT (fase 5)
  SessionState    lobby, vert, klar-status, hvilke runder som spilles, frø
```

Regler som holder det modulært:
- `match.gd` leser bare `TeamLoadout`. Den vet ikke hva en klubb, kaptein eller relikvie er.
- `CharacterState` peker på en `CharacterDef` med id. To spillere med Gull har hver sin `CharacterState`.
- Alle tilfeldige valg trekkes fra `seed + spiller + runde + sted`. Samme frø gir samme løp, og verten kan kontrollere alt.
- Flerspiller sjekker aldri `Unlocks`. Den bruker hele innholdet.

---

## 17. Tre måter å velge kaptein på: balanse

**Hovedproblemet:** kapteinen gir ingen kraft. Det betyr at «Your Favourite» bare gir *kontroll*, mens de andre gir *kraft*. Alle figurer skal være omtrent like sterke, så kontroll er lite verdt for en som vil vinne. **Enhver kraftbelønning for tilfelighet blir derfor den beste strategien i konkurranse.** Det er akkurat det dere vil unngå.

**Forslag: belønningene gir *muligheter*, ikke kraft.**

| Måte | Kontroll | Belønning (forslag) | Hvorfor |
|---|---|---|---|
| **Your Favourite** | Full | Ingen | Som bekreftet |
| **Scout's Choice** | Velg 1 av 3 | **+1 omkast i draften** (nye tre tilbud én gang) | Gir mer valg senere, ikke mer kraft |
| **Feeling Lucky** | Ingen | **Første besøk i landsbyen viser 4 tilbud i stedet for 3**, og ett av dem er laget for kapteinen | Belønningen er avhengig av den tilfeldige figuren, og er verdt omtrent ett ekstra alternativ, ikke en ekstra gjenstand |

- Hvis dere heller vil gi en «Common»-gjenstand for Feeling Lucky, bør den være **tilfeldig og knyttet til kapteinen**. Da er den mindre verdt enn en gjenstand du velger selv.
- **Mål for testing:** vinnersjansen med Feeling Lucky skal ligge innen ±3 prosentpoeng fra Your Favourite i simulerte og ekte løp. Er den over, er belønningen for stor.
- **Flerspiller:** vis kapteinvalget og belønningen på VS-skjermen. Det skal være stas å vinne med en tilfeldig kaptein, ikke en lur strategi.
- **Kritikk:** tre måter å velge kaptein på er en ekstra beslutning før første avspark. Legg dem som tre knapper på *samme* skjerm som kapteinvalget, ikke som en egen skjerm.

---

## 18. Åtte fotballfilosofier, og en nøytral

Lærdom fra Tape to Tape: «+10 % taklinger» merkes ikke. Hver filosofi her **endrer en regel du ser i kamp**, har en **kostnad du merker** og **styrer hvilke tilbud du får** (vekter i draft og landsby). Alle bygger på ting som allerede finnes: pasning, innlegg, takling, sklitakling, spesialtrekk, sprint, skuddlading og keeper. Tallene er bare utgangspunkt for testing.

| # | Navn i spillet | Regel | Kostnad | Fører til | Motspill |
|---|---|---|---|---|---|
| 0 | **Sunday League** (nøytral) | Ingen | Ingen | Alle tilbud like sannsynlige | – |
| 1 | **Bruisers** (fysisk) | Vanlige taklinger slår ned lenger (0,32 → 0,45 s), og du blir ikke slått ned av sklitaklinger forfra | Akselerasjon −15 % | Troll, Chilli, Yeti. Tilbud om takling og rustning | Spill ballen tidlig. Bruisers kommer seint i gang |
| 2 | **Counter Punch** (kontring) | Etter ballvinn får hele laget +15 % fart i 3 sekunder (synlig fartsstripe) | Etter 8 sekunder med ballen får laget −10 % pasningsfart | Gull, Hound, Skull. Tilbud om ballvinn og sprint | Ikke mist ballen sentralt. Hold ballen trygt bakover |
| 3 | **Tiki-Taka** | Hver vellykkede pasning på rad gir +4 % pasningsfart og raskere skuddlading, opptil 5 ganger. Tallet vises over ballføreren | Skudd fra over 20 meter mister 25 % kraft | Inky, The King. Tilbud om mottak og pasning | Press ballføreren. Kjeden nullstilles ved ballvinn |
| 4 | **Gegenpress** (høyt press) | I 3 sekunder etter balltap har taklinger 25 % lengre rekkevidde og 30 % kortere pause | De datastyrte forsvarerne står 4 meter høyere, så lange baller bak dem blir farlige | Hound, Skull. Tilbud om takling | Spill lange baller og innlegg over presset |
| 5 | **Gadget FC** (spesialtrekk) | Ventetiden for spesialtrekk −25 % | Vanlig fart −5 %, skuddkraft −10 % | Alle med sterke trekk. Tilbud om spesialtrekk | Lokk dem til å bruke trekket, og angrip i ventetiden |
| 6 | **Park the Bus** (forsvar) | Keeperen når 15 % lenger og leser skudd tidligere. Taklinger på egen halvdel gir 0,3 sekunder mer ballkontroll | Skuddkraft −12 %. Innlegg treffer dårligere | Bucket, Yeti, Troll. Tilbud om keeper og blokkering | Tålmodig oppspill og skudd fra kort hold |
| 7 | **Route One** (lange baller) | Innlegg (X) går 30 % lenger og er lettere å ta imot | Vanlige pasninger er 10 % tregere | The King, Moth. Tilbud om luftspill | Ha en høy forsvarer, og press den som slår innlegg |
| 8 | **Full Chaos** | Ved hver omgang trekkes en regel som gjelder **begge lag** (Slippery Pitch, Heavy Ball, Low Gravity, Double Specials …). Den vises på VS-skjermen | Du får ikke velge. Noen regler passer laget ditt dårlig | Alle figurer. Flere rare hendelser i landsbyen | Begge lag kan utnytte regelen |

**Kritikk og valg:**
- Full Chaos lar regelen gjelde *begge* lag. Da blir den rettferdig i flerspiller, morsom for begge og billig å balansere. Det passer også «Full Chaos»-stilen dere liker.
- Gegenpress koster *posisjon* i stedet for et tall. Det er den beste typen kostnad, fordi den gir motstanderen noe å gjøre.
- **Ikke lag flere enn 4 filosofier i første versjon** (Sunday League, Bruisers, Tiki-Taka og Counter Punch). De er lettest å se og teste.

---

## 19. Mulige dominerende strategier og balanseproblemer

| Problem | Hvorfor | Forslag |
|---|---|---|
| Feeling Lucky blir best i konkurranse | Kapteinen gir ingen kraft, så gratis kraft er alltid bedre | Belønning som gir muligheter, ikke kraft (17) |
| Samme kaptein og filosofi hver gang | Én figur passer bedre til spillestilen din enn andre | Greit når man spiller alene. I flerspiller kan verten slå på «no repeat captains» for en hel kveld |
| Gull + Counter Punch | Raskeste figur og fart etter ballvinn ganges sammen | Fartstaket (1,6 × grunnfart) i `caps.json` |
| Gadget FC + mange spesialtrekk | Ventetid ned på flere nivåer | Ventetid aldri under 2 sekunder |
| Park the Bus mot en spiller som venter | 0–0-kamper. Det er kjedelig å se på for venner | Tidsbonus: ved uavgjort etter full tid vinner laget med flest skudd på mål |
| Speiling i flerspiller | Fire venner velger samme sterke figur | Tillatt, som bekreftet. Speilkamper er bare morsomme hvis byggene blir ulike, og det er det progresjonen skal sørge for |
| Draft med få figurer | Ti figurer gir de samme lagene | Flere figurer (15), se 15.4 |
| Filosofier med usynlige tall | Spilleren merker ikke forskjell | Hver regel har en synlig markør i kamp |

---

## 20. Rettferdig draft i flerspiller

**Anbefaling: samme pakker til alle, valg i hemmelighet og samtidig.**

1. Alle velger kaptein samtidig. Valgene vises først når alle er ferdige.
2. **Tre runder med draft.** I hver runde får alle spillerne *de samme* tre utespillerne å velge mellom (trukket fra rundens frø). Alle velger samtidig. Flere kan velge samme figur.
3. **Filosofien gir ett ekstra kort per runde** som passer til den (en Bruisers-spiller ser ofte en Heavy-figur). Det er den eneste personlige forskjellen. Dette svarer til «ikke nødvendigvis identiske tilbud», men holder alle på samme nivå.
4. Til slutt velger alle keeper av to.
5. Er kapteinen blant tilbudene, byttes den ut med en annen for deg (ingen dobbel kaptein).
6. Omkast fra Scout's Choice gir deg nye tre kort én gang, bare for deg.

**Hvorfor samme pakker?** Det er det enkleste å forklare («vi fikk de samme valgene, du valgte dårlig»), det er rettferdig uten å måtte vurdere hvor sterke figurene er, og det gir samtaler («tok du også Chilli?»). Ulike pakker per spiller krever at alle figurer er nøyaktig like sterke, og det er de ikke.

**Ingen «først til mølla»:** alle velger samtidig, ingen kan ta en figur fra en annen, og tiden går bare ut etter en romslig grense (for eksempel 20 sekunder per valg, deretter tilfeldig valg).

---

## 21. Minste spillbare versjon av klubb, kaptein og draft

**Ikke med:** klubbskaper, nye menyer, flerspiller, landsby og ekte drakter. Det skal ikke bygges ennå.

**Status 20. desember:** punkt 1 (filosofiene, ikke klubbene), 2, 3, 4 og 5 er bygget. Testskjermen (`setup.gd`, skisse A) åpnes med X på figurvalget. Klubbene gjenstår. Figurer som bytter lag, farges om (`run/tint.gd`), se 15.1.

**Det minste som gir noe å teste:**

1. **Data:** 3 oppdiktede klubber i `clubs/` (navn, kortnavn, farger og anbefalt filosofi, ingen merker ennå). 4 filosofier i `philosophies/` som Modifier-data.
2. **Lagloadout i kampen:** `match.gd` tar en `TeamLoadout` per lag (figurer og lagregler). Filosofiene er det første som bruker hendelsessystemet.
3. **Valg av hjemmelag:** en enkel tekstliste i den eksisterende figurvalg-skjermen (ingen ny meny): klubb → filosofi → kaptein (tre knapper) → tre draftvalg → keeper.
4. **Draftgenerator med frø**, testet uten skjerm: samme frø gir samme pakker, kapteinen kommer aldri igjen, og filosofikortet dukker opp.
5. **Motstander:** et ferdig lag fra datamaskinen, med tilfeldig klubb og filosofi.

**Hva testen skal svare på:**
- Merkes forskjellen på Bruisers og Tiki-Taka etter én kamp?
- Er det spennende å velge kaptein, eller blir det alltid Gull?
- Hvor lang tid tar det fra «New Run» til avspark? Målet er under 90 sekunder.

---

## 22. Hvor designet kan bli for komplisert

- **Fire valg før første avspark** (klubb, filosofi, kapteinmetode og draft). Hver for seg er de gode, men samlet er det mye før man har sparket ballen. *Forslag:* «Quick Start» med klubbens anbefalte filosofi og Scout's Choice, så man kan være på banen etter 30 sekunder.
- **Klubb og filosofi som to separate valg** for oppdiktede klubber. Det er greit så lenge klubben ikke har en egen fordel (15.2).
- **Både stadion, klubb og runde med egen landsby** er tre ting som konkurrerer om samme rolle. Velg én: arenaen for runden.
- **Opplåsing alene, alt åpent i flerspiller** er riktig, men gir to innholdslister å balansere. Balanser mot *hele* innholdet (flerspiller). Alene blir det da bare lettere i starten.
- **Kunst er flaskehalsen.** Hver ny figur, klubb og landsby er tegnearbeid. Bruk tiden på 5 nye figurer før 5 nye klubber. Figurer gir mer variasjon per time.

---
---

# Del 3: Oppgraderinger etter kamp, softcap og spillerfarger

## 23. Bekreftede beslutninger (20. desember, morgen)

1. **Garantert oppgradering etter hver kamp**, som i Megabonk: seier, uavgjort eller tap. Tre tilfeldige tilbud, du velger **først oppgradering og så hvem som får den**. Aldri tilfeldig mottaker. Dette kommer i tillegg til aktiviteten i landsbyen.
2. **Samme stat kan oppgraderes igjen og igjen** på samme figur, med avtagende effekt (softcap). Ingen vilkårlige tak, bare tekniske grenser. Kortet viser den *faktiske* effekten før du bekrefter.
3. **Evolusjoner er utsatt.** De står i backlog (avsnitt 31).
4. **Eksklusive spillerfarger i flerspiller**, som i Among Us. Fargen er spillerens identitet gjennom hele løpet.
5. **Figurene beholder sine naturlige farger.** Gull er hvit, Troll er stein, Inky har sin egen kroppsfarge. Bare klær, tilbehør og lagdetaljer farges om.
6. **Farge er aldri eneste kjennetegn.** Mønstre, markører og omriss skal også skille lagene.

Den nye løkka etter kamp blir:

```
Kamp -> 3 oppgraderingskort -> velg kort -> velg mottaker -> landsby (1 aktivitet) -> samling -> neste kamp
```

---

## 24. Hvilke stats som faktisk betyr noe

Jeg har sjekket hver foreslått stat mot det kampen gjør i dag:

| Stat i spillet | Hva det endrer i `match.gd` | Merkes? | Forslag |
|---|---|---|---|
| **Movement Speed** | `speed`, ganges med sprint | Ja, mest av alt | Behold. Farligst, derfor lavest steg |
| **Acceleration** | Hvor fort man når toppfart (i dag `accel` per lag, 63) | Ja, særlig ved vendinger | Behold, men flytt fra lag til figur |
| **Shot Power** | Skuddfart `28 + 15 × lading` | Ja | Behold. Over 40 m/s må lading ta lenger tid (motspill) |
| **Strength** | Hvor lenge du slår ned andre, og hvor kort du selv ligger nede | Ja | Behold. Erstatter «Physical Strength» |
| **Ball Control** | Skjold etter mottak (0,23 s) og hvor nær en motstander må være for å ta ballen (1,21 m) | Ja, men subtilt | Behold, med tydelig tekst: «Harder to rob» |
| **Passing** | Pasningsfart og hvor presist mottakeren treffes | Svakt i dag | Behold bare hvis den også gir lengre «magnet» mot mottakeren. Ellers kutt |
| **Special Cooldown** | `cooldown` | Ja, sterkt | Behold, men som «haste» (se 25) så den aldri går i null |
| **Special Power** | Varighet, rekkevidde eller fart på spesialtrekket, avhengig av figur | Ja | Behold. Én stat som betyr noe forskjellig for hver figur gir identitet |
| **Goalkeeping** | Keeperens rekkevidde (1,5 m), høyde (3,25 m) og reaksjon | Ja | Bare for keepere |

**Anbefaling:** ni stats er ok, siden alle har en ekte effekt. Men **Passing er svakest**. Test den først, og fjern den hvis ingen merker forskjell. «Ability Power» bør hete **Special Power** i spillet, siden knappen allerede heter Special.

Alle disse unntatt Acceleration og Passing krever bare at `match.gd` leser tallet fra figuren i stedet for en fast verdi. Det er samme type endring som figurdataene.

---

## 25. Softcap: formelen

**Bygget og testet:** `run/stats.gd` og `tests/test_stats.gd`. Ikke koblet til kampen ennå.

```
raw  = summen av alt som er stablet på denne staten (oppgraderinger, gjenstander)
effektiv = raw                                   hvis raw <= knekk
effektiv = knekk + rom * ln(1 + (raw - knekk) / rom)   ellers
```

- **Til og med knekkpunktet teller alt fullt.** For de fleste stats er det tre Common-oppgraderinger.
- **Etter knekkpunktet** vokser verdien med logaritmen. Hver ny oppgradering gir litt mindre enn den forrige, men **aldri null**. Den 20. gir fortsatt over en femtedel av en fersk oppgradering.
- **Ingen tak i formelen.** Grensene som finnes, er tekniske: fart maks 1,6 × grunnverdi (fysikken tåler ikke mer), og ventetid minst 1,5 sekunder.
- **Ventetid regnes som «haste»:** `ventetid = grunn / (1 + effektiv)`. Den kan aldri bli null eller negativ, og hver oppgradering føles like stor i prosent.
- **Sjeldenhet** ganger steget: Common 1×, Uncommon 1,5×, Rare 2×, Epic 3×, Legendary 4×. En Legendary er altså fire Commons på én gang, men går gjennom samme kurve.

**Tabell fra testen** (Gull, bare Common-oppgraderinger på samme stat):

| Antall | Fart: rå → faktisk | Fart (m/s) | Ventetid (s) | Skuddfart (m/s) |
|---|---|---|---|---|
| 0 | – | 9,00 | 5,00 | 43,0 |
| 1 | +5 % → +5,0 % | 9,45 | 4,55 | 45,6 |
| 3 | +15 % → +15,0 % | 10,35 | 3,85 | 50,7 |
| 5 | +25 % → +23,8 % | 11,14 | 3,40 | 55,3 |
| 10 | +50 % → +39,3 % | 12,53 | 2,83 | 63,1 |
| 20 | +100 % → +58,1 % | 14,23 | 2,37 | 72,5 |

**Rekkefølge for et ferdig tall:**

```
grunnverdi (figuren)
  -> softcap(sum av oppgraderinger og gjenstander på staten)
  -> x filosofi og klubb (utenfor softcap: de er avveininger med en kostnad)
  -> x midlertidige effekter i kamp (Counter Punch-fart, Tiki-Taka-kjede)
  -> teknisk grense
```

Gjenstander og oppgraderinger legges i *samme* rå-sum. Da kan man ikke omgå kurven ved å blande kilder.

**Kortet viser:** «Movement Speed (Rare): 9.90 → 10.77 m/s». Det tallet kommer fra `Stats.preview()`, med alle multiplikatorer unntatt de midlertidige.

---

## 26. Sjeldenhet og rettferdige tilbud i flerspiller

**Forslag:** *samme sjeldenheter til alle, ulike stats.*

- Hver runde trekkes **sjeldenhetene** fra løpets frø og rundenummeret, likt for alle. For eksempel Common, Common, Rare.
- **Statene** på kortene trekkes per spiller, og filosofien vekter dem litt (Bruisers ser oftere Strength).
- Da er forventet verdi lik for alle, men tilbudene er ulike, slik det er bekreftet.
- **Startvekter** (bare til testing): Common 55 %, Uncommon 25 %, Rare 13 %, Epic 6 %, Legendary 1 %. Uten Rare eller bedre på tre runder blir ett kort minst Rare («pity»).
- Et kort vises bare hvis minst én av figurene dine kan ta imot det. Goalkeeping går bare til keeperen, og Special-kort bare til figurer med spesialtrekk.

**Kritikk av «alle får en oppgradering uansett»:** det demper snøball, men vinneren får fortsatt *seieren*. Hvis det viser seg for lite, kan taperen få ett av kortene løftet ett sjeldenhetsnivå. Ikke legg det inn før testing viser at det trengs.

---

## 27. Balanserisiko og uventede kombinasjoner

| Kombinasjon | Hvorfor farlig | Motspill eller grense |
|---|---|---|
| 20 × Shot Power | 72 m/s er langt over det keeperen rekker | Skudd over 40 m/s krever lengre lading (synlig). Keeper med Goalkeeping vokser med samme kurve |
| Speed + Acceleration + Counter Punch | Tre kilder ganges | Speed-taket på 1,6 × gjelder *etter* filosofien |
| Cooldown + Special Power på Troll | Stormløp nesten hele tiden, og langt | Ventetid minst 1,5 s. Troll kan fortsatt ikke svinge i stormløp |
| Strength på alle | Taklinger slår ned lenge, og egne spillere reiser seg straks | Stun maks 0,9 s, og 1 s immunitet etter at man har reist seg (del 1, avsnitt 7) |
| Control på kapteinen | Umulig å ta ballen fra | Control virker bare på vanlige taklinger, ikke på spesialtrekk (Snatch, Blast) |
| Alt på én figur | De tre andre blir pynt | Kurven gjør at den femte oppgraderingen på samme stat er verdt mindre enn den første på en annen figur. Det er den viktigste effekten av softcap |

**Det softcap ikke løser:** ulike stats på samme figur ganges fortsatt med hverandre (fart × skuddkraft × ventetid). Det er meningen, for det gir de vanvittige byggene. Men det betyr at noen kombinasjoner må testes på banen og ikke bare i tabeller.

---

## 28. Eksklusive spillerfarger i flerspiller

**Slik bør det virke:**

1. **Fast palett med 10 farger** som er valgt slik at alle par skiller seg, også for de vanligste formene for fargeblindhet. Hver farge har et **navn** og et **mønster** (Stripes, Hoops, Halves, Sash, Dots …). Da skilles to lag på mønster selv om fargene ligner.
2. **Verten (eller serveren) eier listen.** En spiller sender «ønsker farge X». Verten svarer «ja» eller «nei, tatt av Y» og sender den nye listen til alle. To samtidige ønsker løses ved at den som kom først til verten, vinner. Den andre får «nei» og blir stående på sin gamle farge.
3. **Bytte frigjør den gamle fargen** i samme melding.
4. **Frakoblet spiller** beholder fargen sin, merket som «reservert», til løpet er over eller verten frigjør den. Når spilleren kommer tilbake, får hen den samme fargen.
5. **Lobbyskjermen** viser alle ti fargene. Ledige er fulle, opptatte viser eierens navn, og reserverte er gjennomsiktige med en klokke.
6. **Datamaskinlag** får farger fra en egen liste som ikke brukes av mennesker (for eksempel grå, svart og hvit med ulike mønstre). Da kan et datamaskinlag aldri forveksles med en venn.

```
Lobby (eies av verten)
  colours: [{id, name, hex, pattern, owner: player_id | null, reserved_until: tid | null}]
  request(player, colour) -> ok | taken_by(player)
```

**Kamp mellom to:** siden fargene er unike, har de to lagene alltid ulike farger. I tillegg får hjemmelaget en rund markør under figurene og bortelaget en kantet. Det fungerer også uten farger.

---

## 29. Farger på figurene: konflikt med det som er bygget

**Dette må du vite:** den andre tråden gjorde i går kveld lagene tydelige ved å farge **kroppene** blå og røde (commit 8a09aab). Inky er blå, Chilli på hjemmelaget er blå. Min testskjerm bygger videre på det. **Det strider mot den nye regelen om naturlige farger.** Begge må endres.

**Forslag til arkitektur:**

1. **Tegningene genereres allerede av Python** (`tools/figures/oddball_*.py`). Der står draktfargene som egne konstanter (`HOME`, `AWAY`, `BLUE`, `RED`, `NAVY`).
2. Generer tegningene på nytt med **naturlige kroppsfarger** og drakten i to **nøkkelfarger** som aldri brukes ellers, for eksempel ren magenta (hovedfarge) og ren cyan (detaljfarge), hver med en lys og en mørk tone.
3. En **shader** bytter nøkkelfargene mot lagets palett når figuren tegnes. Skyggene beholdes, fordi lys og mørk tone mappes hver for seg.
4. Samme figur kan da stå på to lag med to ulike drakter, uten nye tegninger. `run/tint.gd` erstattes av denne paletten.

**Hardkodede lagfarger i koden i dag** (må gjennom en «TeamPalette»):

| Fil | Hva |
|---|---|
| `main.gd` | `MINE` blå og `THEIRS` rød for ringene under figurene |
| `hud.gd` | `"home"`/`"away"` fra `Looks`, og lagnavnene «GULLS» og «HEAT» |
| `select.gd`, `setup.gd` | Kortfarger etter hjemme/borte, «PLAYS FOR HEAT» |
| `looks/looks.gd` | `home`, `home_trim`, `away`, `away_trim` per utseende |
| `cast.gd` | Gammel kode med faste draktfarger (brukes ikke) |
| `run/tint.gd` | Blå og rød nyanse for omfarging |
| SVG-tegningene | Drakt og kropp i lagfarge |

**Skillet som trengs:**

```
CharacterDef      hvem figuren er (finnes)
CharacterState    denne figuren i dette løpet: oppgraderinger (rå-sum per stat), forbannelser
TeamIdentity      navn, kortnavn, merke, mønster, TeamPalette {primary, secondary, keeper, outline}
PlayerOwnership   spiller-id, farge fra lobbyen, hvilket TeamIdentity spilleren eier
TeamLoadout       (finnes) + palette, slik at kampen og tegningen får alt fra ett sted
```

**Klubbtilpasning:** alene bestemmer du alt selv. I flerspiller gir lobbyfargen hovedfargen. Navn, merke og mønster beholdes, og detaljfargen må ha nok kontrast mot hovedfargen. Det er som du foreslo, og det henger sammen.

---

## 30. Tilgjengelighet

- **Mønster på drakten** per lag (se 28).
- **Form på markøren** under figurene: rund for deg, kantet for motstanderen. Den du styrer, har en tykk gul ring som i dag.
- **Omriss:** figurene har allerede svart omriss. Legg til en tynn ytre kant i lagfargen når to lag ligner.
- **Klubbmerke** på brystet når figurene er store nok, og alltid på poengtavla og VS-skjermen.
- **Innstilling for fargeblinde:** bytter paletten til en med høyest mulig kontrast for valgt type, og gjør mønstrene tydeligere.

---

## 31. Backlog: ideer som venter

- **Evolusjoner** (utsatt 20. desember): når en figur har nok av visse oppgraderinger, kan den utvikle seg til en ny form med nytt utseende og en endret evne. Bør vurderes etter at påbyggssystemet (del 1, avsnitt 8) er testet, siden en evolusjon er et stort påbygg.
- Taperen får ett kort løftet ett sjeldenhetsnivå (26), bare hvis testing viser at det trengs.
- Passing som stat kan bli kuttet (24).

---

# Del 4: Kaos-hendelser (forslag, 20. desember kveld)

Tre hendelser som skal gi komedie og dybde uten at flerspiller føles som loddtrekning. Alle tall er startverdier for testing. Til sammenligning: utespillere løper 7,6 til 9 m/s, en takling slår ned i 0,32 s, og banen er 46 × 70 m.

## 32. Felles grenser for alle hendelser

1. **Alt er seedet.** Lobbyens seed og kampnummeret bestemmer hvilke hendelser som kommer, når de kommer og hvilken vei de går. Alle i en lobby får de samme.
2. **Speilvendt i flerspiller.** Når to spillere møtes, går hendelsen like nær begge mål, eller den kommer én gang hver vei (én per omgang).
3. **Varsel på minst 1,5 sekunder** med bilde *og* lyd før noe kan treffe. Ingenting treffer uten varsel.
4. **Fredet tid:** ingen hendelser under 3-2-1, de første 20 sekundene, 8 sekunder etter et mål, de siste 10 sekundene eller i overtime.
5. **Budsjett:** høyst to hendelser per omgang, og aldri to samtidig.
6. **Innstilling i lobbyen:** *Calm* (av), *Mild* (standard) eller *Full Chaos* (dobbelt så ofte, og alle typer).
7. **Rammer begge lag likt.** Ingen hendelse sikter på den som har ballen eller på den du styrer.
8. **Ferdighet skal lønne seg:** du skal kunne unngå alt, og helst lure motstanderen inn i det.

## 33. Pitch invaders

- **Hvem:** en tilskuer fra publikum (de samme figurene som på tribunen). Noen ganger to, hånd i hånd.
- **Når:** i *Mild* 40 % sjanse per omgang. Tidspunktet trekkes mellom 25 og 70 sekunder inn i omgangen.
- **Varsel, 2,0 s:** en pil i kanten av skjermen der de kommer inn, en stiplet linje over banen som viser hele veien, og et «OI!» fra publikum.
- **Bane:** rett linje fra den ene sidelinja til den andre gjennom den midterste tredjedelen. Aldri gjennom feltene, så ingen sjanser blir ødelagt foran mål.
- **Fart:** 6,5 m/s, jevn. Det er saktere enn alle utespillere, så de tar omtrent 7 sekunder over banen.
- **Treff:** du blir slått ned i 0,45 s, litt mer enn en takling. Mister du ballen, blir den fri og går ikke til motstanderen. Hver invader kan treffe hver spiller bare én gang, og keepere treffes aldri.
- **Ferdighet:** du kan løpe over linja rett foran invaderen så forfølgeren din blir truffet.
- **Komedie:** invaderen jubler når den treffer noen, og vakter jager den av banen på slutten.
- **Roguelite-kort senere:** *Security Deal* (invaderne går utenom laget ditt), *Fan Favourite* (de gir laget ditt high five og 1 s fart i stedet).

## 34. Laser fra tribunen

- **Ikke styringen.** Laseren endrer aldri hvordan du styrer, bare hva du ser.
- **Varsel, 1,5 s:** en rød prikk dukker opp ved sidelinja, med en svak summelyd. Den kryper mot nærmeste spiller som verken har ballen eller er den du styrer, i 4 m/s.
- **Unngå den:** prikken er tregere enn alle. Står den på samme spiller i 1,2 s sammenhengende, blir det blink. Hvis ikke, slokner den etter 4 s.
- **Effekt, 1,5 s:** en mild «gjenskinn-sky» med 4 m radius rundt spilleren, 50 % gjennomsiktig. Den ligger på banen, ikke på skjermen, så alle ser den likt på én skjerm. Ballen og omrisset av spilleren tegnes alltid over skyen. En CPU-spiller i skyen tenker tregere (`cpu_think` × 1,5), så det rammer datamaskinen også.
- **Grenser:** én gang per minutt. Aldri innenfor 12 m av et mål mens noen lader et skudd.
- **Tilgjengelighet:** ingen blinking, bare én myk oppbygging og nedtoning. Med «Reduce flashing» på blir skyen en grå toning uten lys.

## 35. Vær og synergier

- **Varslet på forhånd.** Værmeldingen for neste kamp vises på kortskjermen etter kampen («Next: Granite Town · Rain»). Da kan du velge oppgradering ut fra været, og det er der dybden ligger.
- **Hyppighet:** ingen vær i oppvarmingskampen. Ellers 40 % sjanse, aldri samme vær to kamper på rad, og likt for alle i lobbyen.
- **Grense:** været endrer ingen figur mer enn ±10 % totalt. Synergier følger figurens tagger og vises på figurkortet med et lite ikon.

| Vær | Bane og ball | Synergi (+) | Ulempe (−) |
|---|---|---|---|
| **Rain** | Ballen ruller 15 % lenger. Taklinger glir 20 % lenger | `slimy` og `hopper` (Inky, The King): +6 % fart | `hot` (Chilli): Blast-rekkevidde −10 % |
| **Wind** | Ball i lufta driver 1,5 m/s sidelengs. Medvind +5 %, motvind −5 %. Vinden snur til andre omgang | `bird` og `flier` (Gull, Moth): spesialtrekk varer 10 % lenger | `lightweight`: −3 % fart i motvind |
| **Heat** | Spesialtrekk lader 10 % saktere | `hot` (Chilli): Blast-rekkevidde +20 % | `cold` (Yeti): keeper reagerer 5 % senere |
| **Snow** (senere) | Ballen stopper 15 % fortere | `cold` (Yeti): +8 % | `metal` (Bucket): glatt, svinger videre |

Merk: Inky er blekkspruten og The King er frosken. Begge passer for regn, så regnsynergien går til `slimy` og `hopper`.

## 36. Anbefalt rekkefølge

1. **Vær først.** Det er mest dybde for minst arbeid, fordi kampen allerede leser lagregler som `accel` og `pace`. Det trengs et nytt `weather`-felt og tagg-mods i `run/loadout.gd`.
2. **Pitch invaders.** Ny figur i `match.gd` med fast bane. Enkel å teste fordi alt er forutsigbart.
3. **Laser sist.** Den krever mest tegnearbeid og tilgjengelighetsvalg.
