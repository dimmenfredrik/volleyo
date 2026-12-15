# Volleyo • Game Design Document v0.3

**The Academy · Fotball, lagbygging og en liga du kan vinne alene eller med venner**

Versjon 0.3 · Felles designdokument for Fredrik, Claude og ChatGPT

Fredrik tar designavgjørelsene. Dette dokumentet er felles grunnlag og kilde til sannhet for den nye spillmodusen. En nyere uttrykkelig avgjørelse fra Fredrik går foran et eldre eksempel.

## Slik samarbeider vi

Dokumentet ligger i dimmenfredrik/volleyo som docs/VOLLEYO_GDD.md. Bruk siste versjon før hver arbeidsøkt. Begge assistenter kan foreslå endringer, utfordre valg og foreslå forbedringer. Et forslag flyttes til **Besluttet** først når Fredrik har godkjent det. Ved uenighet beholdes begge forslag under **Åpent** sammen med hva som kan avgjøre saken. Oppdater endringsloggen i samme pull request. Unngå parallelle endringer i samme avsnitt. Classic og Road to Glory holdes urørt. Ny prototype utvikles isolert på egen gren.

Tilhørende filer:
- docs/MODEL_COMPARISON_v0.2.md · modellrapporten som anbefalte M1-B (engelsk).
- Simuleringsskriptene og rådata ligger utenfor repoet, i prosjektmappen venne-liga/gdd/sim/ (v0.1) og venne-liga/gdd/sim/v2/ (v0.2). De er forskningskode, ikke spillkode.

**Besluttet** beskriver ønsket spilleropplevelse. **Test** er en konkret hypotese som kan endres etter spilltesting. **Åpent** trenger en avgjørelse. Navn, spillerutgaver og tall i eksempler er illustrasjoner.

## 1. Hva spilleren skal få til

Bygg et lag over en sesong. Vinn ligaen ved å finne spillere som gjør hverandre bedre, og tilpass deg hvem som er tilgjengelig i den enkelte situasjonen. En fotballfan skal kunne se verdien av et innlegg til en god hodespiller. En erfaren manager skal kunne oppdage en overraskende måte å vinne med en oversett spiller på.

**Eksempel på et vellykket valg**. Du har Antony med en egenskap som blir bedre hver gang den aktiveres på nytt. Du finner en relic som kan gjenta aktiveringen til spillere med nummer 7. I butikken får du valget mellom å hente Messi og å skaffe Antony en ny drakt. Begge veier skal kunne gi mening. Neste sesong kan den samme drakta ha liten verdi.

Fire grunnsteiner styrer designet.

| Grunnstein | Hva spilleren gjør |
|---|---|
| Players | Velger hvem som skal spille, holdes igjen og utvikles |
| Combinations | Oppdager fotballmønstre ved å prøve dem i kamp |
| Relics | Setter sammen og ordner effekter som kan forsterke hverandre |
| Secrets | Oppdager skjulte vilkår som låser opp nye muligheter i senere sesonger |

Vurder sterke kombinasjoner etter hvor vanskelige de er å bygge, hvor ofte de virker, hva de koster og hvilke motsvar motstanderen har. Bevar sjeldne, spektakulære resultater. Undersøk særlig enkle valg som slår nesten alle alternativer i mange forskjellige lag.

## 2. Sesong og flerspiller

**Besluttet**

- 16 lag. Alle møter hverandre én gang. Hver manager spiller 15 kamper. Seier gir 3 poeng, uavgjort 1 og tap 0. Flest poeng vinner ligaen.
- Én spiller møter 15 datastyrte fotballklubber. Tre venner møter hverandre og 13 klubber. Ledige plasser fylles av klubber med egen identitet. Bare menneskelige managere deltar i managerdraften.
- Alle i lobbyen spiller med samme akademi og vanskelighetsgrad. Hver manager bygger sin egen tropp. Første akademi er The Academy.
- Velg spillere i draften. Første kamp spilles med null relics. Etter kampen får du inntekter og kan handle eller spare. Det er 14 ordinære butikkvinduer før sesongens siste kamp.
- I vennedueller låser begge angrepsvalgene samtidig. Deretter velger begge forsvar samtidig. Vis resultatet når begge har bekreftet. Spillere som er ferdige kan følge andre kamper.
- Planlegg for bytter mellom venner. Vis ligamesteren først på sluttskjermen, deretter rekorder som Biggest Attack og Biggest Save.
- Mål for sesongen er 35–50 minutter i vanlig flerspiller. Classic videreføres separat som kort partyspill. Road to Glory er et eget prosjektspor.

**Test**. Tre faser med fem kamper og én sammenhengende tabell. Bruk AI-progresjon D fra modellrapporten som utgangspunkt. Klubbene utvikler seg etter en felles terminplan, med moderat vekst og flere egne kombinasjoner og relics sent i sesongen. Mål om man fortsatt kjenner at laget vokser. Test én enhet per manager.

**Åpent**. Tiebreak, handelsvinduer, regler mot gavehandler, nøyaktig draftformat, spillerduplikater hos virkelige klubber, om tilbud skal være identiske mellom venner og hvem som velger akademi i lobbyen.

## 3. Spillere og tilgjengelighet

**Besluttet retning**. Behold individuelle grunnverdier som kan oppgraderes. Gå bort fra samlet OVR som mål på hvem som er best. Posisjon, traits, draktnummer og situasjon bestemmer hvilke muligheter en spiller åpner. Kjente stjerner kan ha attraktive egenskaper. Spesialister må få situasjoner der de er førstevalget.

**Test**. Gi to vinger samme grunnangrep og grunnforsvar. La ulike aktive og passive egenskaper skille dem. Sammenlign en spiller som skaper mange kombinasjoner med en som er svært sterk i ett bestemt oppsett. Sjekk om en grunnverdi alene blir et nytt universelt sorteringskriterium.

Draktnummer skal være synlig. Test effekter for partall, oddetall, nummer 7 og 10, høye numre og tallsummer. Et eksempel er 66 + 33 + 1. Slike vilkår hører hjemme i relevante effekter. Alder og nasjonalitet kan vente. Super Sub-egenskaper kan gi benken en egen rolle (fra v0.1).

### Kampens første testoppsett

| Ressurs | Testverdi |
|---|---|
| Ordinære angrep | 4 per lag, 2 per omgang |
| Spillere i situasjonen | 5 når nok er tilgjengelige |
| Deltakere | Velg 1–3 og angi avslutter |
| Recycles | 3 per kamp, resten beholdes etter pause |
| Keeper | Automatisk siste forsvarslinje |
| Aktive relic-plasser | 5 |
| Troppskandidat | 11 startere og 11 reserver, sammenlign med 5 reserver |
| Manuelle innbytter | 3 som første forsøk |

### Rotasjon og pause

**Besluttet retning**. Spillere som deltar går midlertidig ut av rotasjonen. Når utvalget er oppbrukt, blandes spillerne på nytt med reserver. Pausen gir manageren kontroll over neste omgang. Vis dette som bevegelser, hvile og innbytter på fotballbanen. Hver kopi av en spiller har sin egen tilgjengelighet.

**Test**. La ubrukte alternativer bli stående til de deltar eller byttes gjennom Recycle. Fyll ledige plasser fra kvalifiserte, uthvilte spillere på banen. Ved tom rotasjon prøves posisjonstilpassede reservebytter før neste utvalg. Behold én keeper og ti utespillere på banen. Vis hvem som går inn og ut. I pausen kan manageren prioritere startere, gjøre manuelle innbytter og se førsteomgangens bidrag. En ny rotasjon krever en tydelig forklaring i kampbildet.

**Åpent**. Teller automatiske bytter mot innbyttergrensen? Bruker angrep og forsvar samme hvileperiode? Hvor lenge kan en ubrukt spiller gi passive bonuser? Test om en stopper kan beholdes hele kampen uten kostnad. Hvis utvalget blir lite, vis tilgjengelige alternativer og sørg for at kampen kan fortsette. Unngå dobbeltføring av samme spillerinstans.

## 4. Kamp og informasjon

**Besluttet**

1. Vis hvem som vant eller mistet ballen. Posisjon, forrige involvering og individuelle egenskaper skal påvirke hvem som kan delta.
2. Velg spillere. Recycle lar deg beholde enkelte alternativer og erstatte resten. Spillet foreslår naturlig pasningsrekkefølge. Manageren velger avslutter.
3. Før bekreftelse vises individuelle verdier, roller, draktnumre, traits, lesbare relic-effekter og risiko for kontring. Hold alle kombinasjoner skjult frem til aktivering, også tidligere oppdagede. Skjul beregnede delsummer, endelig styrke og rangering av valgene. Denne regelen erstatter linjen fra v0.2 om å vise gjenkjente kombinasjoner og nivået deres før bekreftelse.
4. Velg forsvar manuelt, også mot datastyrte klubber i første spilltest. Motspill må kunne forstås ut fra fotballen. Test å vise angriperne og rekkefølgen når valgene er låst, mens sluttsummen fortsatt er skjult.
5. Avslør bidragene i rekkefølge. La spillerne, kombinasjonene og relicsene lyse opp når de aktiveres. Øk lydtone og tempo underveis. Vis totalen og la spilleren gå gjennom regnestykket etterpå. Tillat rask avspilling.
6. Ett vellykket angrep gir ett mål. Et enormt angrep gir en ekstra feiring og kan sette rekord. La uavgjort stå ved full tid.

### M1 som utgangspunkt for spilltesten

Bruk M1-B fra MODEL_COMPARISON_v0.2.md som referanse. Beregn rest = Attack − Defence. Ved rest ≤ 0 blokkerer forsvaret. Ved positiv rest opp til og med keeperens verdi blir det redning. Større rest gir mål. Likhet i forsvars favør er en testregel. Ved like valg, aktiveringer og forutsetninger skal utfallet være likt. Ingen ekstra tilfeldighetsprøve for mål.

| Attack | Defence | Keeper | Utfall |
|---:|---:|---:|---|
| 280 | 300 | 100 | Blokkert |
| 380 | 300 | 100 | Keeper redder 80 |
| 400 | 300 | 100 | Keeper redder 100 |
| 450 | 300 | 100 | Mål |

Behold separat justering av keeperbidrag og traitstyrke, posisjonsbasert kontringsrisiko og en testbar belønning for defensive kombinasjoner. Nye rolleverdier krever ny kalibrering. Bruk M4 som alternativ hvis forsvarsvalget blir for enkelt. Biggest Save kan måles som største positive rest keeperen faktisk stoppet.

**Kontringer**. Et mislykket ordinært angrep kan gi en gratis kontring. Kontringer kan aldri starte nye kontringer. Tre naturlige angripere skal fortsatt ha dekning bak seg. To offensive backer kan åpne store rom. En defensiv midtbanespiller som holder igjen skal hjelpe. Test overgangen fra én til to forsvarere spesielt. Avgjør alle ventende kontringer før sluttresultatet fastsettes. Tilby tidlig avslutning bare når ledelsen ikke kan hentes inn selv med alle mulige ekstraangrep. Tillat videre spill for rekorder.

**Åpent**. Hvordan begge lags tilgjengelighet låses i samtidige dueller, rekkefølgen ved to utløste kontringer, og om man kan gi avkall på et angrep for å beskytte resultatet. Kan manageren endre hele pasningsrekkefølgen, eller bare velge avslutter? Hva gjør et angrep med én eller to spillere verdt å velge? Modellrapporten fant 0 % mål med én spiss, slik at tre angripere ble nesten dominerende. Hvilke bonuser kan stables? Hvordan skal vanskelighetsgrader og skader skaleres?

## 5. Kombinasjoner, trening og relics

**Besluttet retning**. Få grunnkombinasjoner kan gi mange muligheter gjennom overlappende traits og spillsituasjoner. Et bestemt spillerpar i troppen garanterer aldri at begge er tilgjengelige samtidig. Spillerne får ingen permanent kombinasjonsbok, liste over krav eller fremdriftsteller for hemmeligheter.

- En solospiller kan bli svært sterk med riktig trening, individuelle evner og støtte fra ubrukte medspillere. Test at dette krever investering og fortsatt kan lykkes på høy vanskelighetsgrad.
- To spillere kan skape en spesifikk samhandling, som innlegg og hodespill. Tre kan bygge lengre kjeder, men kan eksponere forsvaret. Hvilke spillere du sender frem må bety noe.
- Test eksplisitte passive egenskaper blant ubrukte spillere i det aktuelle utvalget. Test om mannsmarkering gjør gjentatte valg mindre opplagte. Gi defensivt spesialiserte lag tilsvarende muligheter til å bygge store redninger.
- Training Sessions oppgraderer bestemte kombinasjoner gjennom sesongen. Test tilbud blant kombinasjoner du allerede har spilt denne sesongen, slik at ukjente krav forblir hemmelige. En mulig relic har 2 av 4 sjanse til å oppgradere det du akkurat spilte. Test at oppgraderingen først gjelder neste gang.
- Aktive relics behandles fra venstre mot høyre. La manageren endre rekkefølgen mellom kampene. Tillat flere multiplikatorer og gjentatte aktiveringer. Gi hver aktivering et opphav og stopp sirkulære kjeder uten å kutte legitime, lange kombinasjoner.
- Prioriter situasjonsbestemte effekter. En økonomisk relic bruker en av de samme fem plassene. Man skal normalt ønske å handle. En sjelden seier uten relics kan være mulig med sterk trening og tropp.

**Test**. La sjansebaserte effekter bruke en reproduserbar trekning med synlig sannsynlighet. Før logg over utløsende valg, trekning, verdi og resultat. Skill disse fra det endelige målkriteriet. Test grunnverdier og synlige effekter med nye spillere som får forklare resultatet med egne ord.

## 6. Penger og butikk

**Besluttet rente**. Hver kamp gir £1M i rente per hele £5M i oppspart saldo. Beregn på nytt etter hver kamp.

`rente_i_millioner = floor(oppspart_saldo_i_millioner / 5)`

| Oppspart saldo | Rente |
|---:|---:|
| £0–4M | £0M |
| £5–9M | £1M |
| £10–14M | £2M |
| £15–19M | £3M |
| £20–24M | £4M |
| £25M | £5M |
| £40M | £8M |

**Antakelse for testen**. Bruk saldoen ved avspark etter forrige butikk. Krediter renten én gang ved kampslutt sammen med kamppremien. £9M ved avspark og £5M i kamppremie gir £15M ved butikkåpning. Tidligere renter som er spart, teller ved neste avspark. Foreløpig brukes satsen uten øvre tak. Fredrik ønsker fortsatt at investeringer underveis skal være attraktive.

**Balansetest**. Med £0M fra start, £5M per kamp og ingen kjøp er saldoen etter fem kamper £36M og etter ti kamper £123M. Sammenlign fortløpende investeringer, moderat sparing og lang sparing med samme terminliste og tilbud. Mål både poeng, kjøpekraft og når en spiller begynner å dominere. Et eventuelt rentetak krever en egen avgjørelse.

**Kompakt butikk**. Test to synlige spillere, to synlige relics, to pakker, betalt reroll, salg og mulighet til å gå videre uten kjøp. Ingen fritekstsøk etter spillere. Eksempelpriser, £6M/£5M/£4M for seier/uavgjort/tap og eventuelle pakkepriser er testverdier. Ekstra belønninger kan variere med motstander og progresjon (fra v0.1).

- Pakker kan inneholde spillere, relics, trening, Club Operations eller Special Contracts. Vis pris, antall tilbud og hvor mange man får velge før kjøpet. Når pakken er åpnet, kan den skippes uten refusjon.
- Club Operations er målrettede engangsvalg som ny drakt, individuell forbedring og ekstra trening.
- Special Contracts er sjeldne valg med tydelig kostnad eller risiko. Vis konsekvensene før bekreftelse. Test spillerkopiering. Bevar gyldig tropp og naturlige roller.
- Åpent er blant annet posisjonsendring, dupliserte draktnumre, antall lagrede engangsvalg, troppsgrenser og kjøp ved full tropp.

## 7. Ready og tid

**Besluttet**. Singleplayer har ubegrenset butikktid. I multiplayer viser butikken en felles teller, eksempelvis «3/6 READY». Hver manager kan trykke Ready på og av før runden er låst. Når siste manager er klar, går alle videre med én gang. Tid til å prate og vurdere handler er en del av opplevelsen.

**Test**. Start en felles 45-sekunders butikk når alle kampene i runden er ferdige. Fjorten besøk gir maksimalt 10 minutter og 30 sekunder før eventuell ekstra tid. Prøv andre tempo senere.

- Ved 3/6 går én ny bekreftelse til 4/6 og samme spillers tilbaketrekking til 3/6.
- Ved 5/6 og siste bekreftelse låses butikken én gang. Senere meldinger fra gammel runde ignoreres. Om tiden løper ut samtidig, skal neste kamp fremdeles starte bare én gang.
- Test at kjøp og handler krever at man først trekker Ready tilbake. Ved tidsutløp behold penger og ferdige kjøp. Avklar hvordan åpne pakker, ventende handler og frakobling håndteres før nettversjonen.

## 8. Hemmeligheter og Relic Collection

**Besluttet**. Hemmelige fotballsituasjoner, historiske trioer og absurde sammentreff kan låse opp relics permanent. Belønningen skal være anvendelig i andre lag og senere sesonger. Selve oppdagelsen skal føles overraskende.

Relic Collection viser oppdaget antall og totalt antall relics. Låste plasser vises som svarte kort uten navn, effekt eller krav. Når en relic avsløres, vis illustrasjon, navn og lesbar effekt slik at spilleren kan planlegge nye interaksjoner. Bevar hemmelighetene rundt hvilke spillerkombinasjoner som finnes.

**Åpent**. Egen visning for tilgjengelige, uoppdagede relics, personlige statistikker, regler for felles utvalg i lobbyer og hvem som beholder en oppdagelse i multiplayer.

## 9. Visuell retning og framtidige akademier

The Academy har engelsk 90-tallspreg, murstein, regn, gamle tribuner og flomlys. Utforsk overgang fra lokalbane til intens tittelkamp. Bruk uttrykksfulle pikselfigurer, tydelig stilling og klokke, synlig trussel og lesbare kremfargede spillerflater. La formasjonen og fotballhandlingene forklare valgene. Endelig kameravinkel og kampvisning velges etter spilltest. Klubber kan ha ulike styrker, kombinasjoner og særregler for elitekamper. Særregler forklares på forhånd. Generiske handlingskort fra Road to Glory overføres ikke automatisk (fra v0.1).

Kun The Academy utvikles først. Øvrige konsepter er en idébank. Akademier kan endre drakter, stadion, farger, kort, lyder og startregler. Behold plassering av sentrale kontroller.

| Akademi | Inspirasjon | Mulig særpreg |
|---|---|---|
| La Academia | Spansk kveldssol og mosaikk | Flere Recycles |
| Total Football | Nederland og oransje geometri | Flere angrep |
| Youth Academy | Portugisisk kyst og treningsfelt | Spillerutvikling |
| Galácticos | Spania, hvitt og gull | Tidlig Icon |
| Catenaccio | Italienske tribuner og bannere | Forsvar og kontring |
| The Gambler | Brasiliansk gatefotball | Uventede oppgraderinger |
| The Tactician | Tyske ståtribuner og industriell arkitektur | Flere spillere å velge mellom |

## 10. Fra modellrapport til første prototype

**Bakgrunn**. MODEL_COMPARISON_v0.2.md anbefalte M1-B etter 49 000 valideringskamper. Omtrent 2,9 mål per kamp, 24 % uavgjort og 4,8 % målløse kamper gjaldt den tidligere ratingbaserte modellen. Testen med én spiss ga 0 % mål. I flere kontringsscenarier ga én forsvarer 89–97 % baklengs når kontringen først oppsto, mens to ga omtrent 3–5 %. Profilene var simulerte. Nye rolleverdier, rotasjon og passive effekter må prøves på nytt.

**Foreslått neste oppgave etter godkjenning**. Én spillbar, isolert kamp med to faste lag og reproduserbare situasjoner. Bruk en enkel visning og mulighet for å velge mellom vanlig sesongstart uten relics og et ferdig utviklet testlag. Legg full butikk, sesong, samling og nettspill til senere milepæler.

| Situasjon | Hva testen skal vise |
|---|---|
| Antony med nummer 21 og deretter 7 | Om draktvalg og gjentakelser gir en ny grunn til å beholde ham |
| Solo, par og tre mot samme forsvar | Om riktig valg endrer seg med støtte, trening og kampstilling |
| To backer frem med og uten dekning | Om spilleren forstår risikoen, og om én spiller blir obligatorisk |
| Brukt spiller, kopi, Recycle og pause | Om rotasjonen er forståelig og kampen alltid kan fortsette |
| Siste angrep ved uavgjort | Om spilleren vurderer å beskytte poenget |
| To relics i motsatt rekkefølge | Om effekten følger reglene og kan forklares etterpå |

Mål faktisk tid per kamp, hvor ofte spilleren velger én, to eller tre, og om nye spillere forstår hvorfor det ble scoring eller redning. Spørsmål fra v0.1 som fortsatt gjelder: Kan en spiller med svakere grunnverdier være riktig valg på grunn av lagkameratene, også uten relics? Endrer spilleren oppførsel ved 1–1 i siste angrep når en kontring kan koste et poeng? Kan en nybegynner forklare hvorfor en kombinasjon virket etter å ha sett den én gang? Registrer valgene slik at vi ser hva som førte til hvert mål. 90 sekunder er et tidsbudsjett. La den første menneskelige spilltesten avgjøre hva som trenger mer arbeid.

## Avklaringer ved innarbeiding av v0.3

Disse punktene ble funnet da v0.3 ble slått sammen med v0.2. Nyere avgjørelser er lagt inn. Fredrik bør bekrefte dem.

- **Kombinasjoner før bekreftelse.** v0.2 (Fredrik 15.12.2026) sa at gjenkjente kombinasjoner og nivået deres vises før bekreftelse. v0.3 skjuler alle kombinasjoner til aktivering, også tidligere oppdagede. v0.3 gjelder. Simuleringsprofilene i modellrapport v0.2 antok at kombinasjoner vises, så ferdighetsresultatene der må testes på nytt.
- **Startrelic.** v0.1 hadde «velg én av tre startrelics før draften». v0.3 sier at første kamp spilles uten relics. v0.3 gjelder, og den gamle regelen er fjernet. Modellrapporten testet startrelic som et valgfritt tillegg.
- **OVR.** v0.1 brukte rating som valgkriterium. v0.3 går bort fra samlet OVR og bruker individuelle grunnverdier. Modellrapporten er ratingbasert, og M1-B må kalibreres på nytt med nye rolleverdier.
- **Benk.** v0.1 hadde 5 på benken og 3 innbytter. v0.3 tester 11 reserver mot 5. Begge står som test.
- **Forsvar mot datastyrte klubber.** Claudes gjennomgang foreslo automatisk forsvar mot AI-klubber. v0.3 bestemmer manuelt forsvar også mot AI i første spilltest.
- **Rente og Ready.** Bare v0.3 har regler for dette, så det finnes ingen konflikt. Renten er £1M per hele £5M etter hver kamp. Tidspunktet og at satsen ikke har tak er testantakelser. Ready kan slås av og på til alle er klare. Singleplayer har ubegrenset tid.

## 14. Fase 1 — spillbar prototype (engineering notes, English)

Written by Claude Code while implementing the first playable match on
`claude/project-thread-t5vbrk`, per Fredrik's Phase 1 brief (not itself a
design document — see the separate Phase 1 report for the full writeup).
Kept here, in English, the same way MODEL_COMPARISON sits beside the
Norwegian GDD: implementation-facing notes about a design doc, not a
replacement for it. The GDD's own version stays v0.3 — nothing here
overrides a Besluttet line above; it records what Phase 1 built and
found while trying to satisfy it.

**Besluttet (built, working)**. `src/academy/engine.js`: deterministic
M1-B resolution, role-based values (no OVR), traits, offensive and
defensive combinations (hidden until confirmation, in the order GDD §5
lists), passive contributions restricted to the five-minus-selected
group (Decision 5A), counters (position-exposure based, cannot chain),
separate attack/defence rotation pools with Recycle and a reserve/
reshuffle fallback, halftime substitutions. `tools/academy-mockup/`: a
playable page against a simple AI, with a `?test=1` dev-fixture mode
(Fortress/Lone Star/Understudy/11-reserve squads) that never changes the
standard relic-free first match. `tests/academy-engine.js`: node
invariant tests. `tools/academy-sim/`: a new, reproducible simulation
harness (the original venne-liga/gdd/sim scripts were not recoverable in
this session — see the Phase 1 report).

**Test (calibration values, all configurable in `ACADEMY.CONFIG` /
`BASE_VALUES`)**. Equal-within-position base values (CB 32/78, FB 48/64,
DM 48/70, CM 62/55, AM 80/38, W 86/30, ST 94/22, attack/defence);
keeper 20 (+8 Safe Hands); "one defender per attacker" defending line,
not the whole available five; combo bonuses 5-20; counter base risk
6%, +14%/exposure point. Baseline calibration (smart AI both sides)
lands at 3.0 goals/match, inside the 2.5-3.5 reference band, but draws
(0.4%) and goalless matches (0.4%) are well under the 20-30%/4-10%
reference bands — see the Phase 1 report for why, and for the full
solo/duo/trio, defensive-specialist, passive-support, keeper and AI-
quality batches.

**Åpent (unresolved, needs Fredrik)**. (1) Decisions "2B" and "3C" in
the Phase 1 brief referenced an original lettered option list for
counter-sequencing and the rotation/sub-count question that this
session does not have — it was never written down in lettered form in
this conversation. Phase 1 proceeded with a documented default for both
(see the Phase 1 report) rather than inventing what B/C meant; please
confirm or correct. (2) At baseline, 3-player attacks remain
meaningfully stronger than 1- or 2-player attacks against a matched
smart defence (size-3 ≈76% goal rate vs size-1 ≈0% without a specialised
build) — the small-attack *mechanism* (no keeper scaling, investment-
based traits/combos, "Individual Brilliance" fallback) is in place and
demonstrably lets a specialised solo build score reliably, but the
*baseline* tuning still favours committing three. Needs another
calibration pass once real traits/relics exist, not just test values.
(3) Defence-selection mechanics for a single isolated match (what
"choosing defence manually" means beyond engaging up to 2 players) were
not fully specified in the GDD; Phase 1's reading is documented in the
report as an assumption, not a confirmed mechanic.

## 15. Fase 1.1 — meningsfulle valg, rotasjon og variasjon (engineering notes, English)

Written by Claude Code implementing Fredrik's Phase 1.1 brief ("MEANINGFUL
DECISIONS, PLAYER ROTATION AND MATCH VARIETY") on the same branch, after
an external playtest of Phase 1 reported: the same players appearing
repeatedly, defensive choices feeling obvious, and the engine rewarding
"picking the biggest available numbers." Same convention as §14: engineering
notes about the GDD, not a replacement for it; nothing here overrides a
Besluttet line above.

**Besluttet (built, working)**. Three confirmed Phase 1 implementation bugs
fixed: (1) player availability was a flat base-value sort, not weighted
rotation — replaced with three selectable rotation algorithms
(`CONFIG.rotationMode` = weighted+cooldown / weighted-no-repeat-until-
refresh / hybrid+coverage; shipped default: weighted+cooldown, it matched
the validation targets best while tying for the most variety — see the
Phase 1.1 report for the comparison). (2) a rest-counter off-by-one let a
player reappear immediately after being used — fixed. (3) Recycle re-sorted
by base value, defeating its own purpose, and could lose the players the
manager meant to keep — rewritten to guarantee kept players survive and
draw only the needed replacements, without advancing unrelated rest
timers. Defence is now a genuine manual 1-3 engagement with no invisible
auto-fill line (previously capped at a hidden 2 regardless of the
manager's actual choice). An explicit, previously-dead "automatic reserve
rotation" path now exists, separate from manual subs. Recovery Pace was a
structural no-op (committed attackers were unconditionally excluded from
counter-defending, so the trait's own description was never true) — fixed
and regression-tested, along with Stopper/Defensive Wall, Holder, Playmaker
and Calm Head. Card UI now shows both ATT and DEF on every card (the
relevant one emphasised) with trait effects written out, not hover-only;
the halftime screen shows outgoing/incoming players side by side with
their values and traits, with no explicit "best choice" recommendation;
the reveal sequence now opens with a one-line plain-football-language
result, keeps the detailed breakdown inspectable below it, and adds
mute/skip controls (respecting `prefers-reduced-motion`). Ten+ developer
test fixtures exist (`?test=1`), each with a visible match seed and a
same-seed replay control.

**Test (calibration values, all configurable in `ACADEMY.CONFIG`)**. The
calibration pass (`tools/academy-sim/calibration-1.1.js`) found that, even
after the rotation/defence fixes, a flat (fully additive) attack-size sum
meant 3 attackers structurally and almost always outscored even an
optimally-chosen 3-defender line, because attack-heavy position values
(AM 80/W 86/ST 94) simply run higher than defence-heavy ones (CB 78/FB
64/DM 70) — measured as a generic "always commit three" policy beating an
otherwise-equally-capable experienced policy in ~84% of matches, well past
the brief's own "no generic strategy should win >60%" target. Added
`CONFIG.attackSizeDiminish = [1, 0.8, 0.5]`: each attacker beyond the
strongest (ranked by their own base value, so the single best attacker is
never discounted) contributes a diminishing share of their own base value
— not a change to the M1-B remainder formula, base values, or keeper. Two
bounded calibration iterations brought the always-three win rate down to
~62-65% (N=1,500-10,000) — closer to, but not fully inside, the ≤60%
target; see the Phase 1.1 report for the honest remainder. At the
realistic "experienced vs experienced" baseline (N=10,000, unseen seeds):
~2.3-2.4 goals/match for the two real squads (inside the 2.5-3.5 band's
lower edge) but ~1.7 for an identical-squad mirror (below it); draws
~33-37% (slightly above the 20-30% band); goalless ~4-5% for the real
squads (inside the 4-10% band) but ~13% for the identical-squad mirror.
The "no guaranteed win from sorting visible base values alone" target is
now met: a highest-base-vs-highest-base mirror produces a near-coinflip,
mostly-goalless result rather than the original 100%-win/zero-conceded
pattern. A fully-invested solo specialist (Solo Run + Dribbler + Flair)
still converts a genuine solo attempt only ~1% of the time in the
calibration run — the brief's "a fully invested solo build may become
exceptionally powerful" intent is not yet reached; flagged as open below
rather than patched blindly within the bounded iteration budget.

**Åpent (unresolved, needs Fredrik)**. (1) Solo-build investment payoff:
even the dedicated Lone Star squad's solo attempts rarely convert — the
"ordinary solo should rarely score, but an invested solo should become
genuinely strong" asymmetry needs its own calibration pass (bigger
Solo Run/Dribbler/Flair bonuses, or a dedicated solo combo bonus), which
the bounded §10 iteration budget did not reach. (2) The always-three win
rate (~62-65%) is still a few points above the brief's own 60% ceiling;
further tuning would need either a 3rd `attackSizeDiminish` iteration or a
complementary defence-side lever, both deferred rather than chased past
the bounded budget. (3) `tools/academy-sim/sim.js`'s defence-policy
signature doesn't expose the opponent's actual locked-in attack size/
participants to the simulated defender, unlike the real UI ("show the
attackers once locked in" — §3) — fine for Phase 1's original AI, but it
understates how much a defence policy that *can* see the incoming attack
would close the gap; worth extending before the next calibration pass.
(4) Mute/skip in the reveal sequence covers the single outcome sound cue;
a fuller per-contribution escalating sound sequence (§9's "short
escalating sound effects" in full) was treated as the lower-priority half
of an "if practical" requirement given the bounded budget.

## Endringslogg

- **Fase 1.1 (engineering notes added, no version bump)** · Added §15 documenting the Phase 1.1 rework on `claude/project-thread-t5vbrk`: weighted player rotation (3 selectable modes), genuine manual 1-3 defender selection (no auto-fill), Recovery Pace and Recycle bug fixes, card/halftime/reveal UI rework, 10+ seeded test fixtures, a calibration pass and its one engine-balance lever (`CONFIG.attackSizeDiminish`), and four open items for Fredrik (solo-investment payoff, the remaining always-three edge, the simulation harness's defence-policy blind spot, and the partial sound-cue scope). No Besluttet/Test/Åpent line from §14 was changed; Classic and Road to Glory untouched.
- **Fase 1 (engineering notes added, no version bump)** · Added §14 documenting the Phase 1 playable-match implementation on `claude/project-thread-t5vbrk`: what was built, the test calibration values used, and three open items for Fredrik (the 2B/3C option-wording gap, the size-3-vs-size-1/2 baseline imbalance, and an assumption about defence-selection mechanics). No Besluttet/Test/Åpent line above was changed. Game code added under `src/academy/`, `tools/academy-mockup/`, `tools/academy-sim/`, `tests/academy-engine.js` — Classic and Road to Glory untouched.
- **v0.3** samler ny retning for spillere, skjulte kombinasjoner, rotasjon, pause, trening, relics, opplåsning og økonomi. Første kamp starter uten relics. Ny sats gir £1M per hele £5M. Ready kan trekkes tilbake inntil alle er klare. M1-B er utgangspunkt for prototypen. Ved innarbeiding i PR 7 ble samarbeidsreglene fra v0.1, åpne spørsmål som fortsatt gjelder og en liste over avklaringer beholdt. Den eldre regelen om startrelic ble fjernet. Ingen spillkode er endret.
- **0.2** · Fredrik besluttet regelen for skjulte summer (da avsnitt 2, nå avsnitt 4). Valg av oppløsningsmodell lagt til under «Åpent». Ingen spillkode endret.
- **0.1** · Første sammenstilling av samtalen. Ingen spillkode endret.
