# Volleyo • Game Design Document

Versjon 0.2 · Utkast til gjennomgang med Fredrik og Claude

## Slik samarbeider vi

Foreslått plass i dimmenfredrik/volleyo er docs/VOLLEYO_GDD.md. Bruk siste versjon fra main før hver arbeidsøkt. Fredrik avgjør designvalg. Begge assistenter kan foreslå endringer. Flytt et forslag til «Besluttet» først når Fredrik har godkjent det. Ved uenighet, behold begge forslag under «Åpent» og beskriv hva som kan avgjøre saken. Oppdater endringsloggen i samme pull request. Unngå parallelle endringer i samme avsnitt.

## 1. Besluttet retning

Bygg et fotballag, oppdag kombinasjoner og vinn ligaen. En run skal være komplett alene og morsommere med venner. Fotballkunnskap skal hjelpe, og en ny spiller skal forstå valgene gjennom det som skjer på banen.

Classic beholdes separat som raskt partyspill. Road to Glory legges til side. Ny prototype utvikles isolert på egen gren. Dette dokumentet gir ingen beskjed om å endre spillet eller publisere noe.

### Sesong og lobby

- 16 lag, én kamp mot hver motstander, 15 kamper per manager. Med tre venner som spiller totalt blir det tre managerlag og 13 ekte klubber styrt av spillet. Ingen ekstra botmanagere som deltar i draften.
- Felles ligatabell. Seier gir 3 poeng, uavgjort 1 og tap 0. Ligatittelen er hovedmålet. Sikt mot 35–50 minutter per sesong.
- Alle i samme lobby bruker samme akademi og vanskelighetsgrad. Hver manager utvikler sin egen tropp. Samme akademi innebærer felles startregler. Om alle får identiske tilbud er åpent.
- I direkte oppgjør velger begge angrep samtidig, deretter forsvar samtidig. Begge situasjoner avgjøres. Spillere som er ferdige skal kunne se andre kamper.
- Tre faser med fem kamper hver er et forslag. Hvis det brukes, behold alle ligapoeng gjennom fasene.

### Lagbygging

- Behold draften og gjør spilleridentitet viktig. Rating, posisjon og synlige egenskaper skal gi reelle avveininger. Utvalgte spillere og Icons kan ha egne signaturer.
- Kombinasjoner fungerer fra første kamp uten relics. La manageren oppdage sjeldne kombinasjoner og prioritere hvilke som oppgraderes på trening.
- Velg én av tre startrelics før draften. Fem aktive plasser. Aktiver fra venstre mot høyre. Tillat omorganisering, kjøp og salg. Beskytt mot uendelige gjentakelser.
- Tilfeldig marked med kjøp, salg, scouting og betalt omtrekk uten fritekstsøk. Tillat spillerbytter mellom venner. Gi gull etter kamp og varier ekstra belønninger med motstander og progresjon.

## 2. The Academy • første testverdier

Dette er eneste akademi i første prototype. Tallene er valgt som utgangspunkt og skal balanseres etter testing.

| Ressurs | Startverdi |
|---|---|
| Ordinære angrep | 4 per lag |
| Recycles | 3 per kamp |
| Tilgjengelige spillere | 5 per situasjon |
| Valgte spillere | Opptil 3 |
| Benk og innbytter | 5 på benken, 3 innbytter |
| Aktive relics | Opptil 5 |

### En kampsituasjon

1. Vis hvordan situasjonen oppsto. Posisjon, formasjon, egenskaper, forrige situasjon og belastning påvirker hvem som er tilgjengelig. En spiller som mistet ballen kan være ute av neste forsvarsvalg.
2. Velg spillere. Ved Recycle beholder manageren ønskede spillere og bytter ut resten av alternativene. Spillet foreslår en naturlig pasningsrekkefølge. Manageren kan velge avslutter.
3. Vis risikoen for kontring. Hold sluttsummen for angrepet skjult til valget er bekreftet. Ikke avslør den indirekte ved å rangere alternativene.
4. Vis hvilke spillere, kombinasjoner og relics som faktisk bidro. Bygg opp tall og lyd i økende tempo. Vanlige egenskaper gir grunnverdier og additive bonuser. Spesielle kombinasjoner og relics kan multiplisere.
5. Motstanderen setter sammen et manuelt forsvar i spillerdueller. Keeperen er automatisk siste forsvarslinje. Gitte valg og tilstander skal gi samme målutfall. Ingen ekstra terningkast for mål.
6. Ved mislykket ordinært angrep kan det bli en gratis kontring. Flere spillere frem øker risikoen. En spiller som Rodri i dekning kan redusere den. Kontringer kan aldri utløse nye kontringer.
7. En sjanse gir maksimalt ett mål. Store utslag belønnes med animasjon, lyd og rekord. Når begge er ferdige og alle utløste kontringer er avgjort, kan kampen ende uavgjort.

### Skjulte summer (besluttet av Fredrik 15.12.2026)

Manageren skal forstå hva som spilles, men tallene regnes ut først etter at valget er bekreftet. Det samme gjelder forsvar.

Før bekreftelse:
- Vis spillernes rating og egenskaper.
- Vis gjenkjente kombinasjoner og nivået deres.
- Vis relevant informasjon om kontringsrisiko.
- La manageren se nærmere på hver enkelt egenskap.
- Ikke vis samlede verdier, delsummer, forventet sluttsum eller automatisk rangerte valg.

Etter bekreftelse:
- Vis hvert tallbidrag etter tur.
- Aktiver spillere, kombinasjoner og relics i rekkefølge.
- Bygg opp summen med lyd i økende tempo og stadig kraftigere visuelle effekter.
- Vis sluttsummen.
- La manageren se gjennom utregningen etterpå.

Spenningen i å oppdage hvor sterk kombinasjonen faktisk er, er en kjerne i spillopplevelsen.

Hyppig bruk gjør spillere mindre tilgjengelige. Manuelle innbytter og Super Sub-egenskaper gir benken en rolle. Tilby tidlig avslutning bare når ledelsen er matematisk sikker også med mulige ekstraangrep. La spilleren fortsette for rekorder.

### Eksempel til testing, ikke endelig regel

En ballvinner setter i gang angrepet. En playmaker finner en rask spiss. Sammen kan de utløse en kontringskombinasjon. En spiller som holdes igjen kan samtidig redusere risikoen ved balltap.

Prøv Attack 450 mot Defence 300 og keeper 100. Resten etter forsvaret er 150, så dette blir mål. Ved Attack 380 gjenstår 80 og keeper redder. Ved Attack 280 stopper forsvaret angrepet. Testforslag ved likhet er at forsvaret vinner. Ingen kombinasjonsnavn, terskler eller multiplikatorer er ferdig balansert.

## 3. Presentasjon og identitet

The Academy har engelsk fotballpreg med intime tribuner, murstein, regn og flomlys. Test visuell utvikling fra åpningskamp til tittelkamp. Tidligere skisser med pikselfigurer, enkel resultattavle og tydelige handlingssymboler er referanser. Endelig kampvisning er åpen. Spillerne i troppen er grunnlaget for valg. Ikke overfør generiske handlingskort fra Road to Glory automatisk.

Ulike klubber har ulike styrker, kombinasjoner og eventuelle særregler for elitekamper. Forklar særregler på forhånd. Sesongslutt feirer ligavinneren først. Biggest Attack og Biggest Save er sekundære rekorder.

## 4. Åpent før og under testing

- Hvordan påvirker samtidige angrep hvem som får forsvare, og i hvilken rekkefølge løses to samtidige kontringer?
- Hvilke bonuser kan stables, og hvor mye av kombinasjonen skal vises før bekreftelse? Kan spilleren endre hele pasningsrekkefølgen?
- Hva måler Biggest Save, opprinnelig angrep eller restverdien keeperen stoppet?
- Hvordan brytes poenglikhet i ligaen? Hvem styrer akademivalget? Når åpner trading, og hvordan motvirker vi gavehandler?
- Hvordan fungerer Recycle ved få tilgjengelige spillere, og kan man avstå fra et angrep?
- Hvordan skal vanskelighetsgrader, AI-progresjon, skader og trening skaleres? Hvilke egenskaper og kombinasjoner trenger vi først?
- Hvilken matematisk modell avgjør en sjanse: summerte verdier, dueller i rekkefølge med overskudd som tas med videre, eller at hver duell må vinnes? Ingen modell er valgt. Se Claudes sammenligning med simuleringer.

## 5. Foreslått første spilltest

Lag én isolert, repeterbar kamp med to ferdige lag, ett akademi og noen få offensive og defensive kombinasjoner. Vent med full sesong, nettspill og marked. Registrer valgene slik at vi kan se hva som førte til hvert mål.

- Kan en svakere spiller være riktig valg på grunn av lagkameratene, også uten relics?
- Endrer spilleren oppførsel ved 1–1 i siste angrep når kontring kan koste et poeng?
- Kan en nybegynner forklare hvorfor en kombinasjon fungerte etter å ha sett den én gang?
- Test uavgjort, redning, blokkering, dobbel kontring uten ny kjede og reversert relic-rekkefølge.
- Mål tid per kamp og ventetid. 90 sekunder per kamp er et foreløpig budsjett, ikke et resultat.

## 6. Idébank til senere

| Akademi | Visuell inspirasjon | Mulig særpreg |
|---|---|---|
| La Academia | Spania, mosaikk og varme kveldstoner | Flere Recycles |
| Total Football | Nederland, oransje og geometriske mønstre | Flere angrep |
| Youth Academy | Portugal, kyst og treningsfelt | Unge spillere vokser |
| The Galácticos | Spania, hvitt og gull | Tidlig Icon og færre relics |
| Catenaccio | Italia, tifo og klassiske tribuner | Forsvar og kontringer |
| The Gambler | Brasil, gatefotball og sterke farger | Tilfeldige oppgraderinger |
| The Tactician | Tyskland, ståtribuner og industriell arkitektur | Flere spilleralternativer |

Varier drakter, klubbmerker, stadion, typografi, lyd og feiring. Behold plassering av viktige valg. Utsett de syv akademiene til The Academy er testet.

## Endringslogg

- 0.1 · Første sammenstilling av samtalen. Ingen spillkode endret.
- 0.2 · Fredrik besluttet regelen for skjulte summer (avsnitt 2). Valg av oppløsningsmodell lagt til under «Åpent». Ingen spillkode endret.
