# Idétavla

Här samlar vi tankar om hur spelet skulle kunna fungera. När vi vill bygga eller testa en idé kan vi lägga in den i [TASKS.md](TASKS.md).

## Öppna frågor

- **Co-op.** Ska båda spelarna samlas i en lobby före start, eller ska man kunna hoppa in i ett pågående spel?
- **Karaktärsutveckling.** Ska enskilda färdigheter också bli bättre ju mer man använder dem?
- **Utseende.** Ska karaktärens egenskaper synas på kroppen? Blir till exempel en krigare längre och mer bredaxlad ju högre *Endurance* hen har?
- **Grafik.** Ska vi bygga hela spelet i low poly först och byta till mer detaljerade modeller och miljöer längre fram?

## Klasser och strid

### Grundklasser, underklasser och perks

Spelaren väljer bland ett fåtal grundklasser. Varje grundklass har en egen uppsättning perks och avgör vilka grundvärden karaktären har och vilka vapen den kan använda.

Spelaren låser upp perks genom att samla XP och gå upp i nivå. Den som väljer en underklass får fler perks att välja bland och har alltid kvar tillgången till grundklassens perks. En magiker som blir *Battle Mage* kan alltså fortsätta låsa upp magikerns perks.

### Klassbundna vapen

- **Magikern** kan använda en stav för sig eller slåss med ett svärd i ena handen och en stav i den andra. Ett tvåhandssvärd (*greatsword*) är däremot för tungt. Försöker spelaren utrusta magikern med ett sådant kan magikern säga “That's too heavy for me.”
- **Krigaren** kan använda alla vapen, även tvåhandssvärd. Dolkar och stavar passar däremot krigaren dåligt. Det syns i animationerna när krigaren hanterar dem klumpigt och ovant.

### Stridsställningar och rörelsemönster

Varje vapentyp får en egen stridsställning och en egen uppsättning rörelser och attacker. Det ska till exempel kännas annorlunda att slåss med en dolk i varje hand än med en enda dolk.

| Vapentyp | Varianter med egna rörelsemönster |
| --- | --- |
| Trubbiga vapen | Enhandsvapen (*one-handed blunt*) och tvåhandsvapen (*two-handed blunt*) |
| Vapen med klinga | Enhandsvapen (*one-handed blade*) och tvåhandsvapen (*two-handed blade*) |
| Stavar | Stav (*staff*) |
| Dolkar | En dolk (*dagger*) och dubbla dolkar (*dual daggers*) |

### Riktningsstyrda attacker

Rörelseriktningen när spelaren trycker på vänster musknapp avgör vilken attack som börjar. Spelaren kan sedan byta riktning utan att det pågående slaget ändras.

| Styrning | Attack |
| --- | --- |
| Vänsterklick utan rörelse | Snabb grundattack |
| W + vänsterklick | Slag eller hugg uppifrån |
| A + vänsterklick | Svep åt vänster |
| D + vänsterklick | Svep åt höger |
| S + vänsterklick | Stick framåt medan spelaren backar |
| Skift + W + vänsterklick | Anfall i full fart |

Håll in vänster musknapp för att ladda attacken. Höger musknapp används för att blockera och Q för en specialförmåga.

Vapnets bana avgör vad attacken träffar. Ett brett svep kan träffa flera fiender, medan ett stick kan nå en lucka i rustningen. Samma rörelse kan se olika ut beroende på vapnet. Med W och vänsterklick slår krigaren nedåt med en stridsklubba, medan en spelare med två dolkar stöter båda dolkarna nedåt.

### Höga, medelhöga och låga attacker

Prova att låta varje attack ha en avsedd höjd som följer animationen. Mot en jämnlång motståndare går ett högt svep i huvudhöjd, ett medelhögt svep över bålen och ett lågt svep mot benen. Ett diagonalt hugg kan gå från högt till lågt och ett hugg underifrån från lågt till högt.

Det är vapnets bana under träfffönstret som avgör vilken kroppsdel som faktiskt träffas. Samma höga svärdssvep kan gå över huvudet på en goblin, träffa en människa i huvudet och en stor orch i bröstet. Prova också hur avstånd, höjdskillnader i terrängen och motståndarens hållning påverkar träffen. Kan en motståndare som hukar sig undgå ett högt svep?

### Egna attackkedjor och kombinationseffekter

Spelaren skulle kunna bygga egna attackkedjor av tekniker som hen låst upp. Var ett slag slutar och åt vilket håll vapnet rör sig avgör vilka attacker som kan följa direkt. Efter ett tungt svep med tvåhandsyxan kan spelaren dra nytta av rörelsen och hugga uppåt, för att sedan hugga nedåt. För att upprepa svepet från samma sida måste spelaren först föra tillbaka yxan.

En attack kan få en extra effekt beroende på var i kedjan den används. Ett hugg uppifrån kanske får fienden att vackla när det används för sig. Som tredje slag kan samma hugg också skada rustningen. Är det värt att vänta på det tredje slaget om fienden hinner undan?

I Combat Lab skulle vi kunna ange grundeffekten och eventuella bonusar för varje attack i *Config*. I *Combos* skulle vi kunna sätta ihop kedjan, granska övergångarna och se vad varje slag tillför. Ska spelaren även kunna välja en särskild effekt för en hel kedja, eller ska vissa kombinationer ge en unik bonus?

Kedjan går redan snabbare om spelaren slipper återgå till utgångsläget mellan slagen. Jämför samma tre attacker var för sig och i följd innan vi lägger till extra skada. Prova också om lägre kostnad i uthållighet eller större chans att få fienden ur balans gör valet av attackordning mer intressant.

### Förmågor, effekter och modifierare

En spelare och en NPC skulle kunna använda samma regler för vad de kan göra och vad som händer när de gör det. Varje förmåga, effekt och modifierare har en källa. Det kan vara ett vapen, en rustningsdel, en färdighet, en aktiv egenskap, en attackkedja eller något i omgivningen.

| Vad ger källan? | Exempel |
| --- | --- |
| En förmåga öppnar ett handlingsalternativ | Med en sköld och rätt träning kan karaktären utföra en sköldstöt. |
| En effekt får något att hända | En träff orsakar blödning. En lyckad parering får angriparen att vackla. |
| En modifierare ändrar ett värde | En ring ger 20 extra hälsopoäng. En passiv färdighet minskar kostnaden i uthållighet med 10 %. |

**Exempel med bödelns tvåhandsyxa.** Yxan väger 9 kg, har 125 cm räckvidd och gör 100 i grundskada. Den stöder lätta och tunga hugg, hugg underifrån och uppifrån, skaftstöt och parering. Vilka tekniker bäraren behärskar beror på träning. När bäraren svingar yxan ökar kraften som får motståndaren att vackla med 20 %, medan attackhastigheten minskar med 10 %. Ett tungt hugg som träffar har 20 % chans att orsaka blödning. Den som fäller en fiende med yxan återfår 10 poäng uthållighet.

När yxan hamnar i ryggsäcken försvinner just dess bonusar, begränsningar och möjligheter att utlösa nya effekter. Ett sår som yxan redan orsakat kan fortsätta blöda tills blödningen upphör. Om två föremål ger samma förmåga finns den kvar så länge minst en aktiv källa ger den. Samma princip gäller när en egenskap väljs eller tas bort.

#### En parering med flera följder

Pareringen anger själv vad en lyckad eller misslyckad parering gör. Som första försök kan den kosta 15 poäng uthållighet, ha 180 ms förberedelse och ett aktivt fönster på 200 ms. Återhämtningen tar 350 ms vid framgång och 650 ms vid en miss. Andra källor kan reagera på samma händelse.

| Källa | När och på vilka villkor? | Vem påverkas och hur? |
| --- | --- | --- |
| Parering | Slaget pareras | Angriparen vacklar i 500 ms. Försvararen får 300 ms på sig att inleda en motattack. |
| *Ring of Endurance* | Bäraren parerar med ringen på | Bäraren återfår 10 poäng uthållighet. |
| *Riposte* | Den inlärda tekniken är aktiv vid pareringen | Försvararen får ytterligare 200 ms att svara. Den första motattacken inom fönstret får 25 % extra skada. |
| *Duelist’s Gloves* | Bäraren parerar med svärd | Bäraren anfaller snabbare i tre sekunder. |

Med *Riposte* blir fönstret för att påbörja motattacken 500 ms. Hinner hugget också träffa innan angriparen återfår balansen? Prova med och utan ringen och jämför ett snabbt hugg med ett tungt. En tung attack, en spark och en skaftstöt kan återanvända samma effekt som får angriparen att vackla (*stagger*), med exempelvis 300, 800 respektive 450 ms som grundtid. Målets motstånd och strukturskada kan sedan påverka utfallet.

#### Vilka slag får bonusen?

En modifierare kan gälla hela karaktären, ett visst föremål, en vapentyp, en attack, en skadetyp eller ett visst mål. Ett tungt yxhugg kan ha märkningarna *närstrid*, *fysisk*, *tung*, *yxa* och *hugg*. En bonus mot demoner kan då gälla flera vapen, medan en förtrollning på just den här yxan bara gäller träffar med den.

- **Villkor.** *Berserker’s Amulet* ger 25 % extra skada när bäraren har mindre än 30 % hälsa kvar. En våt karaktär kan vara känsligare för blixtar. En dryck kan öka återhämtningen av uthållighet i 60 sekunder.
- **Kedjor.** Prova 10 % högre attackhastighet på andra slaget, 25 % större förmåga att rubba balansen på tredje slaget och blödning om avslutningen träffar. Egenskapen *Relentless* kan sänka kostnaden i uthållighet med 10 % per följdslag så länge kedjan håller. *Finisher* kan ge avslutningen 30 % extra skada.
- **När flera bonusar gäller samtidigt.** Ett förslag är att först lägga till fasta värden, sedan summera procentbonusar och sist använda uttryckliga multiplikatorer. Med 100 i grundskada och bonusar på 20, 10 och 15 % blir resultatet 145. Unika bonusar räknas en gång. För varje tillstånd kan vi ange om en ny träff lägger till en dos, förnyar tiden, ersätter en svagare effekt eller saknar ytterligare verkan.

I Combat Lab skulle vi kunna klicka på ett värde och se varifrån det kommer. Ett tungt hugg med 180 i skada kan till exempel bestå av 100 i grundskada, +50 % från hugget, +10 % från förtrollningen och +20 % från en egenskap. Händelsehistoriken kan visa pareringen, vem som vacklade, vad ringen återställde och när *Riposte* användes eller löpte ut.

Spelet och Combat Lab kan läsa samma definitioner för handlingar, animationer, effekter, vapen, karaktärer och kedjor, till exempel som resurser i Godot. I labbet håller vi isär spelets grundvärden, utkastet vi redigerar och tillfälliga testvillkor som obegränsad uthållighet eller halv hastighet. Att föra över ett testat utkast till spelet blir ett eget, uttryckligt val.

### Samspel i strid med stridsklubba och dolk

En specialförmåga kan ge en medspelare ett kort tillfälle att utföra en reaktiv attack. Med rätt vapen och position kan medspelaren utnyttja öppningen med en vanlig riktningsstyrd attack.

Tänk er två spelare som möter en riddare i tung plåtrustning. Dolken rår varken på hjälmen eller bröstplåten.

1. **Fäll riddaren.** Spelaren med dolken trycker på Q och sveper undan benen på riddaren. Riddaren blir liggande (*prone*) i exempelvis tre sekunder.
2. **Slå av hjälmen.** Så länge riddaren ligger ner får hjälmen ett gyllene sken på krigarens skärm när krigaren är nära nog att träffa. Med W och vänsterklick slår krigaren uppifrån med stridsklubban. Träffar slaget huvudet flyger hjälmen av.
3. **Träffa det oskyddade huvudet.** Spelaren med dolken kan nu göra stor skada med ett välriktat stick i huvudet. Ett stick mot bröstplåten gör fortfarande ingen skada.

Varje rustningsdel skyddar sin egen kroppsdel. När riddaren reser sig är huvudet fortfarande oskyddat, så spelarna kan dra nytta av samarbetet under resten av striden.

### Uthållighet och utmattning

Hur mycket vågar jag satsa på nästa hugg om jag också behöver kunna försvara mig? Med 15 poäng kvar kan jag spara kraft till en undanmanöver eller lägga 25 på ett tungt hugg. **Vi vill prova negativ uthållighet.** I det här fallet skulle hugget lämna mig på −10. Träffar jag kanske striden är över. Missar jag måste jag klara mig med fotarbete tills jag har hämtat mig.

I dagens prototyp har spelaren [100 poäng, en sekunds vila och därefter 20 poängs återhämtning per sekund](player/stamina.gd). En [undanmanöver kostar 30](player/dodge.gd) och kräver att hela kostnaden finns kvar. Negativ uthållighet, reglerna nedan och alla nya siffervärden är förslag att speltesta.

#### Vad kostar uthållighet?

| Handling | Under utforskning | I strid |
| --- | --- | --- |
| Gå, jogga, backa eller ta vanliga sidsteg | Gratis | Gratis |
| Sprinta | Gratis på vanlig mark med rimlig last. Svår terräng, brant lutning eller tung packning kan kosta kraft. | Kostnad per sekund |
| Hoppa | Låg engångskostnad | Låg engångskostnad |
| Klättra eller simma | Kostnad över tid | Kostnad över tid |
| Anfalla eller göra en undanmanöver | Teknikens kostnad | Teknikens kostnad |
| Hålla garden uppe | Ingen direkt kostnad | Ingen direkt kostnad, långsammare återhämtning |
| Blockera en träff | Beror på slaget och försvaret | Beror på slaget och försvaret |
| Lyckas med en parering | Mycket liten kostnad | Mycket liten kostnad |

Låt belastning, rustningsvana och teknik påverka ansträngningen. I förhandsvisningen kan vi följa hur mycket av ett huggs kostnad som redan betalats när spelaren avbryter. Visa eventuell extrakostnad för en miss eller en avbruten attack separat.

| Tillstånd | Uthållighet | Vad märker spelaren? |
| --- | --- | --- |
| Normal | Över 20 % | Alla vanliga handlingar är tillgängliga. |
| Trött | Över 0 till och med 20 % | Tyngre andning och en synlig varning. Attackernas tempo är oförändrat. |
| Utmattad | 0 eller mindre | Det går att gå, backa och ta sidsteg. Sprint, nya anfall och kraftkrävande undanmanövrer får vänta. |

**En sista ansträngning.** Bara den som fortfarande har positiv uthållighet kan påbörja en handling som går under noll. Låt det påbörjade hugget slutföras och begränsa hur långt under noll värdet kan gå. Vid −10 tar det med prototypens värden 1,5 sekunder från sista kostnaden att nå noll och 2,5 sekunder att nå 20 poäng. Prova separata gränser för när anfall, sprint och gard blir tillgängliga igen. En vanlig träff ska inte i sig starta om vilotiden.

### När garden bryts

Låt slagets kraft och vapnets tyngd, försvararens styrka och vana samt vapnets eller sköldens förmåga att ta emot slaget avgöra kostnaden. Tabellen visar tänkbara uthållighetskostnader för samma försvarare.

| Inkommande angrepp | Svärd | Sköld | Tornsköld |
| --- | ---: | ---: | ---: |
| Lätt dolkhugg | 8 | 4 | 2 |
| Svärdshugg | 15 | 8 | 5 |
| Tungt yxhugg | 35 | 22 | 15 |
| Laddat slag med stridshammare | 55 | 35 | 25 |

**Samma yxhugg, tre utfall.** Med 20 poäng kvar och svärdet i gard tar blockeringen emot träffen med sitt vanliga skydd. Kostnaden på 35 ger −15. Slaget slår undan garden, försvararen vacklar till och anfallaren får en kort öppning. Med tornskölden kostar samma slag 15 och lämnar 5 poäng kvar. Är försvararen redan utmattad när slaget träffar går det igenom garden. Rustningen skyddar fortfarande den träffade kroppsdelen.

Prova att låta en blockering som slutar på exakt noll skydda mot den aktuella träffen men bryta garden. Under själva reaktionen ska nästa träff varken starta om den eller driva uthålligheten allt längre ner. Kräv en viss återhämtning innan garden håller igen. Det ger två anfallare en chans att samarbeta utan att kunna låsa fast någon i samma animation.

**Öppen fråga.** Ska en perfekt tajmad parering vara möjlig även vid utmattning? Prova en inlärd teknik som då återger lite uthållighet. En efterföljande kontring kräver fortfarande kraft. På anfallssidan kan *Shield Breaker* öka kostnaden för att blockera, *Overpower* förlänga öppningen, en sköldstöt rubba balansen och *Crushing Blow* göra viss hälsoskada genom en lyckad blockering.

### Dold strukturskada hos fiender

Varje fiende skulle kunna ha ett dolt värde för strukturskada (*structural damage*) vid sidan av sina hälsopoäng. Ju mer strukturskada fienden samlar på sig, desto lättare tappar den balansen och desto längre tid tar det att återfå fotfästet. Spelarna läser av det på hållningen, andningen och de allt fler snedstegen. Under vanligt spel är värdet dolt. I Game Lab kan vi visa de båda delarna för att jämföra utfall.

En möjlig kurva att prova går från 0 till 100 %. Vid 25 % börjar fienden vackla längre och kan knuffas längre bak. Vid 50 % blir det lättare att slå sönder skadad rustning, vid 75 % ökar risken för fall och förlorade lemmar och vid 90 % öppnar sig fler tillfällen för avslutande slag.

#### Tillfällig obalans och kvarstående trauma

**Hälsa** beskriver hur skadad karaktären är, **uthållighet** vad den orkar göra och **strukturskada** hur sårbar den är för nästa påfrestning. Vi kan låta strukturskadan fylla rollen som balansmätare (*poise*). En utvilad men svårt skadad riddare orkar hugga men riskerar att tappa fotfästet. En oskadad men utmattad riddare kan få garden bortslagen och ändå stå kvar.

- **Tillfällig obalans** går över när karaktären får andrum. Prova tre sekunder utan ny strukturskada och därefter fem poängs återhämtning per sekund.
- **Kvarstående trauma** finns kvar när balansen återvänder. Vila efter striden, behandling eller särskilda förmågor kan minska det. Prova att låta en fjärdedel av ny strukturskada bli trauma. En träff som ger 20 poäng skulle då ge 5 trauma och 15 obalans.

Lägg ihop delarna på en skala från 0 till 100. Med 35 trauma och 40 obalans har riddaren 75 % strukturskada. När all obalans gått över återstår 35 %. Med 75 trauma och 25 obalans når riddaren 100 %. Tar en allierad bort 20 obalans sjunker värdet till 80 %.

**Vid 100 % är sårbarheten som störst.** Riddaren kan fortfarande stå och slåss. Att nå gränsen utlöser inget automatiskt fall. Ett avbrott, en omkullslagning eller ett tillfälle till ett avslutande slag förbrukar ingen strukturskada. Återhämtning och behandling sänker värdet.

#### Vad får en träff att göra?

Börja med vad vapnet kan åstadkomma där det träffar. Väg sedan in kraften, försvararens ställning, pågående rörelse, uthållighet och strukturskada. En riddare med skölden stadigt framför sig kan stå emot en stöt som skulle fälla samma riddare direkt efter ett missat hugg. En lätt träff kan avbryta förberedelsen men det kan vara för sent att stoppa en tung sving som redan fått fart.

I *Game Data* kan ett slag till exempel ha 80 i hälsoskada, 25 i strukturskada, 40 i avbrottsstyrka och 30 i knuffkraft. Ange vilka reaktioner slaget tillåter. En dolk ska inte kunna kasta en riddare bakåt bara för att riddaren nått 100 %.

| Möjlig reaktion | Följd |
| --- | --- |
| Rycka till | Träffen syns men handlingen fortsätter. |
| Avbrott | Den pågående handlingen avbryts. |
| Vackla eller snubbla | Karaktären tappar balansen en kort stund eller tar ofrivilliga steg. |
| Bruten gard eller knuff bakåt | Försvaret öppnas eller karaktären flyttas ur position. |
| Fall eller kollaps | Karaktären måste resa sig eller behöver längre tid för att återfå fotfästet. |

Utgå från [hybridmodellen för avbrott vid träff](#hybridmodell-för-avbrott-vid-träff). Som jämförelse i Game Lab kan vi prova en ren sannolikhetskurva för **samma lätta träff mot samma riddare**. Vid 0, 25, 50, 75 och 100 % strukturskada kan risken för avbrott vara 5, 10, 25, 45 respektive 70 %. Vid hög strukturskada kan en yxa lättare hugga av en redan skadad, oskyddad arm. En hammare kan slå sönder en sprucken bröstplåt och en träff mot ett skadat ben kan fälla riddaren. En hel armskena ger fortfarande skydd.

#### När kroppen sviker mitt i en rörelse

Vi kan också prova en risk att karaktären själv tappar kontrollen utan att någon ny träff landar. Riddaren kanske snubblar under uppladdningen, tappar garden eller går ner på knä efter ett missat hugg. Visa risken i hållning, andning och fotarbete. Låt spelaren få möjlighet att välja en mindre krävande handling eller dra sig undan.

| Exempel vid 100 % strukturskada | Gång | Lätt hugg | Tungt hugg | Laddat hugg | Stridsrullning | Krävande riktningsbyte i sprint |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Risk att själv tappa kontrollen | 0 % | 5 % | 15 % | 25 % | 15 % | 10 % |

Pröva risken en gång vid ett bestämt tillfälle i rörelsen. Då beror utfallet inte på bildfrekvensen. **Öppet för speltest** är om detta ska gälla spelare, enbart NPC:er eller ersättas med en förutsägbar följd för spelaren. Grundreglerna kan vara gemensamma med olika inställningar för varje karaktär.

#### Pareringar, öppningar och samspel

En lyckad parering får fienden att vackla en kort stund (*stagger*). Ju mer kraft fienden lagt i slaget, desto mer strukturskada kan pareringen ge. Hur länge öppningen varar beror på fiendens grundstabilitet, slaget och den samlade strukturskadan. Spelaren väljer själv hur öppningen ska utnyttjas med sina vanliga attacker.

Som första speltest kan vi parera samma hugg från en tungt rustad riddare vid tre olika tillfällen.

| Riddarens skick | Tid ur balans | Vad hinner spelaren göra? |
| --- | --- | --- |
| Stadig i början av striden | 0,4 s | Ta ett steg undan eller stöta med skaftet |
| Märkbart ostadig | 0,7 s | Få in ett snabbt hugg |
| Nära att falla | 1,1 s | Försöka hinna med ett tungt hugg |

En perk kan låta spelaren välja en försvagning som en lyckad parering också ger fienden, till exempel långsammare återhämtning av uthållighet eller minskat skydd från rustningen. Den som satsar på pareringar kan låsa upp en andra effekt. Effekterna har egen varaktighet så att de även hjälper mot fiender som snabbt återfår balansen.

**Skador på enskilda kroppsdelar.** Vi håller reda på skador på varje kroppsdel och rustningsdel för sig. Slag mot benen kan få riddaren att vackla utan att skada hjälmen. Vid hög strukturskada blir det lättare att slå omkull riddaren, krossa en redan skadad rustningsdel eller hugga av en skadad, oskyddad lem. Var slaget träffar och vilket vapen som används avgör vad som kan hända.

**Samspel mellan vapen.** Båda spelarna bidrar till samma fiendes strukturskada. En sköldstöt kan ge mycket strukturskada men kosta fienden få hälsopoäng. Ett tvåhandssvärd ger en blandning av båda, medan ett spjutstick kan nå en lucka i rustningen på avstånd. En spelare med stridshammare kan få riddaren ur balans och slå sönder armskyddet. Medspelaren med tvåhandsyxa kan då rikta ett tungt hugg mot den blottade armen. En dolk bygger upp lite strukturskada men är farlig när en lucka väl finns.

**Att testa i co-op.** Kan två spelare hålla en fiende ur balans hela striden? Prova i så fall att ge fienden ett kort motstånd mot nya avbrott när den återfår fotfästet.

#### Ett möte byggt kring återhämtning

En tungt rustad riddare håller passagen. En stridspräst bakom riddaren kan läka trauma om besvärjelsen får bli klar. En fanbärare hjälper allierade inom räckhåll att återfå balansen snabbare, förbruka mindre uthållighet och stå emot slag som annars fått dem att vackla.

Spelarna kan avbryta prästen, locka bort riddaren från fanan, slå ut stödet först eller försöka övervinna läkningen med samordnade angrepp. En krigare med sköld och hammare kan skapa öppningar som en *Rogue* med dolk utnyttjar. Visa när en besvärjelse börjar och vem fanan hjälper. Prova begränsad räckvidd, resurser, väntetid mellan kast och en regel för hur flera likadana auror samverkar så att mötet kan ta slut.

Använd samma [utlösande händelser och effekter](#förmågor-effekter-och-modifierare) för färdigheter, egenskaper och föremål. Ange vilken del av strukturskadan varje effekt påverkar.

| Källa | När den verkar | Möjlig effekt |
| --- | --- | --- |
| *Regain Footing* | Lyckad undanmanöver | Tar bort 10 obalans. |
| *Perfect Defence* | Lyckad parering | Tar bort 15 obalans. |
| *Second Wind* | Uthålligheten passerar från positiv till noll eller lägre | Tar bort 25 obalans en gång, med väntetid innan effekten kan utlösas igen. |
| *Unbreakable* | Strukturskadan passerar 75 % | Ger tillfälligt motstånd mot att vackla. |
| Stridsrop | Vid aktivering | Hjälper närstående allierade att återfå balansen. |
| *Crushing Blow* | Tung träff | Omvandlar en del av befintlig obalans till trauma utan att öka summan. |
| *Relentless Assault* | Flera träffar i följd | Skjuter upp motståndarens naturliga återhämtning. |

En stabilitetsring kan påskynda återhämtningen, stadiga stövlar minska knuffar, en amulett minska tillkommande trauma och en förstärkt sköld minska strukturskadan vid blockering. En förbannad rustning kan ge bättre skydd men göra det svårare att återfå balansen. Jämför en läkande dryck som faktiskt minskar trauma med en adrenalindryck som tillfälligt dämpar följderna. När adrenalinet går ur kroppen märks den kvarvarande skadan igen.

Variera reglerna mellan fiender. Ett troll kan läka trauma snabbt, en golem kräva reparation och en nekromantiker återställa odöda. Ett skelett kan tåla utmattning men vara känsligt för krosskador. En zombie kan fortsätta sitt anfall trots att den gradvis förlorar rörlighet. En jätte kan kräva samordnade träffar och en bärsärk kan tillfälligt ignorera följderna under sitt raseri.

#### Speltest av uthållighet, gard och strukturskada i Game Lab

I *Game Data → Combat rules* kan vi samla grundvärden för kostnader, lägsta uthållighet, gränsen för att återfå garden, återhämtning och fördelning mellan obalans och trauma. Låt varje NPC ärva eller ändra enskilda värden. Ge avbrott vid träff, egna misslyckanden, tid ur balans, knuffar, fall, förstörd rustning, förlust av lemmar och öppningar för avslutande slag var sin kurva som går att slå av och på.

I *Playtest* vill vi kunna spara startläget, stänga av obegränsad uthållighet och upprepa ett försök med samma slumpfrö. Visa uthållighet även under noll, obalans, trauma, totalsumma, aktiva effekter och tid till nästa återhämtning. Logga handling, fas, träffpunkt, kostnad, värden före och efter, beräknad risk och faktisk reaktion. Dölj sedan mätarna och se om spelarna kan läsa av läget på kroppen.

| Försök | Vad vill vi kontrollera? |
| --- | --- |
| Börja på 15 och gör ett hugg för 25. Prova träff och miss. | Jämför att neka hugget, tillåta −10 eller stanna på noll med extra vilotid. När går det att försvara sig igen? |
| Blockera ett slag som kostar 35 med 36, 35, 20 respektive 0 kvar. | Kontrollera skyddet för den första träffen, exakt noll, bruten gard och nästa träff. Prova sedan en perfekt parering. |
| Ge riddaren 35 trauma och 40 obalans. Låt den vila. | Med tre sekunders väntan och fem poäng per sekund ska 35 återstå efter elva sekunder. Jämför vila, behandling och adrenalin. |
| Upprepa samma träff på fem nivåer av strukturskada. | Jämför hybridmodellen med sannolikhetskurvan och byt slumpfrö mellan försöken. Kontrollera vid 100 % att inget fall sker automatiskt och att en reaktion inte tömmer värdet. |
| Rikta samma yxhugg mot en skyddad och sedan en blottad, skadad arm. | Avgör träffpunkt, skydd och vapentyp vilka följder som över huvud taget är möjliga? |
| Låt spelaren och riddaren utföra krävande handlingar utan att bli träffade. | Jämför med och utan egna avbrott. Kan spelaren uppfatta risken och välja ett säkrare drag? |
| Låt två spelare turas om att slå när riddaren återfår balansen. | Jämför utan skydd och med 1,5 sekunders motstånd mot nya avbrott. Får riddaren en chans att agera? |
| Kör samma möte med riddaren ensam, med prästen och med båda stödfigurerna. | Avbryt läkningen eller dra ut riddaren ur aurans räckvidd. Syns skillnaden mellan läkt trauma och snabbare återhämtning av balans? |

### Magikern som glaskanon

Magikern ska vara en glaskanon av rang. Magin gör enorm skada och skapar kaos runt magikern, men magikern själv tål väldigt lite. Den som vill kunna ta fler smällar kan välja underklassen *Battle Mage*.

### Vad formar en NPC:s beteende?

Två riddare som bär likadana yxor kan ha lärt sig olika tekniker och välja olika tillfällen att använda dem. Vi skulle kunna skilja på vilka handlingar som är möjliga, vad NPC:n uppfattar, vad den föredrar, vilket beslut den fattar och hur väl den utför handlingen.

| Källa | Bidrag till beteendet |
| --- | --- |
| Ras | Grundinstinkter, självbevarelsedrift och socialt beteende. En goblin kan bli modigare i grupp, en varg kan försöka omringa sitt byte och en odöd kan sakna rädsla. Enskilda individer kan avvika. |
| Klass | Taktik, målval och användning av färdigheter. Med samma tvåhandsyxa väntar riddaren på en parering, bärsärken pressar på med tunga slag och lönnmördaren försöker komma runt motståndaren. |
| Vapen | Rörelser, räckvidd och råd om när teknikerna passar. En vapentyp kan ge gemensamma råd som ett enskilt vapen anpassar. |
| Personlighet | Små individuella skillnader i tålamod, aggression, mod, riskvilja och benägenhet att skydda andra. En hämndlysten fiende kan prioritera den som senast skadade den. |
| Vapenvana | Hur väl NPC:n bedömer avstånd, känner igen öppningar, tajmar pareringar, sparar uthållighet och fullföljer kedjor. En skicklig bärsärk kan fortfarande vara hänsynslös. |
| Läget i striden | Sår, rädsla, uthållighet, allierade, gruppens plan och motståndarens agerande påverkar beslutet för stunden. |

**Vid vapenbyte** kan en spjutbärare försöka hålla 3,2 m avstånd, sticka och backa när någon kommer nära. Med tvåhandsyxa kan samma person föredra 2,2 m och vänta på en öppning för ett tungt hugg. Med dolk kan målet vara att komma innanför motståndarens räckvidd, cirka 0,9 m från kroppen, och anfalla från sidan. Avstånden är exempel att prova mot vapnens faktiska räckvidd.

**Varje färdighet kan ge råd om sin användning.** En sköldstöt är särskilt användbar mot en blockerande fiende inom räckhåll och mindre lockande om fienden redan vacklar. En helare kan börja överväga läkning under 50 % hälsa, prioritera den under 20 % och söka skydd om en fiende står nära. En kritiskt sårad allierad kan få förtur. Under 30 % hälsa kan *Berserker’s Rage* ge 25 % mer skada och 15 % högre attackhastighet men också göra det lättare att få bäraren ur balans. När egenskapen är aktiv kan AI:n prioritera tunga hugg framför försvar och reträtt.

#### Ett gemensamt beslut

En central AI kan väga ihop råden (*Utility AI*). Den utgår från vad NPC:n hunnit se och höra. Först sållas omöjliga val bort. NPC:n måste ha lärt sig tekniken, ha rätt utrustning och tillräckligt med uthållighet eller mana. Samma regler för rörelse, träffar, avbrott och tidpunkter gäller för spelare och NPC:er.

Ett tungt hugg får exempelvis 30 grundpoäng, +20 för yxan, +25 för klassen bärsärk, +10 för ett våghalsigt drag, +30 för att motståndaren återhämtar sig och −40 för låg uthållighet. Det ger **75 poäng**. Att återhämta uthållighet får 62, ett lätt hugg 58, en undanmanöver 22 och reträtt 12. Poängen visar hur lockande alternativen är. De är inga procentsatser.

AI:n kan slumpa bland rimliga alternativ och sedan hålla fast vid beslutet tills en ny öppning uppstår. En mästare väljer oftare bland de bästa alternativen. En nybörjare kan läsa fel riktning, parera för tidigt, börja ett hugg för långt bort eller missa tiden för nästa slag. Även en nybörjare kan göra stor skada med en ren träff.

### Vapenvana och viktat urval av färdigheter

Vapnet avgör vilka tekniker det går att utföra. Ras och klass ger tillgång till var sin grupp av färdigheter. Vapenvanan avgör vilka nivåer som är tillgängliga och hur många tekniker individen får. Ras, klass och vana kan också påverka vikterna vid urvalet. Personligheten kan ge en liten förskjutning. En fraktion kan bidra med en stridstradition och en bakgrund med en teknik från ett tidigare yrke.

En mästare med svärd kan vara nybörjare med yxa och ändå förstå grundläggande fotarbete. I Game Lab sparas vapenvanan per vapentyp. En sabel kan ärva svärdets egenskaper men har ett eget värde för vapenvana.

**Framtida idé – förtrogenhet med ett unikt vapen**

Erik har 95 i vana vid tvåhandsyxor. Han behåller sina 95 när han byter från järnyxan till *Frostbite*. Yxan kan ha en egen profil där mästarnivån börjar vid 95 och ger två slumpade istekniker och den garanterade färdigheten *Frost Nova*.

Prova senare om legendariska vapen också ska ha en egen utveckling. Erik skulle börja på noll i förtrogenhet med just *Frostbite*. När han använder yxan kan han låsa upp en kraftigare *Frost Nova* som fryser marken. Om han byter till en annan tvåhandsyxa behåller han sin vapenvana men får inte den nya iseffekten. Spara förtrogenheten per karaktär och unikt vapen. Jämför samma strid med och utan den extra utvecklingen i Game Lab innan vi bestämmer oss.

| Vapenvana | Exempel på tillgängliga tekniker | Extra tekniker att lotta fram |
| --- | --- | --- |
| Nybörjare | Grundattacker och undanmanöver | Inga |
| Tränad | Grundläggande rörelser och parering | Inga |
| Erfaren | Fler följdslag och avbrott | En grundteknik |
| Expert | Avancerade vapentekniker | En avancerad teknik |
| Mästare | Hela vapnets ordinarie repertoar | En avancerad teknik och en extra mästarteknik |
| Stormästare | Flera specialiseringar | Två mästartekniker |

#### Exempel på mästartekniker för tvåhandsyxa

Kontrollera först förkunskaper, redan valda tekniker och vilka kombinationer som utesluter varandra. Välj sedan bland återstående alternativ i förhållande till deras vikter. En teknik med vikten 20 har vid en dragning dubbelt så stor chans som en med vikten 10. Vikten 0 utesluter tekniken för just det urvalet. Tabellen visar två exempel med samma vapenvana.

| Teknik | Vad får karaktären? | Riddare | Bärsärk |
| --- | --- | ---: | ---: |
| *Unstoppable* | Vissa tunga hugg blir svårare att avbryta. | 10 | 30 |
| *Executioner* | Ett kraftigt avslut mot en sårad fiende. | 10 | 25 |
| *Momentum* | Tunga kedjor kostar mindre uthållighet om huggen träffar. | 20 | 15 |
| *Hook and Pull* | Haka fast yxhuvudet och dra motståndaren närmare. | 15 | 5 |
| *Crushing Blow* | Ett tungt slag som kan bryta motståndarens gard. | 20 | 15 |
| *Whirlwind* | Ett brett svep som kan träffa flera fiender. | 5 | 10 |
| *False Commitment* | Avbryt ett tungt hugg senare än vanligt för att lura fram en parering. | 20 | 0 |

En annan tänkbar mästarteknik är *Unpredictable*, som tillåter ett extra avbrott i en kedja. En teknik kan alltså ge en ny handling, ändra en befintlig regel eller ge en passiv bonus. Vikterna styr vem som lär sig tekniken. När den väl är inlärd avgör situationen hur gärna NPC:n använder den.

**Tre mänskliga riddare som alla är mästare med tvåhandsyxa** skulle kunna få följande kombinationer.

| Riddare | Personlighet | Avancerad teknik | Mästarteknik | Vad märker spelaren? |
| --- | --- | --- | --- | --- |
| Erik | Tålmodig | Motattack | *False Commitment* | Han lurar spelaren att parera för tidigt. |
| Gunnar | Aggressiv | Snabba följdslag | *Whirlwind* | Han pressar på och sveper runt när flera spelare går nära. |
| Björn | Beräknande | Gardbrytare | *Hook and Pull* | Han drar in spelaren som försöker hålla avstånd. |

#### Vad sparas och vad varierar under striden?

- **När NPC:n skapas** väljer vi vapenvana inom tillåtna gränser, små personlighetsdrag och färdigheter. Två riddare med aggression inom 50–70 % kan få 53 respektive 68 %. Deras normala reaktionstid kan vara 310 respektive 375 ms. Spara individens värden och valda tekniker så att de känns igen vid nästa möte, även efter laddning. En namngiven fiende kan få vissa eller alla val bestämda för hand.
- **När utrustningen byts** behåller NPC:n sina kunskaper. Björn kan inte använda *Hook and Pull* med en dolk. När han tar fram yxan återfår han tekniken utan ny lottning.
- **Under striden** kan reaktionstid, igenkänning av slag, beslut och precision variera kring individens grundvärden. En skadad allierad, låg uthållighet eller en nyss förlorad gruppmedlem kan ändra prioriteringarna. Flera lyckade pareringar från spelaren kan få NPC:n att prova en annan attack.
- **Spelaren** skulle kunna lära sig tekniker ur samma urval genom träning, uppdrag eller upptäckter. Kanske går det att söka upp en mästare som Björn och lära sig hans teknik. Följeslagare kan utvecklas genom erfarenhet.

#### Så kan vi prova idéerna i Combat Lab

Under *Config* kan varje vapen, färdighet, klass och ras få egna beteendeinställningar. På NPC:n ser vi det samlade resultatet. Prova att skapa en tränad mänsklig riddare med tvåhandsyxa och 20 % individuell variation. Lås klassen och vapnet, lotta om en enda teknik eller skapa en helt ny individ. Jämför med orchen Gruk, en våghalsig och hämndlysten bärsärk som är mästare med tvåhandsyxa. Han kan ha fått *Whirlwind* från vapenträningen, stridsrop från klassen och blodraseri från sitt ursprung.

| Testläge | Vad jämför vi? |
| --- | --- |
| Fasta värden | Upprepa samma situation utan slump för att hitta fel. |
| Fast slumpfrö | Upprepa samma urval och beslutsvariation med samma startläge och indata. |
| Ny slump | Skapa en ny individ för varje försök och jämför hur olika motståndarna känns. |

I beteendemonitorn kan vi visa vilka alternativ NPC:n övervägde, vad som påverkade poängen, varför en teknik var otillgänglig och hur beslutet faktiskt gick. Då går det att se skillnaden mellan att riddaren aldrig upptäckte hugget, valde att väja och försökte parera för sent.

### Fiender som lär sig spelarens stridsstil

Fiender skulle kunna lära sig känna igen mönster i hur spelaren slåss och anpassa sin taktik därefter. Om spelaren ofta gör två snabba hugg följda av ett tungt slag kan fienden till exempel börja väja efter det andra hugget.

### Bygg egna testarenor i Combat Lab

Börja med en tom plan och placera ut väggar, pelare, lådor, staket, dörrar, ramper och trappor. Flytta, vrid, kopiera och ta bort föremål. Markera startpunkter och riktning för spelare, träningsdockor och NPC:er. Ett valbart rutnät med avstånd i meter gör det lätt att återskapa en situation.

Spara arenan som en mall och koppla den till olika möten. Återställ alla till samma startläge med ett knapptryck för att jämföra vapen, kameravinklar och hur NPC:er tar sig runt hinder. En smal korridor kan avslöja om yxan går genom väggen. En trappa kan visa om fötterna tappar kontakten med marken.

### Samordning mellan fiender

I Combat Lab kan vi jämföra hur samma grupp slåss med olika grad av samordning. I dag väljer varje fiende själv när den anfaller. Hur förändras striden om högst två får anfalla samtidigt? Om bara en går till anfall kan de andra försöka komma runt spelaren, hålla avstånd eller vänta på en öppning.

Prova samma uppställning flera gånger och jämför hur ofta anfall överlappar, hur mycket skada spelaren tar och om det går att hinna se och parera nästa slag. Ska fiendetyp, träning eller svårighetsgrad påverka hur väl gruppen samarbetar?

## Spelvärlden

### Start i den senaste trygga zonen

När du startar spelet börjar du alltid i den trygga zon du besökte senast. Det kan vara en by, ett slott eller en grotta. Där finns handlare och uppdragsgivare.

### Variation mellan besök

Varje gång du går in i en zon slumpas zonens utseende så att det känns mindre repetitivt att återvända.

## Game Lab

Vi skulle kunna bygga vidare på Combat Lab och samla verktygen för att skapa, granska och testa spelinnehåll i **Game Lab**. Ett första mål är att kunna sätta ihop ett nytt vapen, en färdighet eller en fiende utan att skriva kod när alla mekaniker redan finns.

### Designerprofiler och ändringshistorik

Låt var och en välja en designerprofil som Game Lab kommer ihåg på datorn. Visa i varje definitions historik vem som skapade, ändrade, granskade eller publicerade den och när. Då kan vi se vem som ändrade fryschansen på Frostbite även om någon annan gjorde Git-committen.

Alla i gruppen skulle kunna fortsätta redigera fritt. Om vi senare behöver ägarskap eller behörigheter kan vi skilja på vem som får redigera en delad definition och vilka värden som får ändras lokalt på ett föremål.

### Publiceringshistorik i Game Lab

Om det blir svårt att hitta tidigare balanseringar i Git skulle vi kunna visa varje publicering i Game Lab med tidpunkt, en valfri kommentar och de versioner av beroendena som användes. Spara bara ändrade definitioner och låt Git dela historiken mellan oss.

När vi jämför Frostbite med en tidigare version ska vi kunna se om skillnaden beror på vapnet eller på exempelvis Freezing. Låt oss återställa en äldre version till arbetskopian med samma permanenta ID och välja om vi vill ta med äldre beroenden. Visa vilka andra föremål som påverkas innan vi ändrar något delat. Spelet behåller den publicerade versionen tills vi har granskat och publicerat på nytt.

Vi kan vänta med att välja hur många versioner som ska sparas tills vi vet hur ofta vi behöver gå tillbaka.

### Sex flikar som arbetar med samma utkast

Öppna *Game Data* först. Låt flikarna följa den här ordningen.

| Flik | Vad gör vi här? |
| --- | --- |
| *Game Data* | Skapa, sök och redigera delade definitioner. Hit flyttar merparten av dagens *Config*, bland annat vapen, skada, kostnader, effekter och gemensamma stridsregler. |
| *Characters* | Bygg spelarmallar och NPC:er. Granska utseende, utrustning, inlärda tekniker, beteende och slutvärden på en synlig karaktär. |
| *Movement* | Redigera rörelseprofiler, förhandsgranska animationer och finjustera övergångar mellan rörelser. |
| *Actions* | Granska animationer bildruta för bildruta. Justera rörelser, greppbyten och när en handling kan träffa eller avbrytas. |
| *Combos* | Jämför slut- och startposer, välj tillåtna följdslag och prova kedjor med de tider och effekter vi just redigerat. |
| *Playtest* | Prova rörelser fritt eller möt träningsdockan, riddaren, en NPC eller en grupp. Ändra tillfälligt stridshastighet, skada och tillgång till uthållighet. |

**Prova en längre yxa.** Öka räckvidden för en vapentyp i *Game Data*. Öppna det tunga hugget i *Actions*, följ yxans bana och granska övergången till hugget underifrån i *Combos*. Utrusta en riddare med yxan i *Characters*, granska bytet från sprint till tungt hugg i *Movement → Transitions* och möt samma riddare i *Playtest*. Gå tillbaka till fältet för räckvidd utan att tappa urvalet. Alla sex vyer ska visa samma ändring.

Håll isär spelets sparade definitioner, arbetsutkastet och tillfälliga testvillkor. Vi kan spara ett experiment som en egen profil, ångra och göra om ändringar eller förkasta utkastet. Först när vi väljer att spara till spelet uppdateras de gemensamma definitionerna. Halv hastighet och obegränsad uthållighet stannar i testet.

### Movement i Game Lab

Överst väljer vi karaktär, utrustning och rörelseprofil, exempelvis *Warrior · Current equipment · Custom*. Visa vem som påverkas innan vi börjar redigera. Ändrar vi en gemensam profil eller gör vi ett undantag för just den här karaktären? Visa varifrån varje ärvt värde kommer och låt oss ta bort ett undantag för att följa grundprofilen igen.

Välj rörelse eller kategori till vänster, granska karaktären i 3D i mitten och justera värden till höger. Under förhandsvisningen finns tidslinjen, uppspelningsknappar och val för vad som ska ritas ut. Visa aktuellt värde, standardvärde och en återställningsknapp vid varje reglage. Förklara vad som händer åt båda hållen. För inbromsning kan vi skriva ”Höj värdet för att stanna på kortare sträcka när du släpper knappen. Sänk det för att glida längre.”

Märk funktioner som används i spelet, bara fungerar i labbet eller ännu är prototyper. Behåll *Extend*, *Full screen*, *Save* och *Cancel* som i *Actions*. Med *Open in Playtest* kan vi prova utkastet direkt med vald karaktär, utrustning och profil. När vi går tillbaka ligger samma reglage öppet.

#### Tre underflikar för rörelsedesign

- **Settings** samlar allmänna regler, utforskning, strid, acceleration och rörelsemängd, vändningar, sprint, hopp och landning, smygande och rörelseljud, belastning och rörlighet, uthållighet och utmattning samt kollisioner och knuffar. Hur mycket man får gå och vrida sig under varje fas av ett visst hugg eller försvar redigeras i *Actions → Movement & Rotation*.
- **Animations** visar viloposer för avslappnad, stridsberedd och utmattad karaktär. Välj gång framåt, bakåt, åt sidan eller diagonalt, jogg, löpning, sprint, stridssprint, små vändsteg eller en helomvändning. Granska även smygande upprätt och på huk, hopp från förberedelse till landning och reaktioner som att snubbla, vackla och resa sig. I löpbandsläget rör sig marken under karaktären så att fötterna stannar i bild. Vrid kameran, pausa, spela långsamt, upprepa ett avsnitt eller stega en bildruta i taget.
- **Transitions** jämför slutpos och startpos som i *Combos*. För *Sprint → Heavy attack* kan vi låta labbet välja stödfot automatiskt eller välja vänster fot själva. Prova en hybridövergång med 250 ms och 75 % bibehållen fart. Jämför med 150 ms för överkroppen och 300 ms för benen. Visa tiderna som överlappande fält och prova att låsa stödfoten och bevara vapnets läge. Bygg också en längre följd på tidslinjen, exempelvis *Idle → Walk → Sprint → Jump → Land → Heavy attack → Recover*. Flytta bytet mellan landning och hugg och spela upp just den delen igen.

### Rörelseprov under Playtest

Lägg *Movement* bredvid *Training Dummy*, *Sparring*, *NPC Testing* och *Encounter* i *Playtest*. Använd spelets vanliga kamera över axeln och samma styrning som i spelet. Börja med fri rörelse eller välj ett prov som placerar ut det som behövs och föreslår ett startläge. Låt oss justera upplägget och starta om från samma plats.

| Prov | Exempel på vad vi kan göra |
| --- | --- |
| Acceleration, bromsning och vändningar | Sprinta till en markering, släpp knappen och mät bromssträckan. Upprepa med en tvär vändning. |
| Sprint, hopp och landning | Hoppa över ett dike och följ tiden från landning till första möjliga hugg. |
| Terräng, lutning och utrustning | Prova samma backe med lätt och tung packning. Byt sedan rustning vid samma totalvikt. |
| Smygande och upptäckt | Passera en vakt och se vilket fotsteg vakten hörde. |
| Kollisioner och knuffar | Försök gå förbi en medspelare som först står avslappnad och sedan tar spjärn. |
| Försvar, uthållighet och utmattning | Backa med höjd sköld, ta emot upprepade slag och följ när garden bryts. |

#### Environment som gemensamt verktyg

En knapp öppnar samma *Environment*-panel i alla lägen under *Playtest*. Spara banan separat från karaktärer och testvillkor så att vi kan använda den igen när vi byter läge. Bygg först en smal gång i *Movement* och möt en medspelare där. Behåll gångens mått i *Encounter* och försök hålla den med sköld mot en grupp. Ändra bara bredden och se när två fiender kan angripa samtidigt.

| Del av banan | Vad kan vi ställa in? |
| --- | --- |
| Plan mark och ramp | Underlag, grepp, motstånd, lutning, längd och riktning |
| Trappa och hinder | Steghöjd, stegdjup, bredd, hinderhöjd och mellanrum |
| Hoppplattformar och passager | Avstånd, höjdskillnad samt gångens bredd och längd |
| Smygområde | Belysning, skydd, väder och bakgrundsljud |
| Kollisionsarena | Väggar, sluttningar och föremål som kan gå sönder |

#### Följ rörelsen medan vi spelar

Låt en liten panel visa varför karaktären rör sig som den gör. Ett exempel under sprint är 5,8 m/s av möjliga 7,0 m/s, acceleration 3,2 m/s² och vändning 145°/s. Visa samtidigt belastning 63 %, rörlighet 82 %, uthållighet 74/100 och strukturskada 15 %. På vått gräs i 12° lutning kan greppet vara 78 %, vänster fot stå i marken och höger fot vara i luften.

Slå på en markering i taget för färdriktning, kroppens och kamerans riktning, fotkontakt och glidning, tyngdpunkt, rörelsemängd, kollisionsform, hoppbana, ljudets räckvidd eller den vinkel som försvaret täcker.

#### Comparison Mode i Playtest

Spara ett utgångsläge som A och kopiera det till B. Ändra en sak i B, exempelvis utrustningen. Spela in knapptryckningar, när knapparna släpps och kamerarörelser med tidsangivelser. Kör båda försöken sida vid sida från samma startläge med samma styrsignaler och slumpfrö. Låt spelet beräkna rörelsen på nytt för varje sida så att skillnader i fotarbete, fart och slutposition syns.

| Exempelvärden för samma sprint och stopp | A · Lätt utrustning | B · Tung utrustning |
| --- | ---: | ---: |
| Fart när knappen släpps | 6,8 m/s | 5,9 m/s |
| Bromssträcka | 1,2 m | 2,1 m |

Markera var varje karaktär började bromsa och stannade. Vill vi undersöka enbart inbromsningen kan vi ge båda samma ingångsfart. Pausa, dra i den gemensamma tidslinjen, spela långsamt, stega en bildruta eller starta om båda samtidigt. Växla snabbt mellan A och B i helskärm.

Jämför också två rörelseprofiler, ursprunglig och ändrad animation, torr sten och vått gräs eller två sätt att vända kroppen. Behåll båda varianterna tills vi själva väljer vilken vi vill arbeta vidare med. Jämförelsen ska aldrig skriva över speldata automatiskt.

### Hitta och redigera speldata

Ge *Game Data* tre kolumner. Välj kategori till vänster, sök och filtrera bland resurser i mitten och redigera den valda resursen till höger. Exempelvis kan vi öppna *Equipment → Weapons*, filtrera på *Great axe* och välja *Executioner’s Great Axe*. Till höger ser vi egenskaper, rörelser, färdigheter, effekter, AI-beteende och referenser. Låt oss skapa, kopiera och ta bort resurser, byta en länk och öppna det valda vapnet direkt i *Playtest*. Behåll förklaringar, standardvärden, återställning per fält, utökad vy och helskärm.

| Kategori | Exempel på innehåll |
| --- | --- |
| Grunddata | Egenskaper och mätvärden (*stats*), uppsättningar av värden, taggar, hälsa, uthållighet, mana och progression |
| Mekaniker | Effekter, modifierare, villkor, utlösande händelser och stridsregler |
| Förmågor | Handlingar, färdigheter, rörelseuppsättningar (*movesets*), urval av färdigheter och vapenvana |
| Utrustning | Vapentyper, enskilda vapen, rustningar, tillbehör och förbrukningsvaror |
| Karaktärsutveckling | Raser, klasser, underklasser, karaktärsdrag och perks |
| AI | Beteendeprofiler, personligheter, taktik och perception |

I *Characters* kan vi välja en befintlig NPC, skapa en spelarmall eller generera en individ. För en riddare väljer vi till exempel ras, klass, nivå, fraktion, stridande eller civil, kropp, kläder, inventarier, färdigheter och personlighet. Byt ut yxan mot ett spjut och se vilka handlingar, bonusar och avståndspreferenser som ändras. Klicka på ett beräknat värde för att se vilka källor som bidrar.

**Referenser åt båda håll.** Från en färdighet kan vi öppna effekten *Stagger*. Där kan vi se vilka resurser som använder den, till exempel parering, tungt hugg och sköldstöt. Om 14 resurser använder effekten vill vi kunna granska alla 14 innan vi ändrar den. Vid borttagning behöver vi kunna ersätta eller ta bort länkarna. Kontrollera också att inga referenser saknas och att arv och beräkningar inte bildar cirklar.

### Egna resurskategorier i Game Lab

**Framtidsidé.** Tills vidare behåller vi fördefinierade kategorier och en gemensam egenskapseditor. Vi kan beskriva kategorierna med Godot-resurser så att vi senare kan låta designers skapa egna kategorier direkt i *Game Lab*.

Skilj på kategori, typ och enskild definition. För vapen är ett exempel *Weapons → Great Axe → Frostbite*. För fällor skulle motsvarigheten vara *Traps → Bear Trap → Poisoned Bear Trap*.

- Under *Core → Resource categories* väljer vi namn i singular och plural, ikon, plats i menyn och om kategorin ska stödja typer, arv, lokala ändringar och bekräftelse. För fällor kan editorn då lägga till *Core → Types → Trap types* och *Content → Traps*.
- Välj befintliga egenskapsgrupper för exempelvis skada, villkor, utlösande händelser, effekter, 3D-modell och ljud. Ange vilka fält som är obligatoriska, vilka som ärvs och vilka standardvärden de får.
- Pröva att skapa en återanvändbar egenskap för aktiveringsfördröjning. Ange decimaltal i sekunder, standardvärdet 0 och intervallet 0–60. Välj om värdet får ärvas, ändras lokalt och påverkas av modifierare. Samma egenskap kan användas för sprängladdningar.

| Typ av fälla | Utlöses av | Fördröjning | Resultat |
| --- | --- | ---: | --- |
| Björnfälla | Kontakt | 0 s | Ger 50 i skada och håller fast målet |
| Tryckplatta | Tyngd | 0,5 s | Aktiverar ett annat föremål |
| Magisk runa | Närhet | 1 s | Ger 30 i skada och sätter eld på målet |

En förgiftad björnfälla kan ärva björnfällans inställningar och lägga till gift lokalt. Editorn kan kombinera mekaniker som spelet redan stödjer. Nya sätt att placera fällor, upptäcka tyngd eller hålla fast ett mål behöver fortfarande kod i Godot om stödet saknas.

### Återanvändbara resurser

En möjlig lösning i Godot är att spara gemensamma definitioner som separata `.tres`-filer. En resurs kan hänvisa till flera andra. Vi kan välja befintliga delar när vi skapar något nytt och öppna varje del från editorn. Noder i spelet sköter exempelvis rörelse, animation och träffkontroll. Vi behöver själva bestämma hur spelet och verktyget räknar fram ärvda värden och lokala ändringar.

**Exempel på en färdighet.** *Heavy Attack* kan samla en hänvisning till animationen för ett tungt yxhugg, ett vapenkrav, en kostnad i uthållighet, en kontroll av vapnets svep, fysisk skada, effekten *Stagger*, avbrottsregler, tillåtna följdslag och råd till AI:n om när hugget passar. Flera färdigheter kan använda samma animation.

| Färdighet | Animation | Skada | Uthållighet | Mana | Effekt vid träff |
| --- | --- | ---: | ---: | ---: | --- |
| *Heavy Attack* | Tungt svinghugg | 150 % | 25 | 0 | Motståndaren vacklar |
| *Flaming Strike* | Tungt svinghugg | 120 % | 30 | 15 | Eldskada och brännskada |
| *Crushing Strike* | Tungt svinghugg | 130 % | 35 | 0 | Skada på rustningen och risk att falla |

Omvänt kan samma parering välja olika animationer för tvåhandsyxa, svärd, dolk och sköld. En stridshammare kan dela lätt hugg, tung attack, skaftstöt och parering med yxan men ha ett eget krossande slag uppifrån. Utanför strid kan en låst dörr kräva en dyrk, spela upp en rörelse, förbruka dyrken och låsas upp. Krav, kostnad, utlösande händelse och effekt kan beskrivas på samma sätt som för en stridsfärdighet.

### Vilka värden kan dela samma system?

En *StatDefinition* beskriver ett mätvärde. Attackhastighet kan till exempel ha namnet *Attack speed*, nyckeln `attack_speed`, kategorin strid, enheten procent, grundvärdet 100 och gränserna 10–300. Ange också vad värdet gör och om det går att påverka med modifierare. Alla siffror i avsnittet är räkneexempel.

En uppsättning (*StatSet*) samlar de värden ett visst slags objekt behöver och anger startvärdena.

| Vem eller vad? | Exempel på värden |
| --- | --- |
| Karaktär | Styrka, uthållighet, smidighet, intelligens, maximal hälsa, återhämtning av mana och bärförmåga |
| Strid | Attackhastighet, kritisk träffchans, balans, motstånd mot eld eller blödning, längd på undanmanöver och bonus till pareringsfönstret |
| Föremål | Grundskada, vikt, räckvidd, hantering, skydd och maximal hållbarhet |
| NPC | Mod, aggression, tålamod, reaktionstid, föredraget avstånd och synhåll |
| Utanför strid | Förhandlingsförmåga, ljudnivå, tillverkningshastighet och anseende hos en fraktion |
| Förstörbar dörr | Maximal hälsa, fysiskt motstånd och eldmotstånd |

**Härledda värden.** Om maximal hälsa är 100 + 10 × uthållighet och bärförmåga är 20 + 3 × styrka, ökar en ring med +5 styrka bärförmågan med 15. Ta av ringen så räknas värdet om. Visa beräkningen och källorna i editorn.

**Modifierare.** Ange vilket värde som påverkas, på vilket sätt, med hur mycket, från vilken källa, under vilka villkor, hur länge och för vilka handlingar. *Berserker’s Rage* kan ge +15 % attackhastighet i närstrid så länge hälsan är under 30 %. Rädsla kan sänka mod med samma mekanik. Prova fasta tillägg och avdrag, procent, multiplikation, ersättning av ett värde och lägsta eller högsta tillåtna värde. Visa i vilken ordning de används.

**Vem äger värdet?** När en karaktär anfaller kan vi kombinera det använda vapnets grundhastighet med karaktärens bonus, färdighetens multiplikator, utrustning och tillfälliga tillstånd. En bonus som bara gäller svärdet i höger hand ska inte följa med dolken i vänster hand.

**Vad hör hemma någon annanstans?** Animationens faser, träfffönster, tillåtna avbrott, kedjor och AI:ns beslutsregler behöver egna definitioner. Ett pareringsfönster på 200 ms kan bli 250 ms för en karaktär med +25 % bonus. Den delade animationen behåller sina 200 ms.

Håll också isär delade definitioner och vad som händer just nu. Två riddare kan använda samma färdighet och ändå ha olika lång tid kvar innan de kan använda den igen. Aktuell hälsa, uthållighet, återstående blödningstid, inlärda tekniker och pågående beslut hör till individen. Slitage hör till det enskilda exemplaret av vapnet.

### Arv och lokala ändringar

När vi skapar en ny yxa väljer vi vapentyp. Typen kan ge en gemensam stridsställning, rörelseuppsättning, grupp av möjliga färdigheter, AI-profil och grundvärden. Spara sedan bara det som skiljer den nya yxan från typen.

| Tvåhandsyxa | Grundskada | Vikt | Särdrag |
| --- | ---: | ---: | --- |
| Järnyxa | 80 | 8 kg | Använder typens rörelser och AI |
| Stålyxa | 100 | 8,5 kg | Samma rörelser och AI som järnyxan |
| Bödelns yxa | 120 | 10 kg | Egen blödningschans och tekniken *Execution* |

**Välj var ändringen ska gälla.** En möjlig ordning är *Tvåhandsvapen → Tvåhandsyxor → Tunga tvåhandsyxor → Bödelns yxa → Kungens bödelsyxa*. Redigera *Tunga tvåhandsyxor* för att ändra grundattackerna för alla tunga yxor utan att påverka lättare yxor. Redigera *Bödelns yxa* för att ändra just den modellen och eventuella varianter som ärver från den. Håll arvet grunt där det går. Låt obesläktade vapentyper dela en resurs när de behöver samma rörelse.

#### Ett gemensamt rörelsemönster med undantag

| Handling | Järnyxa | Stålyxa | Bödelns yxa | *Frostbite* |
| --- | --- | --- | --- | --- |
| Lätt attack | Ärvd | Ärvd | Ärvd | Ärvd |
| Tung attack | Ärvd | Ärvd | Lokalt ändrad | Ärvd |
| Hugg underifrån och uppifrån | Ärvda | Ärvda | Ärvda | Ärvda |
| Skaftstöt | Ärvd | Ärvd | Bortvald | Ärvd |
| Parering | Ärvd | Ärvd | Ärvd | Lokalt ändrad |
| *Execution* | – | – | Tillagd | – |
| *Frost Nova* | – | – | – | Tillagd |

Lägg till *Horizontal Cleave* på typen *Tvåhandsyxor* så får alla fyra vapnen svepet. Lägg i stället till det på stålyxan så får bara stålyxan det. Om *Frostbite* ska ha en helt annan tung attack kan vi ersätta den med ett ishugg och låta resten av rörelserna fortsätta följa typen.

**Ändra ett fält i taget.** På bödelns yxa höjer vi det tunga huggets skada från 150 till 180 % och kostnaden från 25 till 30 poäng uthållighet. Vi lägger också till 20 % chans att orsaka blödning. Yxan ärver fortfarande animationen, hur länge karaktären drar tillbaka vapnet, hur lång tid återhämtningen tar och hur länge motståndaren vacklar. Sänker vi sedan förberedelsen för alla tunga tvåhandsyxor från 300 till 250 ms får bödelns yxa den kortare förberedelsen och behåller sina tre egna ändringar.

#### Fast värde eller modifierare?

Tre sätt att höja skadan till 180 % ger olika resultat nästa gång vi balanserar grundattacken. Här anges skadan som andel av vapnets grundskada.

| Val för det tunga hugget | Grundattacken ger 150 % | Grundattacken höjs till 200 % |
| --- | ---: | ---: |
| Följ grundattacken | 150 % | 200 % |
| Ange ett eget fast värde på 180 % | 180 % | 180 % |
| Lägg till 30 procentenheter | 180 % | 230 % |
| Multiplicera med 1,2 | 180 % | 240 % |

#### Så kan vi visa arvet i editorn

När vi öppnar ett enskilt vapen gäller redigeringen lokalt som standard. Visa grundvärde, faktiskt värde och källa för varje fält. Märk raderna med både text och färg, exempelvis grått för *Ärvt*, blått för *Ändrat*, grönt för *Tillagt* och orange för *Bortvalt*.

- **Redigera grunddefinitionen** öppnar den delade källan. Visa vilka vapen som påverkas innan vi sparar. Om 24 vapen hör till typen kan 19 få den nya skadan, fyra ha ett eget fast värde och ett ha ersatt attacken helt.
- **Ändra lokalt** låter oss välja ett eget värde eller en modifierare för ett enskilt fält. Övriga fält följer källan.
- **Lägg till, välj bort eller ersätt** ändrar vilka handlingar eller effekter som finns på den valda modellen. En bortvald skaftstöt finns kvar på grundtypen.
- **Gör fristående** skapar en egen kopia av attacken. Visa vilka delar, till exempel animationen, som fortfarande är delade länkar.
- **Återställ arv** tar bort ett lokalt undantag eller alla undantag på en gång. Om grundattacken nu ger 200 % återställs skadan till 200 % även om den var 150 % när vi gjorde ändringen.

Samma arbetssätt kan ge en kunglig riddare fler försvarstekniker än en vanlig riddare, en vargvariant större kropp och högre aggression, en plundrarkapten en ledarförmåga eller en starkare läkande dryck större verkan. Vi kan även låta en elitvakt ärva riddarens AI och bara ändra reaktionstid och precision.

### Animationsbibliotek och färdigheter

Samla animationerna under *Game Data → Animations*. Öppna samma resurser från *Movement*, *Actions* och *Combos*. Låt oss hitta en rörelse via skelett, vapentyp, redigerbar underkategori, färdighet och eventuell variant. Spara kategorierna som egna uppgifter så att vi kan byta namn på ett klipp utan att det försvinner ur urvalet.

| Del | Vad bestämmer den? |
| --- | --- |
| Animation | Hur rörelsen ser ut. Källan kan vara ett klipp från Blender, en procedur i spelet eller en kombination. |
| Animationsbibliotek | Vilka rörelser som hör ihop och kan återanvändas av flera vapen eller karaktärer. |
| Färdighet | Vad handlingen gör, till exempel skada, kostnad, träfffönster och effekter. Varje färdighet har en egen länk till en standardanimation och kan erbjuda varianter. |
| Rörelseuppsättning (*Moveset*) | Vilka färdigheter vapnet erbjuder och vilken plats varje färdighet har. |
| Vapen | Vilken uppsättning och vilket bibliotek som används samt vilka val som avviker från vapentypen. |
| Övergång | Hur slutposen i en rörelse möter startposen i nästa. |

Två vapen kan använda samma färdigheter med olika animationer. *Heavy Attack*, *Flaming Strike* och *Crushing Strike* kan även dela en rörelse men ha olika spelregler. En animerad simrörelse kan granskas innan vattnet fungerar. Simfysiken kan i sin tur provas med en tillfällig rörelse.

#### Exempel på bibliotek för Great Axe

| Underkategori | Exempel på innehåll |
| --- | --- |
| *Light Attacks* | Diagonal Cut, Horizontal Cut, Quick Overhead, Reverse Cut |
| *Heavy Attacks* | Heavy Diagonal, Heavy Overhead, Underhand Swing, Sweeping Strike |
| *Special Attacks* | Spinning Cleave, Charging Strike, Leaping Strike, Armor Breaker |
| *Secondary Attacks* | Shaft Bash, Pommel Strike, Hook and Pull |
| *Defence* | Block, Parry, Deflection |
| *Movement* | Combat Idle, Combat Walk, Combat Sprint |
| *Weapon Handling* | Draw Weapon, Sheathe Weapon, Change Grip |

Behåll *Light Attack* och *Heavy Attack* som enkla namn tills vi behöver skilja på flera tekniker. När en variant tillkommer får den ett beskrivande namn. I hela biblioteket kan vi visa *Heavy Diagonal — Right-handed Swing*, *Heavy Diagonal — Left-handed Swing* och *Heavy Diagonal — Wide Stance*. I den valda färdighetens lista räcker det med namnet efter strecket. Låt även *Sweeping Strike* ha *Standard* och *Extended*. Använd beständiga interna ID:n, exempelvis `greataxe_heavy_diagonal_right`, oberoende av visningsnamn och filplats.

#### Så väljer vi animation när vi skapar eller ändrar en yxa

1. Öppna *Game Data → Weapons → Great Axe → Black Iron Great Axe → Moveset*. Börja med den ärvda uppsättningen *Standard Great Axe*. Visa alla yxans färdigheter och en knapp för att lägga till fler.
2. Välj platsen *Heavy Attack*. Listan *Skill* visar passande tunga attacker för tvåhandsyxa. Välj *Heavy Diagonal*. Standardanimationen väljs direkt.
3. **Visa den extra listan *Animation Variation* bara när den valda färdigheten har fler än en användbar variant.** Välj exempelvis *Wide Stance*. Byt till *Heavy Overhead* med en enda animation. Då försvinner listan och yxan använder den nya färdighetens klipp. Saknas en animation helt visas *Unassigned* och skapandeguiden.
4. Spela upp rörelsen med det valda vapnet och den valda kroppen. Visa om valet är ärvt eller lokalt. Spara enbart undantaget på yxan. *Restore inheritance* tar bort undantaget och följer det aktuella grundvalet igen.

Börja med *Fixed*. Den valda varianten spelas varje gång. Senare kan vi diskutera slumpmässigt val bland tillåtna varianter, växling mellan höger och vänster, val via styrningen eller val utifrån ställning och föregående hugg. Kontrollera då att alla spelare ser samma variant och träfförlopp.

**Välj ett annat klipp eller skapa en ny färdighet.** Öppna *Assign existing animation* för att söka i hela biblioteket. Förvalen begränsar listan till rätt vapentyp, underkategori och kompatibelt skelett. *Show all* låter oss granska övriga klipp. Visa varför ett klipp inte passar. Ange om vi ändrar den delade färdigheten eller gör ett undantag på just den här yxan. Att välja en annan animation ska bevara färdighetens skada, kostnad och effekter. Uppmärksamma oss på träffögonblick, vapnets bana, förflyttning och följdslag som behöver granskas.

**Arv i praktiken.** Järnyxan och stålyxan ärver *Heavy Diagonal*. Bödelns yxa får i detta försök *Heavy Overhead* i samma plats. Alla tre får förbättringar av den gemensamma lätta attacken. Om vi enbart byter variant på järnyxan behåller stålyxan sitt val. Visa vilka färdigheter och vapen som använder en delad animation innan vi ersätter den.

#### Arbetsfiler i Blender och separata klipp i Godot

Håll närbesläktade rörelser tillsammans i Blender när vi behöver jämföra poser. Dela upp arbetsfilerna när två personer behöver redigera olika rörelser samtidigt. För nya Blender-animationer vill vi prova att exportera varje klipp för sig, så att en förbättring av ett tungt hugg kan granskas och bytas ut oberoende av de andra klippen.

```text
blender/humanoid/great_axe/
    great_axe_attacks.blend
    great_axe_defence.blend
    great_axe_combos.blend
    great_axe_movement.blend

animations/humanoid/great_axe/
    light_attacks/diagonal_right.glb
    heavy_attacks/diagonal_right.glb
    heavy_attacks/diagonal_left.glb
    heavy_attacks/overhead_standard.glb
    heavy_attacks/underhand_left.glb
    secondary_attacks/shaft_bash.glb
```

Låt varje Blender Action i `great_axe_attacks.blend` innehålla en rörelse. Utgå från samma referensrigg. Prova att exportera bara valt klipp och nödvändiga skelettdata så att vi slipper en ny kopia av kropp och utrustning för varje hugg. Verifiera först att ett sådant klipp fungerar med spelarens befintliga rigg och procedurstyrda grepp i Godot. Behåll fungerande procedurer och befintliga samlade klipp medan vi provar arbetsflödet.

Använd motsvarande indelning för gångarter, simning, klättring, reaktioner, magi, interaktioner och gester. Lägg rörelser för andra skelettfamiljer i egna bibliotek när det behövs. Ett bibliotek kan blanda procedurstyrd gång, ett hugg från Blender med greppkorrigering i spelet och en helt föranimerad specialattack.

**Från fil till färdighet.** Koppla den importerade rörelsen till en animationsresurs med stabilt ID, källa, fil och klippnamn, kompatibel rigg, längd, upprepning och uppgift om kroppen förflyttas av spelet eller animationen. Ange vid behov grepp, start- och slutpos, fotkontakter, vapenkontakt och procedurstyrda korrigeringar. Länka resursen till färdighetens standardval eller lägg till den som variant. Förflyttningen ska räknas en gång. Granska sedan *Heavy Diagonal → Underhand Swing* i *Combos* och prova mot dockan i *Playtest*.

#### Tomma platser och skapandeguide

Låt planerade rörelser finnas som namngivna platser i biblioteket utan att de blir spelbara. Filtrera på tilldelade, otilldelade, procedurstyrda, importerade och kombinerade animationer. Håll utvecklingsplan, uppgifter och teststatus utanför Game Lab.

**Exempel med simning.** Öppna *Movement → Swimming → Swimming Forward*. Om platsen är tom visar vi `swimming_forward`, *No animation assigned*, *Animation creation guide* och *Assign existing animation*. Visa relaterade rörelser som *Floating*, *Diving*, *Surfacing* och *Leaving Water*. Förhandsgranska tilldelade rörelser direkt.

Guiden har fyra delar. *Design* beskriver rörelsen, *Blender* visar rätt modell och rigg, *Export* anger namn och sökväg och *Integration* visar vilken plats och färdighet klippet ska kopplas till. Anpassa instruktionerna efter animationskällan. Med *Copy animation request* får vi en redigerbar förfrågan till Codex med valda ID:n, rigg, vapen, referensposer, längd, övergångar och filvägar.

> Skapa en framåtriktad simrörelse i Blender för den befintliga spelarriggen. Prova en sömlös cykel på 1,2 sekunder med kroppen horisontell, samordnade arm- och bentag, naturlig bålvridning och huvudet över den tänkta vattenlinjen. Låt spelet sköta förflyttningen. Koppla klippet till swimming_forward och granska övergången från flytläge.

För befintliga rörelser visar vi källan och låter oss kopiera en begäran om ändring, byta animation eller återställa ursprunget. Exempelvis kan vi be om större bålvridning under uppladdningen och en mjukare återgång efter ett tungt yxhugg med bibehållen förberedelse, träfftid och spelbalans.

#### Första provet av animationsbiblioteket

- Byt bara högerhugget på en yxa. Kontrollera efter omladdning att vänsterhugget, övriga färdigheter och andra yxor är oförändrade. Återställ arvet och ändra därefter grundvalet.
- Växla mellan en färdighet utan klipp, en med ett klipp och en med flera varianter. Kontrollera att en tidigare vald variant inte följer med till fel färdighet.
- Spela samma tunga hugg med olika kroppsmått. Granska båda händerna på skaftet, stödfoten, vapnets bana, träffögonblicket och övergången till nästa attack. Kontrollera att en ändring av visningsnamnet bevarar alla länkar.

### Första försöket i Game Lab

Börja med en vapentyp, en järnyxa, ett tungt hugg, en parering, effekten *Stagger*, en modifierare, ett karaktärsdrag och en NPC. Skapa sedan en andra yxa från samma typ. Ge den ett eget skadevärde och en extra attack. Ändra den gemensamma förberedelsen, spara, öppna igen och jämför båda yxorna i labbet och spelet. Återställ arvet på den andra yxan och kontrollera att den följer dagens grundvärden.

Om försöket fungerar kan vi flytta över fler delar från Combat Lab stegvis. Samma editor skulle senare kunna hantera exempelvis loot, tillverkningsrecept, handel, uppdrag och miljöeffekter.

## Rörelse, utrustning och färdighetsutveckling

Efter arbetet med Combat Lab vill vi ta oss an rörelsesystemet. En riddare i plåt och en *Rogue* i läder ska kunna hålla ihop under en lång resa men välja olika sätt att undvika samma yxhugg.

**Utgångspunkten är två rörelselägen och en separat flagga för pågående strid.** Vi vill också skilja utrustningens vikt från hur den begränsar rörelserna. Hur tekniker låses upp är fortfarande öppet. Alla siffror nedan är exempel att prova i Game Lab.

### Utforskning och strid

| Rörelseläge | Vad styr det? | Exempel |
| --- | --- | --- |
| Utforskning | Gång, jogg, sprint och resans uthållighetskostnad | Spelaren kan springa längs en väg med draget vapen och se sig över axeln. |
| Strid | Fotarbete framåt, åt sidan och bakåt, korta ruscher och undanmanövrer | Spelaren kan backa med garden uppe eller röra sig runt en motståndare. |

**Rörelseläget** styr hur karaktären rör sig just nu. Vi kan prova att låta mållåsning, gard eller en attack aktivera stridsrörelserna. Att dra vapnet behöver inte räcka. Om en fiende får syn på spelaren bakom ett träd ska spelaren kunna fortsätta springa utan att plötsligt sakta ner.

**Stridsflaggan** avgör bland annat när resebonusar får användas. Tänk att spelaren blir anfallen, släpper mållåsningen, stoppar undan vapnet och flyr. Spelaren kan springa fritt igen medan flaggan ligger kvar. Först när spelaren kommit undan återgår resebonusarna. Vi behöver prova hur avstånd till hotet och tid sedan senaste angreppet ska samverka. Att snabbt dra och stoppa undan vapnet ska aldrig ge extra fart mitt i en duell.

Resestövlar kan ge 15 % högre fart på resan. En långdistanslöpare kan förbruka mindre uthållighet under sprint. En skogsvan jägare kan röra sig snabbare genom skogen och en bergsbo kan tappa mindre fart i branta backar. Sådana bonusar lämnar fotarbetet i strid oförändrat.

### Acceleration, inbromsning och rörelsemängd

Två spelare springer mot en dörr och svänger tvärt genom den. Den lätt utrustade spelaren når full fart tidigare och kan ta en snävare sväng. Riddaren behöver börja bromsa tidigare. Båda ska få direkt respons på styrningen. Visa hur karaktären sätter ner foten, tar emot vikten och skjuter ifrån så att fötterna inte glider.

| Rörelse att prova | Lätt utrustning | Tung utrustning |
| --- | ---: | ---: |
| Gång | 1,6 m/s | 1,6 m/s |
| Sprint under resa | 7,0 m/s | 6,5 m/s |
| Tid till full sprint | 0,6 s | 1,0 s |
| Tid att stanna efter sprint | 0,3 s | 0,5 s |
| Uthållighetskostnad för sprint när den är aktiv | 100 % | 140 % |
| Sidled i strid | 2,8 m/s | 2,4 m/s |
| Byte från vänster till höger i strid | 0,20 s | 0,40 s |

På resa får tyngden främst märkas när man accelererar eller springer länge. I strid märks den mer när man bromsar, byter riktning eller försöker ta sig runt en sköld. Utgå från den faktiska farten. Även en tung riddare bör kunna stanna nästan direkt efter ett litet steg. I full fart kan samma tyngd ge en kraftigare axeltackling och göra riddaren svårare att knuffa ur kurs.

Skilj på kamerans riktning, vart kroppen är vänd, färdriktningen och attackens riktning. Låt spelaren sikta om under förberedelsen, vrida sig mindre när vapnet accelererar och följa slagets bana när hugget väl är på väg. Då kan en motståndare faktiskt kliva ur ett tungt hugg.

### Rörelseprofiler i Game Lab

**Första valet är kamerastyrning med sidsteg även utan mållåsning.** Musen styr kameran och karaktären följer dess riktning. W går framåt, S backar, A och D ger sidsteg och Skift + W ger sprint. Håll Alt för att se dig omkring utan att ändra kroppens riktning eller färdvägen. Vänster musknapp används för anfall, höger för parering och Tab för mållåsning.

Prova tre sparade profiler under *Movement → Settings*. Byt profil med en knapp mitt i ett speltest så att vi kan känna skillnaden med samma karaktär och utrustning.

| Profil | Utan mållåsning | Sidsteg och gång bakåt | Fri kamera | Vändning i sprint |
| --- | --- | --- | --- | --- |
| Kamerastyrd (första valet) | Kroppen följer kameran | Alltid | Håll Alt | Valbar |
| Inspirerad av Elden Ring | Kroppen vänder sig i färdriktningen | Vid mållåsning | Normalt olåst | Vändsteg |
| Hybrid | Följ färdriktningen under utforskning och kameran i strid | I stridsläge | Under utforskning | Vändsteg |

Med mållåsning försöker karaktären hålla motståndaren framför sig. En fiende som rusar förbi ska kunna komma runt ryggen om karaktären inte hinner vända sig. Mållåsning ska respektera samma begränsningar som manuell styrning under ett hugg.

Låt oss skapa en egen profil genom att ändra en regel i taget. Vi kan till exempel behålla sidsteg men låta S vända karaktären under utforskning. Separata val styr om kroppen följer kameran, om överkroppen får vrida sig, om fötterna flyttas vid stillastående och om sprint kräver ett vändsteg. Prova åtta rörelseriktningar med fart framåt på 100 %, snett framåt 90 %, åt sidan 80 %, snett bakåt 70 % och bakåt 65 %.

### Vändningar i Game Lab

Under *Movement → Settings → Turning & Rotation* väljer vi **hur kroppen vänder sig** oberoende av styrprofilen. Behåll direkt respons på kameran i alla försök.

- **Direkt.** Kroppen följer den önskade riktningen omedelbart. Använd som jämförelse.
- **Mjuk.** Kroppen vrider sig gradvis tills den hunnit ikapp.
- **Med fotarbete.** Huvud och överkropp följer först. Vid en större vinkel flyttar karaktären fötterna och vid en helomvändning tar den ett tydligt vändsteg.
- **Med rörelsemängd.** Fart och belastning påverkar inbromsning, svängradie och hur snabbt karaktären kan byta riktning.

**Exempel att justera.** Prova 65° som gräns för huvudet och 35° för överkroppen. Börja flytta fötterna vid 45° skillnad mellan kroppens och den önskade riktningen. Prova en hel vändanimation från 135°. Visa vad varje reglage påverkar, dess standardvärde och en knapp för att återställa det.

| Högsta vridhastighet att prova | Stillastående | Gång | Löpning | Sprint | Stridsställning |
| --- | ---: | ---: | ---: | ---: | ---: |
| Grader per sekund | 540 | 450 | 360 | 180 | 400 |

Låt oss begränsa vanlig förflyttning och pågående handlingar var för sig. Vi kan då jämföra fri vändning under gång med begränsad vändning under sprint, undanmanöver och hugg. Slå på vikt, rustningens begränsningar, rörelsemängd och animationsfas var för sig för att hitta orsaken när styrningen känns trög.

Under *Actions → Directional control* kan varje attack få egna gränser. Prova ett tungt hugg med 360°/s under förberedelsen, 180°/s under uppladdningen, 60°/s under accelerationen, 10°/s under träffen, 20°/s i efterrörelsen och 180°/s under återhämtningen. Visa tillåten vridning på tidslinjen och jämför med ett dolkstick som går att rikta om längre.

#### Så kan vi jämföra vändningar

**Animationsförhandsvisning.** Spela upp samma förlopp automatiskt i normal fart, i slow motion eller bildruta för bildruta. Lås kameran på en fast plats för att se fötterna eller rotera runt karaktären. Visa fyra märkta pilar för kropp (grön), kamera (blå), rörelse (gul) och attack (röd). Markera i en cirkel hur långt överkroppen får vrida sig innan fötterna måste flyttas.

**Speltest.** Styr själv med den vanliga kameran över axeln. Byt profil, återställ startläget och upprepa försöket. Jämför samma rörelse med 10 och 45 kg last, gärna sida vid sida. Behåll samma rustning när vi testar vikten.

| Försök | Vad tittar vi efter? |
| --- | --- |
| Vrid 45°, 90° och 180° på stället | När följer överkroppen med, när flyttas fötterna och när behövs ett vändsteg? Glider någon fot? |
| Vänd tvärt i sprint och spring sedan i en cirkel | Hur lång blir bromssträckan? Hur snävt går det att svänga? |
| Gå i sidled runt en fiende med och utan mållåsning | Går det att hålla garden riktad mot fienden utan att fötterna korsas? |
| Låt en fiende springa bakom karaktären | Hinner kroppen ikapp kameran? Finns det en verklig öppning för att flankera? |
| Flytta målet i olika faser av samma tunga hugg | När blir det för sent att rikta om slaget? Stämmer vapnets bana med det vi ser? |

### Vikt och bärförmåga

Ge varje föremål en vikt i kg. Visa hur mycket karaktären har på sig, hur mycket som ligger i packningen och hur stor del av bärförmågan som används. Räkna varje föremål en gång. Låt styrka och eventuellt uthållighet påverka bärförmågan.

| Utrustning | Vikt |
| --- | ---: |
| Järnyxa | 8 kg |
| Stålhjälm | 2 kg |
| Bröstplåt | 12 kg |
| Brynjehosor | 5 kg |
| Läderstövlar | 1,5 kg |
| Ring | 0,1 kg |
| **På kroppen** | **28,6 kg** |
| Övrig packning | 9,4 kg |
| **Totalt** | **38 kg** |

Med 60 kg i bärförmåga blir belastningen ungefär 63 %. Prova en gradvis ökning av ansträngningen så att en ny hjälm inte plötsligt ändrar hela rörelsemönstret. Jämför också **samma last på 30 kg** hos en magiker som orkar bära 40 kg (75 %), en tränad krigare med 60 kg (50 %) och en stark orch med 90 kg (33 %).

*Stark rygg* kan ge 15 kg extra bärförmåga. En förbannelse kan minska bärförmågan med 30 %. Föremålens vikt förblir densamma. En öppen fråga är om ryggsäcken ska påverka balansen annorlunda än utrustning nära kroppen. Ska man kunna lägga av sig den före ett svårt möte och hämta den efteråt?

### Rustningens egenskaper och begränsningar

Jämför två lika tunga uppsättningar. Vikten förklarar hur svårt det är att få stopp på kroppen. Passform, material och konstruktion avgör hur lätt det är att vrida överkroppen, böja benen eller rulla. Undvik att lägga på samma accelerationsstraff igen bara för att ett föremål hör till kategorin tung rustning. Låt attackanimationernas hastighet vara oförändrad.

| Rustning | Möjliga fördelar | Möjliga nackdelar |
| --- | --- | --- |
| Läder | Tysta steg, god rörlighet vid klättring och undanmanövrer | Begränsat skydd mot stick och kraftiga slag |
| Ringbrynja | Följsam, bra skydd mot skärande hugg | Skramlar, behöver vaddering mot trubbiga slag |
| Plåt | Bra skydd, svårare att få ur balans, kraftfulla tacklingar | Kan hålla kvar värme, kräva mer kraft vid uppresning och begränsa vissa rörelser beroende på passform |

En stålhjälm med fällt visir kan begränsa synfält och hörsel. En bröstplåt kan begränsa vridningen i bålen, axelskydd kan hindra höga armrörelser och tunga stövlar kan göra stegen ljudligare. En stor ryggsäck kan hindra en kullerbytta även om bäraren är stark.

I *Game Data* kan vi låta **Rustning → Tung rustning → Plåt → Bröstplåt av stål** ärva skydd och egenskaper. Ett exemplar i mithril kan behålla skyddet men ha lägre vikt och bättre rörlighet. En välpassande plåtrustning kan också tillåta fler tekniker än en illa sittande med samma vikt.

**Rustningsvana** kan minska svårigheten att röra sig i rustningen. Om plåten ger 20 % extra ansträngning vid uppresning kan en van bärare få 15 % och en mästare 10 %. Bröstplåten väger fortfarande 12 kg. Börja gärna med ett gemensamt värde för rörelsefrihet och uttryckliga krav för enskilda tekniker. Separata värden för höfter, axlar och bål kan vänta tills vi ser ett behov.

#### Skydd per kroppsdel och en framtida idé om flera lager

**Första versionen.** Låt spelaren utrusta ett skydd per kroppsdel. Vid en träff mot bröstet räknar vi med bröstskyddet. Vid en träff mot huvudet räknar vi med hjälmen. En riddare utan hjälm får alltså inget skydd från bröstplåten vid en huvudträff.

En bröstplåt kan representera hela bröstskyddet, inklusive vaddering och eventuell ringbrynja. Föremålets skydd mot hugg, stick och trubbiga slag, vikt, hållbarhet och rörelsebegränsning gäller hela paketet. Underliggande lager kan synas på modellen utan att ge extra värden. Byter spelaren till en ringbrynja ersätter den hela bröstskyddet.

**Framtida idé.** Om vi vill ge spelaren fler val kan vi prova att utrusta en vadderad tröja (gambeson) närmast kroppen, en ringbrynja över den och en bröstplåt ytterst. Då behöver varje lager egna värden så att vadderingens vikt och skydd bara räknas en gång.

Jämför i *Game Lab* hur samma svärdshugg, spjutstick och klubbslag mot bröstet påverkar bäraren med ett komplett bröstskydd respektive tre separata lager. Byt sedan bara vadderingen. Ger valet mellan bättre skydd mot trubbiga slag, lägre vikt och större rörelsefrihet tillräckligt mycket för att motivera fler utrustningsval och reparationer?

#### Framtida diskussion om rörelsekrav för stridsfärdigheter

I första versionen gäller tröskelvärden för belastning och rörlighet bara för förflyttning. Anfall och försvar behåller sina nuvarande regler.

Senare kan vi diskutera om vissa stridsfärdigheter skulle vinna på egna rörelsekrav. Ett snurrande yxhugg kan kräva stor rörlighet i bålen medan ett rakt hugg uppifrån fortfarande fungerar i samma rustning. En försvarsteknik kan i stället kräva att armarna går att lyfta tillräckligt högt.

Innan vi bestämmer oss kan vi jämföra samma karaktär med bröstplåt och tygkläder respektive hel plåtrustning i *Game Lab*. Utgå från hur delarna tillsammans påverkar rörligheten. Gör sådana krav valet av utrustning mer intressant, eller blir det bara svårare att förstå vilka tekniker som går att använda?

### Undanmanövrer som egna tekniker

Låt en begränsning påverka rörelsen på tre olika sätt. Ett steg kan bli kortare, en rullning kan ersättas med ett garderat sidsteg eller en särskild akrobatisk teknik kan bli otillgänglig. Alla ska ha kvar en grundläggande möjlighet att väja.

| Teknik | Sträcka | Uthållighet | Återhämtning | Behåller garden | Minsta rörelsefrihet av 100 |
| --- | ---: | ---: | ---: | --- | ---: |
| Stridsrullning | 2,5 m | 25 | 400 ms | Nej | 75 |
| Undanmanöver med ett steg | 1,6 m | 15 | 250 ms | Nej | 45 |
| Garderat sidsteg i rustning | 1,0 m | 12 | 200 ms | Ja | 15 |

Varje teknik kan ha egen animation, rörelsekurva, kostnad och egna tidsfönster. Låt fötternas rörelse stämma med den faktiska förflyttningen. En *Rogue* kan rulla långt för att ta sig runt en fiende men behöver mer tid för att återfå balansen. Riddaren kan precis undvika hugget, behålla garden och stå kvar inom räckhåll för en kontring.

När utrustningen ändras ska spelaren se vilken teknik som kan användas, varför en annan är spärrad och vad undanmanöverknappen gör nu. Prova ett enkelt reservsteg utan utrustningskrav om ingen vald teknik fungerar.

### Flera vägar till bättre färdigheter

Håll isär **vad tekniken gör**, **hur karaktären lär sig den** och **om den går att använda just nu**. Samma regler ska fungera för spelare och NPC:er. När någon försöker rulla behöver rörelsesystemet bara kontrollera att karaktären kan tekniken och uppfyller kraven med nuvarande utrustning. Klassen kan påverka hur tekniken lärs in.

**Alternativ 1 – ett eget träd för varje färdighet.** Från en grundläggande undanmanöver kan spelaren välja mellan flera grenar.

| Gren | Första tekniken | Nästa steg | Specialisering |
| --- | --- | --- | --- |
| Undanmanöver | Längre undanmanöver | Snabb återhämtning | Dubbel undanmanöver |
| Fotarbete | Sidsteg | Kontringssteg | Anfall ur undanmanöver |
| Akrobatik | Stridsrullning | Dykande rullning | Undanmanöver med språng |

**Alternativ 2 – klassen sätter gränser.** En krigare kan bemästra parering, blockering och tung rustning men bara nå mellannivå i undanmanövrer. En *Rogue* kan parera enkla slag och specialisera sig på undanmanövrer och akrobatik. Avancerade vapenbindningar, avväpningar och vissa kontringar kan vara förbehållna krigaren.

**Alternativ 3 – gemensamma grunder och olika kostnader.** Alla får ett grundförsvar. En *Rogue* får billigare tillgång till akrobatik men kan lägga fler färdighetspoäng på avancerad parering. En krigare kan investera i rullning men behöver fortfarande tillräcklig rörelsefrihet för att utföra den.

**Alternativ 4 – klassfri utveckling.** Låt övning, en tränare, ett uppdrag eller ett särskilt föremål ge tillgång till en teknik. Då kan vi prova om färdigheter ska utvecklas genom användning, genom att spelaren fördelar poäng eller genom en kombination.

Spara inlärda tekniker på individen och håll tillfälliga förmågor från utrustning separata. En inlärd rullning finns kvar även när en ryggsäck hindrar den. Tar spelaren av ryggsäcken blir rullningen tillgänglig igen.

### Upptäcka stridstekniker genom strid och utforskning

Låt två krigare med samma klass, samma tvåhandsyxa och lika stor vapenvana utveckla olika stridsstilar beroende på vad de har varit med om. Prova att låta spelare upptäcka de flesta nya tekniker under äventyr. Använd samma viktade urval som för NPC:er och låt spelarens erfarenheter påverka vilka tekniker som blir vanligare.

| Hur lär man sig tekniken? | Förslag |
| --- | --- |
| Grunder | Vapentyp och vapenvana garanterar grundläggande anfall och försvar. |
| Avancerade tekniker | Lotta bland tekniker som spelaren uppfyller kraven för. Prova att ibland låta spelaren välja en av tre olika framlottade tekniker. |
| Specialtekniker | Låt en tränare, ett uppdrag eller en sällsynt handbok lära ut en bestämd teknik eller öppna nya möjligheter vid nästa dragning. |

#### Vad påverkar chansen att upptäcka en teknik?

Utgå från vapentyp, vapenvana, klass, underklass och ras. Ta bort tekniker som spelaren redan kan eller saknar förkunskaper för. Låt sedan både erfarenheter från strid och fynd under utforskning ändra vikterna bland de återstående teknikerna.

| Erfarenhet eller upptäckt | Tekniker som blir mer sannolika |
| --- | --- |
| Besegra gobliner i trånga tunnlar | Låga svep och hugg nedåt |
| Slåss mot jättar | Anfall mot benen och snabbt fotarbete |
| Möta riddare i tung rustning | Tekniker som bryter igenom rustning |
| Ofta blockera eller parera | Förstärkt gard vid blockering, ripost vid parering |
| Möta flera fiender samtidigt | Breda svep |
| Samordna anfall med medspelare | Tekniker som skapar eller utnyttjar öppningar |
| Överleva med mycket lite hälsa | Nödtekniker som kan vända en pressad situation |
| Se en fiende använda ett okänt grepp och besegra fienden | Greppet eller en närbesläktad teknik |
| Hitta en dold träningssal i en ruin och studera väggmålningarna | Tekniker från den stridsskola som tränade där |
| Hitta en handbok i en övergiven utpost | De yxtekniker som handboken beskriver |

**Exempel på en dragning.** Anta att *Low Sweep*, *High Slash* och *Hooking Strike* har vikten 10 var. Då har *Low Sweep* en chans på 10 av 30, ungefär 33 %. Efter flera strider mot gobliner höjs vikten för *Low Sweep* till 20. Chansen blir 20 av 40, alltså 50 %. Om spelaren dessutom hittar en handbok om låga svep höjs vikten till 30. Nu är chansen 30 av 50, alltså 60 %. Siffrorna gäller när en enda teknik lottas fram.

#### Två krigare inför samma expedition

Den första krigaren har mött riddare på öppna fält och lärt sig *High Slash*, *Overhead Strike*, *Executioner* och *Crushing Blow*. Den andra har utforskat goblintunnlar och lärt sig *Low Sweep*, *Leg Reaper*, *Hooking Strike* och *Rising Cleave*.

Inför nästa expedition väljer gruppen tekniker i *Combat Skills*. Den första krigaren kan byta ut ett högt svep som riskerar att gå över huvudet på en goblin mot ett hugg uppifrån. Den andra kan hålla flera små fiender på avstånd med låga svep. Om den första krigaren upptäcker *Low Sweep* under färden kan spelaren ändra sin uppsättning inför nästa strid.

I *Game Lab* kan vi jämföra samma karaktär med olika stridserfarenheter och fynd. Visa vilka tekniker som är möjliga, hur varje erfarenhet och fynd ändrar vikten och vad det ger för chans i procent. Jämför en direkt dragning med att få välja en av tre tekniker. Kontrollera att en spelare som saknar ett visst anfall fortfarande har ett användbart grundalternativ.

### Skickligare strid utan snabbare animationer

En nybörjare med tvåhandsyxa behöver kanske återhämta sig och förbereda nästa hugg. En mästare kan utnyttja rörelsen från **tungt hugg → hugg underifrån → hugg uppifrån**. Själva svingen tar lika lång tid. Skickligheten syns i hur slagen binds ihop.

Prova lägre uthållighetskostnad, smidigare greppbyten, finter före den punkt där slaget måste fullföljas och nya kontringar efter en lyckad parering. En träff kan öppna en kortare återhämtning. Vid en miss behöver karaktären få kontroll över vapnet igen. En blockering kan bryta kedjan och en parering kan lämna anfallaren öppen. På samma sätt kan bättre försvar ge fler val efter en lyckad undanmanöver eller parering utan att automatiskt förlänga osårbarheten eller pareringsfönstret.

### Terräng och lutning

Vi vill att valet av stridsplats ska spela roll. En lätt utrustad *Rogue* kan försöka locka ut en tungt rustad riddare på lerig mark. Riddaren kan i sin tur hålla sig på stenvägen och tvinga motståndaren att anfalla i uppförsbacke.

**Låt spelaren kunna gå försiktigt över isen.** Risken att halka uppstår när karaktären till exempel bromsar tvärt, vänder 180° i full sprint eller tar emot en kraftig stöt. Då kan spelaren lära sig var gränsen går och utnyttja samma regler mot en fiende.

#### Underlag i Game Data

Ge varje underlag en återanvändbar definition. **Grepp** avgör hur lätt det är att accelerera, bromsa och svänga. **Rörelsemotstånd** avgör hur mycket arbete varje steg kräver. **Stabilitet** påverkar hur lätt karaktären tappar balansen vid en knuff eller träff. **Ljud** påverkar hur lätt andra hör stegen. På is kan det vara lätt att fortsätta framåt men svårt att stanna. I djup snö kan varje steg vara ansträngande trots att foten får fäste.

| Underlag | Grepp | Rörelsemotstånd | Stabilitet | Ljud |
| --- | --- | --- | --- | --- |
| Torrt stengolv | Bra | Inget | Hög | Högt |
| Jordväg | Bra | Lågt | Hög | Lågt |
| Gräs | Bra | Lågt | Hög | Lågt |
| Skogsmark | Bra | Måttligt | Medel | Måttligt |
| Löst grus | Dåligt | Måttligt | Låg | Högt |
| Lera | Dåligt | Högt | Låg | Måttligt |
| Sand | Måttligt | Högt | Medel | Lågt |
| Djup snö | Måttligt | Mycket högt | Låg | Lågt |
| Is | Mycket dåligt | Lågt | Mycket låg | Lågt |
| Grunt vatten | Måttligt | Högt | Medel | Högt |

Låt väder, årstider och magi ändra ytans skick. Regn kan göra stenen hal och förvandla jordvägen till lera. En frostbesvärjelse kan frysa grunt vatten och eld kan smälta isen igen. En sumpvarelse kan röra sig obehindrat genom leran där spelarna sjunker ner.

#### Uppför, nedför och på tvären

Beräkna lutningen separat från underlaget. Jämför rörelseriktningen med backens fallriktning så att samma grässlänt kan ge tre olika rörelseproblem.

- **Uppför** tar det längre tid att få upp farten. Toppfarten sjunker, sprint kostar mer uthållighet och det blir svårare att knuffa en motståndare uppför backen.
- **Nedför** kan en rusning ge mer kraft åt en tackling. Bromssträckan och svängradien ökar. Den som missar kan springa förbi målet och den som blir knuffad utför kan hamna längre bort.
- **På tvären** kan ett snabbt sidbyte eller en träff från sidan göra det svårare att få tillbaka fotfästet.

| Lutning att prova | Möjlig följd |
| --- | --- |
| 0–10° | Vanlig förflyttning |
| 10–20° | Små skillnader i fart och ansträngning |
| 20–30° | Tydligare påverkan på rörelse och uthållighet |
| 30–40° | Begränsad sprint och sämre stabilitet |
| 40–50° | Ta hjälp av händerna uppför eller glid kontrollerat nedför |
| Över 50° | Kräver klättring eller är oframkomligt |

Vinklarna är utgångspunkter för speltest. Låt påverkan förändras gradvis så att små ojämnheter inte ger ryck i rörelsen. Prova också hur höjdskillnader påverkar vapnets faktiska bana. Ett hugg uppifrån kan nå bra från höjden medan ett vågrätt svep kan gå över huvudet på den som står längre ner. Börja utan en generell skadebonus för höjdskillnad.

#### Utrustning, fotfäste och strukturskada

Jämför lätt och tung packning i samma leriga fält. Hur mycket extra kraft går åt när riddaren startar, byter riktning eller reser sig efter ett fall? Prova dubbar för bättre grepp på is, snöskor för lägre motstånd i djup snö, klätterkängor för bättre fäste uppför och mjuka läderstövlar för tystare steg. Förtrollade stövlar kan lindra flera terrängeffekter.

Ge riddaren **70 % strukturskada** och upprepa samma sköldstöt. Riddaren kanske vacklar på plan sten, snubblar i lera och faller på löst grus. På is kan riddaren glida bakåt. Vid kanten av en brant backe kan stöten leda till ett fall utför. Underlaget påverkar möjligheten att återfå balansen. Att stå på dåligt underlag ger i sig inget kvarstående trauma. Ett faktiskt fall eller en kollision kan däremot orsaka skada.

#### Terrängprov i Game Lab

Öppna *Environment* i *Playtest → Movement* och bygg en justerbar ramp. Byt underlag, ytans skick, lutning och färdriktning under testet. Spara till exempel vått gräs, 25° uppför, 35 kg last, rustningens begränsningar påslagna, 40 % strukturskada och full uthållighet. Visa rörelseriktningen och markens normal med pilar, markera bromssträckan på marken och visa hur grepp, stabilitet och uthållighet förändras.

| Upprepa från samma startläge | Vad jämför vi? |
| --- | --- |
| Sprinta uppför och bromsa på vägen ner | Tid till full fart, förbrukad uthållighet och bromssträcka vid samma ingångsfart. |
| Gå försiktigt på is och vänd sedan tvärt i sprint | Går det att undvika att halka genom att sakta ner före svängen? Prova med och utan dubbar. |
| Gå i sidled tvärs över backen och blockera ett tungt slag | Hur påverkar lutningen fotfästet när samma slag träffar från olika håll? |
| Gör en undanmanöver i lera med 10 och 45 kg last | Jämför sträcka, kostnad och tid till nästa handling. Behåll samma rustning. |
| Gör en tackling i nedförsbacke, upprepa med en miss och prova sedan ett svep | Hur långt fortsätter angriparen? Följer träffen vapnets synliga bana trots höjdskillnaden? |
| Upprepa sköldstöten mot riddaren på olika underlag | Behåll samma skada, utrustning och slagkraft. Jämför reaktion, förflyttning och eventuella skador från själva fallet. |

### Sprint, hopp och landning

Två spelare ska kunna springa tillsammans längs en väg utan att ständigt vänta på att uthålligheten fylls på. **Prova fri sprint på vanlig mark utanför strid.** Djup snö, branta backar eller för tung packning kan göra att även en resa kostar kraft. Låt stridsflaggan avgöra när fri sprint blir tillgänglig igen så att spelaren inte kan släppa mållåsningen för att få en gratis flykt.

| Egenskap | Sprint under utforskning | Rusch i strid |
| --- | --- | --- |
| Start och toppfart | Bygg upp farten gradvis till en högre toppfart | Snabbare första steg, något lägre toppfart |
| Svängar | Större svängradie i full fart | Snävare svängar för att byta position |
| Uthållighet | Gratis på lätt underlag med rimlig last | Kostnad per sekund |
| Vapen | Sänkt under löpning, kan övergå i ett löpande anfall | Redo för anfall eller tackling |

Skift + W ger full sprint. Prova något lägre fart snett framåt. Åt sidan kan en inlärd teknik ge en kort rusning. Bakåt kan spelaren ta ett snabbt steg för att komma ur räckhåll. För att fly i full fart måste man vända sig om och blotta ryggen.

#### Vad händer med farten när spelaren gör något annat?

| Från sprint till … | Rörelse att prova |
| --- | --- |
| Stopp eller helomvändning | Bromsa, sätt ner foten och vänd. Visa var foten får fäste. |
| Anfall eller sköldstöt | Använd en särskild löpande attack eller tackling. Låt ansats och rörelsemängd påverka stöten. |
| Hopp eller undanmanöver | Ta med fart in i ett längre hopp, en framåtrullning eller ett steg åt sidan. |
| Blockering | Sätt ner fötterna och ta upp farten innan garden är stadig. |
| Kollision | Prova om någon snubblar eller knuffas undan beroende på fart, massa och riktning. |

En tung riddare som rusar utför en backe kan få mycket kraft i en sköldstöt. Om motståndaren kliver åt sidan måste riddaren fortfarande bromsa. Ge löpande attacker egna animationer och egenskaper i *Game Data*.

#### Hoppknapp och små hinder

**Behåll en egen knapp för avsiktliga hopp och låt karaktären ta sig över små hinder under vanlig förflyttning.** Prova att kliva över en låg stock, häva sig upp på en låg mur och ta sig över ett staket med stöd av händerna. Testa vad som händer om spelaren går längs staketet eller stannar vid en avsats. Närhet till ett hinder ska i sig aldrig tvinga fram ett språng över kanten.

Använd samma grundrörelse för hopp från stillastående, gång, löpning och sprint. Från stillastående kommer spelaren över ett lågt hinder. Med ansats går det att ta sig över ett dike. Riktade hopp kan ge en liten förflyttning i sidled. Låt farten vid avstampet avgöra större delen av hoppbanan och ge spelaren begränsad möjlighet att rätta riktningen i luften.

| Exempel att jämföra | Lätt utrustning | Tung utrustning |
| --- | ---: | ---: |
| Hopphöjd från stillastående | 0,8 m | 0,55 m |
| Längd med sprintansats | 3,5 m | 2,7 m |
| Uthållighet per hopp | 10 | 18 |
| Tid från landning till nästa handling | 0,15 s | 0,35 s |

Prova hur styrka, smidighet, last och rustningens rörelsefrihet påverkar avstamp och landning. Kontrollera i co-op att båda kan ta sig vidare längs nödvändiga vägar även om bara den lätt utrustade spelaren klarar genvägen över diket.

#### Landningar och fall

Utgå från hastigheten nedåt vid markkontakten. Väg också in farten framåt, underlaget, lasten, kvarvarande uthållighet, strukturskada och inlärd fallteknik. Mjuk mark kan dämpa själva stöten men göra det svårare att återfå fotfästet.

| Landning | Möjlig följd |
| --- | --- |
| Litet steg ner eller kort hopp | Fortsätt gå eller ta emot med en lätt landning. |
| Måttligt fall | Böj knäna och hämta balansen en kort stund. |
| Tung landning | Förlora uthållighet och få tillfällig obalans. |
| Farligt fall | Ta hälsoskada, få kvarstående trauma och riskera att slås omkull. |
| Extremt fall | Svår skada eller död. |

#### Hopp i strid och tekniker att lära sig

Låt vapnets bana och kroppens läge avgöra om en attack träffar. Ett hopp kan föra benen över ett lågt svep medan ett hugg i brösthöjd fortfarande kan träffa. Prova utan automatisk osårbarhet, med begränsat försvar i luften och en kort återhämtning efter landningen. Uthållighetskostnaden och tiden på marken mellan hoppen ska göra valet av tidpunkt viktigt.

Prova ett nedåtgående hugg med tvåhandsyxa, ett krossande slag med stridshammare, en stöt nedåt med spjut, ett språnganfall med två dolkar, en hoppande sköldstöt och ett hugg uppifrån med tvåhandssvärd. En träff kan ge stor strukturskada. En miss ger motståndaren en öppning när angriparen landar.

- **Kontrollerad landning** minskar obalansen. **Fallteknik** kan omvandla en tung landning till en rullning. **Återhämtningsrullning** låter spelaren väja direkt efter vissa landningar.
- **Längdhopp** ger längre språng med ansats. **Akrobatik** låser upp avancerade tekniker i luften när utrustningen tillåter dem.
- **Explosiv start** ger snabbare acceleration. **Forcerad marsch** minskar kostnaden när terräng eller packning gör sprint ansträngande. **Rustad anstormning** gör det lättare att hålla balansen under en tackling.

#### Sprint- och hopprov i Game Lab

Välj *Playtest → Movement → Sprinting & Jumping* och bygg en bana i *Environment* med justerbara hinder, diken, plattformar, sluttningar och fallhöjder. Rita ut den beräknade hoppbanan och landningspunkten före avstamp. Visa sedan den faktiska banan, första markkontakten och när spelaren kan agera igen. Spara startläget och växla mellan egen styrning och uppspelning i slow motion eller bildruta för bildruta.

| Reglage | Exempel på startvärden |
| --- | --- |
| Sprint | Toppfart 7 m/s, accelerationstid 0,6 s, inbromsningstid 0,4 s, minsta svängradie 1,5 m och 8 uthållighet/s när kostnaden är aktiv |
| Hopp | Höjd 0,8 m, behåll 95 % av farten framåt, 15 % styrning i luften, kostnad 12 och återhämtning 0,25 s |

Slå av och på vikt, rustningsbegränsningar, terräng, strukturskada, fallskada och landningstekniker var för sig. Visa standardvärden, förklaringar och återställning per reglage. Ändra en sak i taget.

| Upprepa försöket | Vad jämför vi? |
| --- | --- |
| Spring längs vägen, genom snö och uppför en backe. Upprepa i strid. | När börjar uthålligheten minska? Kan två spelare hålla ihop på vägen? |
| Bromsa, vänd, höj garden och prova en tackling både med träff och miss. | Markera stoppsträckan, när garden håller och hur långt riddaren fortsätter förbi målet. |
| Närma dig en stock, en mur och ett staket rakt framifrån och snett från sidan. | När fungerar automatisk passage? Går det att stanna, passera längs hindret och välja ett eget hopp? |
| Öka bredden på ett dike och variera ansats och last. | Jämför förutsagd och faktisk landning, styrning i luften och vilka vägar båda spelarna klarar. |
| Släpp samma karaktär från olika höjder på sten och mjuk mark. Upprepa med fallteknik. | Logga fart vid nedslaget, uthållighet, obalans, trauma, hälsoskada och tid till nästa handling. |
| Hoppa över ett lågt svep och upprepa mot ett hugg i brösthöjd. Låt sedan spelaren själv göra ett hoppanfall. | Granska vapnets träffbana bildruta för bildruta. Hinner motståndaren kontra efter en miss? |

### Alternativa sätt att förflytta sig

**Låt alla vanliga spelarkaraktärer försöka simma, klättra och ta sig över låga hinder.** Träning, kroppens förutsättningar, utrustning och underlag avgör hur långt de kommer och hur mycket det kostar. Ge tydliga tecken på risk innan det är för sent att vända. Avancerade tekniker kan kräva en inlärd förmåga, ett föremål eller hjälp av en medspelare.

| Grupp | Exempel att utforska |
| --- | --- |
| Förflyttning i terrängen | Ta stöd med händerna över ett staket, häva sig upp på en mur, hänga från en avsats, klättra, simma, dyka, krypa, glida under ett hinder och balansera på en stock eller ett rep. |
| Rörelse i strid | Kort rusning, tackling med ansats, språng mot ett mål, glidning under ett hugg, bakåtsteg, utfall, sköldrusning och hugg under reträtt. |
| Särskilda förmågor | *Blink*, skuggsteg, sväva, flyga, glidflyga, gå på vatten, springa eller klättra på väggar, gräva sig fram och passera genom föremål. |
| Hjälpmedel och färdmedel | Stege, rep, änterhake, riddjur och fordon. |

Börja med låga hinder, avsatser, klättring och simning. Prova sedan krypande, hängande, glidning och balans. Bygg vidare med rusningar och språng, samarbete och på sikt riddjur, förvandlingar och magiska färdsätt. Rörelser i strid kan ha egna animationer, kostnader och regler för avbrott. Frågan om nya utrustningskrav för anfall och försvar ligger kvar i [den separata framtidsdiskussionen](#framtida-diskussion-om-rörelsekrav-för-stridsfärdigheter).

**Exempel på en axeltackling.** Prova 8 m räckvidd, 9 m/s toppfart efter 0,6 s, 35°/s vridning, 30 i uthållighetskostnad, 65 i avbrottsmotstånd, 35 i strukturskada och 0,8 s återhämtning vid miss. Jämför en rusning nedför i plåt mot en sköldbärare som tar spjärn med en miss där angriparen fortsätter in i en stenmur. Använd samma regler för fart, vikt, grepp och följdkollisioner som vid andra knuffar.

#### Olika vägar genom samma ruin

En *Rogue* klättrar uppför borgmuren med hjälp av utskjutande stenar. En *Warrior* kan slå sönder en skadad träport. En *Mage* kan teleportera sig till en synlig plattform. Från muren kan någon sänka ner ett rep så att en tungt rustad följeslagare också kommer upp.

Låt två spelare ge varandra fotstöd, använda en höjd sköld som avstamp, fånga en kamrat som tappar taget eller dra upp någon som hänger i en avsats. Ett rep kan säkra den som klättrar. Prova också att bära en medvetslös kamrat, släpa en skadad spelare ur fara och hjälpa någon som håller på att sjunka.

#### Vad kan karaktären göra?

Skilj på **förmåga** (vilka rörelser som finns), **färdighet** (hur skicklig karaktären är) och **modifierare** (vad som hjälper eller hindrar just nu). Använd samma definitioner för spelare och NPC:er. En fisk kan simma och andas under vatten. Ett skelett kan sakna simförmåga men gå på botten utan att behöva syre. En jättespindel kan klättra på en lodrät vägg. En NPC som riskerar att drunkna kan söka en bro där ett vattenlevande rovdjur väljer floden.

Grundförmågor, ras, klass, inlärda tekniker, egenskaper, utrustning, tillfälliga effekter, förvandlingar och omgivningen kan ge tillgång till samma rörelse. En stege gör en vägg tillgänglig. Klätterklor kan ge en annan väg upp. En förvandling till varg kan ge simförmåga men göra stegen oanvändbar.

- **Ge, begränsa eller göra ett särskilt undantag.** En förbannelse kan förbjuda hopp. En amulett kan häva just en magisk begränsning av simning utan att häva förlamning. Vanlig plåt bidrar med sina mätbara egenskaper.
- **Ändra en gräns.** En van simmare kan bära mer innan simningen blir ansträngande. Starka ben kan hjälpa vid hopp. Rustningsvana kan minska en del av rörelsehindret medan föremålens vikt består.
- **Vindens stövlar.** Prova ett extra hopp i luften, bättre luftkontroll, en kort rusning i luften och minskad fallskada. När stövlarna tas av försvinner deras bidrag. Undersök vad som händer mitt i ett hopp och om samma förmåga fortfarande finns från en annan källa.

### Utrustningens sammanlagda påverkan och gränser per rörelse

Räkna varje föremåls vikt en gång. Dela den sammanlagda vikten med bärförmågan för att få belastningen i procent. Låt passform och konstruktion bidra separat till hur fritt armar, ben och bål kan röra sig. Ett tungt föremål i ryggsäcken och lika tunga benskydd kan göra olika saker svåra.

Följande är en mer detaljerad modell att jämföra med ett gemensamt värde för rörelsefrihet. Utgå från 100 i varje kroppsdel, dra av summan av begränsningarna och håll resultatet inom 0–100. Alla siffror i förslaget är provvärden.

| Del | Vikt | Begränsning för armar | Ben | Bål |
| --- | ---: | ---: | ---: | ---: |
| Plåthjälm | 3 kg | 2 | 0 | 0 |
| Bröstplåt | 15 kg | 20 | 0 | 25 |
| Plåthandskar | 4 kg | 10 | 0 | 0 |
| Benskydd | 9 kg | 0 | 25 | 5 |
| Plåtstövlar | 4 kg | 0 | 10 | 0 |
| **Hel plåtrustning** | **35 kg** | **32** | **35** | **30** |

**Blanda plåt och tyg.** Med bröstplåt och 5 kg tyg utan rörelsebegränsning får vi 80 i armrörlighet, 100 i ben och 75 i bål. Med hel plåt får vi 68, 65 och 70. Vid 50 kg bärförmåga blir belastningen 40 % respektive 70 %. Lägg sedan 15 kg i packningen på den första karaktären. Nu väger båda lika mycket och vi kan se vad passformen gör.

**Samma 35 kg på två karaktärer.** En magiker med 40 kg bärförmåga använder 87,5 % och en krigare med 80 kg använder 43,75 %. Prova först med samma träning. Jämför sedan magikerns simkunnighet 20 och rustningsvana 10 med krigarens 60 respektive 80. Visa vad som ändras av styrka, träning och utrustning var för sig.

#### När börjar det bli svårt och vad händer när det inte går?

Ge varje rörelse två gränser per relevant egenskap. Vid den första börjar en gradvis försämring. Vid den andra kan karaktären inte längre utföra rörelsen som vanligt. För belastning blir det svårare när värdet stiger. För rörlighet blir det svårare när värdet sjunker. Visa aktuell nivå och båda gränserna på samma skala. Låt oss välja vilka följder som gäller för varje rörelse.

| Rörelse | Börjar bli svårt vid | Yttersta gräns i provet | Möjlig följd |
| --- | --- | --- | --- |
| Simning | 30 % belastning | 90 % belastning | Börjar sjunka trots försök att simma vid ytan. |
| Klättring | Minskande grepp eller hög belastning | Greppet räcker inte längre | Glider eller tappar taget om inget säkrar klättraren. |
| Sprint | Belastningen hämmar steget | Sprinten kan inte hållas | Övergår till löpning. |
| Hopp och hinder | Lägre avstamp | Når inte kanten | Kortare hopp eller misslyckat försök att ta sig över. |
| Flygning | Svårare att vinna höjd | Kan inte hålla höjden | Förlorar höjd. |

Prova olika gränser för samma utrustning. I ett enkelt jämförelseprov kan sprint kräva minst 50 i benrörlighet, hopp 60 och en akrobatisk förflyttning 85. Med hel plåt och 65 i benrörlighet klarar karaktären då de två första kraven. Låt varje rörelse bara läsa de värden den behöver. Visa vilket krav som avgjorde utfallet och vilka föremål som bidrog.

### Simning, dykning och tung utrustning

Låt spelaren gå ut i djupt vatten även när utrustningen gör simning riskabel. Skilj på att **flyta utan ansträngning**, **simma i en riktning** och **orka hålla sig vid ytan**. En ovan simmare kan flyta men ha svårt att nå stranden. En skicklig simmare i tung rustning kan behöva använda nästan all kraft för att ta sig uppåt.

Flytkraft avgör om kroppen stiger eller sjunker i vila. Vattenmotstånd påverkar farten, simteknik och rörlighet påverkar hur mycket arbete varje simtag kräver och dykförmåga påverkar kontrollen i höjdled. Håll kvarvarande syre skilt från uthålligheten.

| Exempel att prova var för sig | Ändring av flytkraft | Simeffektivitet | Vattenmotstånd |
| --- | ---: | ---: | ---: |
| Tygkläder | 0 | 100 % | 5 % |
| Läder | −5 | 90 % | 15 % |
| Ringbrynja | −25 | 65 % | 25 % |
| Plåtrustning | −50 | 35 % | 40 % |
| Tung ryggsäck | −15 | 75 % | 35 % |
| Förtrollade simstövlar | +20 | 120 % | 0 % |

Värden för hela uppsättningar är jämförelsefall. När vi använder enskilda delar summerar vi deras bidrag utan att lägga på hela rustningens värden en gång till. Prova en förtrollad bröstplåt med samma vikt och skydd som vanligt men neutral flytkraft.

#### Exempel på gränser för simning

| Egenskap | Försämring börjar vid | Gräns för att hålla sig vid ytan i provet |
| --- | ---: | ---: |
| Belastning | 30 % | 90 % |
| Armrörlighet | 85 | 40 |
| Benrörlighet | 75 | 30 |
| Bålrörlighet | 65 | 25 |

Prova först enbart belastning. Upp till 30 % simmar karaktären normalt. Mellan 30 och 50 % ökar ansträngningen. Mellan 50 och 70 % sjunker även farten. Från 70 % går allt mer kraft åt till att hålla sig uppe. Vid 90 % börjar karaktären sjunka i det här försöket. Slå sedan på rörlighet, flytkraft, träning, skador och utmattning en i taget. Låt spelaren försöka ta sig uppåt, släppa last eller söka botten.

**Gå på botten.** En riddare kan avsiktligt sjunka för att gå genom en grund flod. Prova hur vikt och fotfäste påverkar motståndet mot strömmen. Jämför begränsad rörelse under vatten med simning och utforska en dränkt ruin med en dryck som låter riddaren andas under vatten. När luften tar slut börjar följderna av syrebrist. Visa i god tid att luften håller på att ta slut.

**Släppa utrustning i en nödsituation.** Prova 0,3 s för ett vapen, 0,8 s för en sköld, 1 s för en ryggsäck, 2 s för en hjälm och 8 s för en bröstplåt. Räkna om belastning, flytkraft och rörlighet när föremålet lossnar. Jämför vanliga remmar, snabbspännen och hjälp från en kamrat. Hinner riddaren nå ytan genom att bara släppa ryggsäcken?

**Valfri idé att diskutera senare.** Väta kan vara en separat effekt som går att stänga av. Tyg, läder och stoppning under plåt kan ta upp vatten, våta stövlar kan påverka greppet och blöta kläder kan öka värmeförlusten i kyla. Prova vattentät utrustning och torkning vid en eld. Utvärdera om det ger intressanta beslut eller mest extra arbete.

### Klättring, grepp och utmattning

Låt spelaren försöka klättra där det finns något att fatta tag i. **Greppstyrka** avgör om händerna håller kvar kroppen. **Dragstyrka** avgör om karaktären kan lyfta sig och lasten. Rörlighet och räckvidd avgör vilka grepp som går att nå. Balans, fotstöd, teknik och klättervana påverkar hur mycket uthållighet som går åt.

| Yta | Vad vill vi prova? |
| --- | --- |
| Stege och repstege | En stadig stege är enklast. En rörlig repstege kräver mer balans. |
| Knutet rep, träd och grov stenmur | Växla mellan grepp och fotstöd. Jämför hur en repstege eller ett extra rep hjälper. |
| Naturlig klippa | Glesa grepp kräver räckvidd och teknik. Väta försämrar greppet. |
| Isvägg | Prova klätterutrustning eller en särskild förmåga. |
| Slät lodrät vägg | En karaktär utan fäste behöver en annan väg eller en förmåga som väggklättring. |

#### Samma borgmur med olika utrustning

| Egenskap | Lätt utrustad *Rogue* | Rustad *Warrior* |
| --- | ---: | ---: |
| Kroppsvikt | 70 kg | 90 kg |
| Utrustning | 12 kg | 45 kg |
| Rörlighet | 95 av 100 | 55 av 100 |
| Klätterfart | 1,5 m/s | 0,7 m/s |
| Uthållighet per sekund | 6 | 18 |
| Uthållighet vid start | 100 | 120 |
| Sträcka tills uthålligheten når noll | 25 m | Cirka 4,7 m |

Räkneexemplet antar jämn fart utan vila. På en fem meter hög mur kan krigaren behöva ta de sista stegen utmattad. Prova ett fotstöd fyra meter upp, ett rep från en kamrat, lättare packning eller bättre teknik.

**Noll uthållighet innebär ingen automatisk fallhändelse.** Låt rörelsen bli långsammare och visa tröttheten i grepp och hållning. Vid negativ uthållighet blir det allt svårare att hålla kvar greppet. Vid maximal utmattning tappar en osäkrad klättrare taget. Ett säkringsrep kan fånga upp fallet. Låt oss vila på en lämplig avsats, hänga kvar en stund, klättra ned, försöka häva oss upp en sista gång eller ta emot en hjälpande hand. Prova hur strukturskada, en skadad arm och svagare frånskjut med ett skadat ben påverkar samma klättring.

### Simning, klättring och andra rörelseförmågor i Game Lab

| Var arbetar vi? | Vad kan vi göra? |
| --- | --- |
| *Game Data → Movement Abilities* | Skapa en förmåga, ange hur man får den och lägg till relevanta krav med *Add requirement*. Välj gränser, följder, fart, sträcka, acceleration, rörelsemängd, kostnader, återhämtning, laddningar, kollisioner, avbrott och råd till AI:n. Länka animationer och tillåtna övergångar. |
| *Game Data → Movement Rules → Swimming / Climbing* | Ändra grundregler och hur mycket vikt, rörlighet, styrka, grepp, flytkraft och träning påverkar. Prova att stänga av en påverkan helt. Låt en enskild förmåga ärva eller ändra sina värden. |
| *Characters → Capabilities* | Visa tillgängliga rörelser, vem eller vad som ger dem, färdighetsnivå, utrustningens bidrag och varför en rörelse är svår eller omöjlig. Öppna föremålet direkt eller prova tillfälligt utan dess påverkan. |
| *Movement → Animations / Transitions* | Granska händer, fötter, grepp och byten mellan gång, simning och bottenkontakt eller mellan hängande och upphävning. |
| *Playtest → Movement* | Prova med spelets styrning. Bygg banan i *Environment*, jämför varianter i *Comparison Mode* och upprepa samarbetsprov med *Network*. |

Visa till exempel **Simning · kämpar för att hålla sig uppe**. Öppna raden för att se var på skalan belastningen ligger, vad bröstplåten och ryggsäcken bidrar med och när nästa gräns nås. Förklara vad varje reglage gör. ”Höj gränsen för att kunna bära mer innan simningen blir ansträngande.” Behåll standardvärde, återställning per fält, *Extend*, *Full screen*, *Save* och *Cancel*.

För simning kan vi börja med 2,5 m/s som högsta sjunkfart, 45 s luft och 5 i grundkostnad per sekund. Låt oss styra sjunkning, gång på botten och möjligheten att släppa utrustning. För klättring kan vi prova vila, negativ uthållighet, att släppa packningen i en nödsituation och hjälp från en medspelare. Spara försöken som profiler utan att ändra spelets grundvärden.

#### Hur krävande ska det vara?

| Inställning | Forgiving | Balanced | Realistic |
| --- | --- | --- | --- |
| Viktens inverkan | 25 % | 65 % | 100 % |
| Rustningens rörelsebegränsning | 25 % | 75 % | 100 % |
| Simning i hel plåt | Långsammare | Kräver stor ansträngning | Stor risk att sjunka |
| Klättring i hel plåt | Dyrare i uthållighet | Betydligt svårare | Mycket krävande |
| Utmattning | Lägre fart | Risk att misslyckas | Svåra följder |
| Ta av utrustning | Snabbt | Måttlig tid | Långsamt |
| Syreförbrukning | Låg | Måttlig | Hög |

Profilerna är för speltest. Prova också samma bröstplåt med tre olika regler i labbet. Jämför ett uttryckligt simförbud, en gradvis påverkan från vikt, rörlighet och flytkraft samt en liten fartminskning. Börja med den gradvisa modellen. Om vatten mest blir ett hinder för gruppen ska vi kunna mildra följderna direkt i labbet.

#### Bygg två provbanor i Environment

- **Vatten.** Ändra djup, bredd, strömmens styrka och riktning, vågor, temperatur och lutningen på båda stränderna. Placera hinder och plattformar under ytan. Följ fart, djup, flytkraft, luft, uthållighet och tid till stranden.
- **Klättervägg.** Ändra höjd, lutning, material, väta, halka, avstånd mellan grepp och fallhöjd. Placera ut viloplatser, avsatser, rep och stegar. Markera nåbara grepp, händer och fötter som bär vikt, återstående ork, var greppet släppte och varför.

#### Jämför samma försök

Spara startläge och inmatning. Spela upp två varianter sida vid sida och behåll en som referens inför nästa jämförelse. Följande räkneexempel visar tänkbara resultat för 10 m stilla vatten med 100 i uthållighet. I det andra försöket antas riddaren sjunka innan den når stranden. Mät i spelet när det faktiskt händer.

| Mätvärde | Utan rustning | Hel plåt | Förtrollad plåt |
| --- | ---: | ---: | ---: |
| Simfart | 2,0 m/s | 0,5 m/s | 1,4 m/s |
| Uthållighet per sekund | 5 | 22 | 9 |
| Sjunkfart i vila | 0 m/s | 1,5 m/s | 0 m/s |
| Tid till andra stranden | 5 s | Når inte fram | Cirka 7,1 s |

| Upprepa försöket med en ändring | Vad vill vi veta? |
| --- | --- |
| Byt från bröstplåt och tyg till hel plåt. Upprepa vid samma totalvikt. | Beror skillnaden på lasten, rörligheten eller flytkraften? Stäng av en påverkan i taget. |
| Ändra viktens inverkan från 100 till 50 %. Prova precis under, vid och över varje gräns. | Märks försämringen i tid? Kan vi göra överfarten roligare utan att ändra föremålen? |
| Släpp ryggsäcken mitt i strömmen eller låt en vän hjälpa till. | Kan simmaren återhämta sig? Ser båda samma föremål, rörelse och återstående luft? |
| Klättra på torr och sedan våt sten. Lägg till en viloplats eller ett säkringsrep. | Kan spelaren välja mellan att vila, vända och fortsätta? Fångar repet upp ett fall? |
| Prova borgmuren med olika klasser och låt en medspelare sänka ned ett rep. | Har varje grupp en fungerande väg vidare? Kan en NPC välja en väg som passar dess förmågor? |
| Ta av Vindens stövlar i luften och upprepa med en annan källa till samma förmåga. | Vilka möjligheter finns kvar under hoppet och efter landningen? |

### Smygande, rörelseljud och upptäckt

**Vi vill kunna smyga både upprätt och på huk.** I en folksamling kan spelaren följa någon genom att gå långsamt och se ut som vilken förbipasserande som helst. Att huka sig bakom samma person mitt på torget kan väcka misstankar hos en vakt. I skogen kan spelaren i stället huka sig bakom en låg sten, vänta på åskan och ta sig över en grusgång medan mullret döljer stegen.

- **Långsam gång** ger diskreta steg och en vanlig upprätt hållning.
- **Smygande på huk** ger ännu tystare steg och gör det lättare att hålla sig under ett lågt skydd.
- **Inlärda tekniker** kan förbättra fotisättningen, hålla lös utrustning stilla eller hjälpa spelaren att utnyttja skydd.

I prototypen väljer [fotstegen](player/footsteps.gd) ljud efter underlaget när foten sätts ner. [Fiendens avståndskontroll](enemies/detection.gd) har som standard tio meters räckvidd, som halveras när målet smyger. Nästa steg är att låta syn och hörsel ge NPC:n olika ledtrådar. Spelarens ljudvolym ska kunna ändras eller stängas av utan att påverka vad en NPC hör.

#### Vad kan en NPC uppfatta?

| Källa | Vad kan påverka upptäckten? |
| --- | --- |
| Syn | Synfält, avstånd, belysning, rörelse, hållning och skymmande föremål |
| Hörsel | Fotsteg, utrustning, underlag, handlingar, hinder och omgivningsljud |
| Tidigare iakttagelser | Upprepade ljud, misstänkt beteende, tidigare möten och en nyligen avslutad strid |

Börja med dessa tre. Senare kan en varelse följa blodvittring med hjälp av vinden eller en magiker upptäcka spår av en besvärjelse eller ett förtrollat föremål.

#### Hur långt hörs en handling?

Prova följande grundvärden i en tyst, öppen miljö med samma lyssnare. Låt fotsteg följa fotens markkontakt och ge andra handlingar egna ljudhändelser. En riddare kan få plåtarna att skramla när hen vrider överkroppen utan att ta ett enda steg.

| Rörelse | Höravstånd | Annan handling | Höravstånd |
| --- | ---: | --- | ---: |
| Stå helt stilla | 0 m | Dra ett vapen | 4 m |
| Smyga på huk | 2 m | Rulla | 8 m |
| Gå | 5 m | Landa efter ett hopp | 12 m |
| Jogga | 10 m | Landa tungt | 25 m |
| Sprinta | 20 m | Svinga ett vapen | 15 m |
| Gå långsamt upprätt | Prova mellan 2 och 5 m | Vapen slår mot varandra | 30 m |

**Utrustning.** Låt varje del ha ett eget ljudvärde. Tyg och mjuka läderstövlar kan vara nästan ljudlösa, läderrustning svagt hörbar och lös packning tydligt hörbar. Ringbrynja, plåt och tunga metallstövlar kan höras långt. Vaddering dämpar skrammel, god passform minskar ljud vid rörelse och skadade fästen kan öka det. Tysta sulor påverkar fotstegen. En förtrollning kan tysta utvalda ljudkällor och ändå låta en svärdsklinga höras vid träff.

**Underlag och omgivning.** Jämför samma steg på gräs, löst grus och i grunt vatten. Regn, åska, vattenfall, hård vind, ett slagsmål eller sorlet på ett värdshus kan maskera ljud. Prova även hur en vägg eller stängd dörr dämpar ljudet som når lyssnaren.

**Räkneexempel.** Vanlig gång hörs på 5 m. Grus lägger till 3 m och plåtrustningen 4 m. Smygvana drar av 2 m och kraftigt regn 4 m. Kvar blir 6 m. En plundrare på 5 m avstånd hör steget och blir misstänksam. En likadan plundrare på 7 m avstånd hör det inte. Visa varje bidrag i labbet så att vi kan prova andra beräkningar senare.

#### Från misstanke till strid

Ett ljud ger en plats att undersöka. Om spelaren flyttar sig tyst efteråt ska vakten gå till platsen där ljudet hördes. Prova att kasta en sten eller krossa en flaska för att dra bort vakten från en dörr medan en medspelare passerar.

| Tillstånd | Exempel på reaktion |
| --- | --- |
| Ovetande | Fortsätter patrullera eller arbeta. |
| Misstänksam | Stannar upp och vänder sig mot ljudet. |
| Undersöker | Går till den senast hörda platsen. |
| På sin vakt | Drar vapnet och söker aktivt efter ett hot. |
| I strid | Har identifierat ett hot och agerar mot det. |
| Söker efter målet | Söker vid den senast kända positionen och återgår så småningom till sin syssla om inga nya spår dyker upp. |

Låt tydliga synintryck och upprepade ljud ge olika reaktioner. Prova hur länge misstanken finns kvar och om en stridsvan vakt och en civil reagerar olika på samma händelse.

#### Smygprov i Game Lab

Under *Playtest → Movement → Stealth & Detection* vill vi kunna ändra en sak i taget och direkt se varför vakten reagerade. Låt varje vy öppna den delade definition som äger värdet. Visa källa, standardvärde, en förklaring och möjlighet att återställa.

| Var ändrar vi värdet? | Vad kan vi ställa in? |
| --- | --- |
| *Movement* och *Actions* | Grundljud för gångarter och handlingar samt när i rörelsen ljudet uppstår |
| *Game Data → Equipment* och *Terrain* | Ljud från enskilda föremål, rustningsdelar och underlag |
| *Game Data → Modifiers* | Bonusar från smygvana, egenskaper och effekter |
| *Characters → Perception* | Hörsel, synfält, synavstånd och känslighet för rörelse |
| *Characters → Behaviour* | När misstanken växer eller avtar, vad som utlöser en undersökning och hur länge sökandet pågår |
| *Environment* i *Playtest* | Tillfälliga villkor som regn, bakgrundsljud, belysning och hinder. Välj vakternas startpositioner i själva provet. |

Visa en växande ring vid ljudkällan, synfält, vaksamhet, senast kända position och platsen varje NPC är på väg att undersöka. Logga tid, ljudkälla, grundvärde, varje ändring, slutligt höravstånd, avstånd till lyssnaren och reaktionen i beteendemonitorn. Slå av och på utrustning, underlag, smygvana, bakgrundsljud och hinder var för sig. Spara startläget och upprepa med samma vaktrutt.

| Försök | Vad vill vi kunna avgöra? |
| --- | --- |
| Följ samma person upprätt och på huk på torget. Upprepa bakom en låg mur. | När hjälper den lägre hållningen och när drar den till sig blickar? |
| Placera två plundrare på 5 och 7 m utom synhåll. Gå över grus i plåt och växla mellan regn och uppehåll. | Stämmer reaktionerna med räkneexemplet? Blir resultatet detsamma när spelaren stänger av ljudet? |
| Gå över gräs, grus och vatten. Byt stövlar, stå sedan still och vrid överkroppen i plåt. | Kan vi skilja ljud från fotisättning, underlag och rustning i loggen? |
| Korsa en gång före, under och efter en åskknall. Upprepa med en stängd dörr. | När hör vakten stegen och hur mycket dämpar dörren? |
| Låt en spelare kasta en sten medan den andra smyger förbi. | Undersöker vakten nedslagsplatsen? Kan båda komma undan utan att vakten känner till deras nya positioner? |
| Låt vakten upptäcka spelaren och tappa sikten runt ett hörn. Prova sedan ett nytt ljud. | När övergår strid i sökande, vilket spår följer vakten och när återupptas patrullen? |

### Rörelseanimationer och övergångar

**Vi vill prova en hybridlösning för spelare och NPC:er.** Låt spelet beräkna gång, löpning, sidsteg och fotplacering utifrån hastighet, riktning och underlag. Använd särskilt utformade animationer för bland annat tvära vändningar, undanmanövrer, attacker och klättring. När rörelser möts behöver vi ta hänsyn till vilken fot som bär vikten, var vapnet befinner sig och hur mycket fart karaktären har kvar.

Börja med gemensamma rörelser. Vänta med individuella rörelsestilar för exempelvis riddaren, banditen och lönnmördaren. Vapnets ställning, last och karaktärens tillstånd ska fortfarande kunna synas. En utmattad krigare kan sänka axlarna och andas tungt. En skadad krigare kan skydda armen eller behöva ta ett extra steg för att återfå balansen.

#### Från en rörelse till nästa

| Övergång | Vad ska synas? |
| --- | --- |
| Stå still → gå → springa | Flytta tyngden till stödbenet, ta första steget och öka steglängden gradvis. |
| Sprint → stopp eller helomvändning | Luta kroppen bakåt, ta bromssteg och sätt ner en fot att vända kring. |
| Gå → smyga → sprinta | Sänk kroppen under pågående steg. Res kroppen och skjut ifrån vid ruschen. |
| Utforskning → strid | Anpassa fotställningen, höj vapnet och inta rätt gard för vapnet. |
| Sprint → anfall | Ta med farten in i anfallet. Prova starten med både vänster och höger fot i marken. |
| Anfall → förflyttning | Utgå från vapnets slutläge och ta nästa steg med den fria foten. |
| Landning → löpning | Ta emot stöten och fortsätt framåt utan att först återgå till viloställningen. |

Låt huvud och blick följa ett mål medan benen rör sig åt sidan. Överkropp, armar och händer kan dra vapnet under jogg eller hålla garden under reträtt. Bäckenet förmedlar viktförskjutningen till benen. Ett tungt hugg kan behöva styra hela kroppen under en del av rörelsen.

**Fotarbete.** Om vänster fot står stadigt när spelaren inleder ett hugg kan nästa steg tas med höger. Prova spegelvända starter där det passar vapengreppet. Låt stödfoten stå kvar tills vikten flyttats, anpassa foten efter marken och utlös stegljudet vid kontakten. Kontrollera att ett snabbt nytt kommando under inbromsningen får omedelbar respons utan att fötterna glider eller hoppar till en ny plats.

#### Granska animationer och övergångar i Game Lab

Under *Movement → Animations* väljer vi rörelse, riktning och ställning. För gång framåt under utforskning kan vi prova 0,95 m steglängd, 1,8 steg/s, 12 cm fotlyft, 35° armpendling, 12° vridning av överkroppen, 4 cm rörelse i sidled och 5° framåtlutning. Visa den resulterande farten och jämför med hur långt karaktären faktiskt förflyttar sig.

Under *Movement → Transitions* väljer vi två rörelser. Prova **sprint → tungt hugg** med vänster stödfot, 250 ms övergång och 75 % bibehållen fart. Testa också olika tider för överkropp och ben, exempelvis 150 respektive 300 ms. Låt oss växla mellan gemensam och separat övergångstid, låsa stödfoten och bevara vapnets läge vid bytet.

Jämför slutposen i första rörelsen med startposen i nästa som i *Combos*. Visa fotkontakter, glidsträcka, tyngdpunkt, rörelseriktning och vapnets bana. Spela upp i normal fart, i slow motion eller bildruta för bildruta. Upprepa med andra foten i marken och prova sedan själv med spelkameran. Mät tiden från knapptryckning till första synliga reaktion.

### Rörelse och rotation under anfall och försvar

Under *Actions → Movement & Rotation* vill vi redigera **varje handling och varje animationsfas för sig**. Öppnar vi järnyxans tunga hugg gäller ändringen just det hugget på järnyxan. Visa ärvda värden, var de kommer från och hur vi återställer dem. Låt oss prova ändringarna i utökad vy eller helskärm med förklaringar, *Save* och *Cancel*.

Alla siffror är startvärden för speltest. Skilj på tre bidrag till rörelsen.

- **Spelarens styrning.** Ange hur stor del av den vanliga farten framåt, bakåt och i sidled som finns kvar samt hur snabbt karaktären får vrida sig. Visa även m/s och grader/s. Vid 3,2 m/s framåt ger 50 % möjlighet att gå i 1,6 m/s. Kameran kan fortfarande följa musen fritt.
- **Handlingens egen rörelse.** Ett hugg kan ta ett steg även när spelaren släppt alla riktningstangenter. Prova 0,35 m framåt, 0,10 m i sidled och 15° kroppsvridning under uppladdningen. Vid 0 % spelarstyrning följer karaktären fortfarande hugget.
- **Fart från föregående rörelse.** Prova att behålla 30 % av ingångsfarten. Visa hur den påverkar den faktiska banan så att samma ansats inte räknas två gånger.

#### Tungt yxhugg

| Fas | Framåt | Bakåt | Sidled | Vridning |
| --- | ---: | ---: | ---: | ---: |
| Förberedelse | 100 % | 100 % | 100 % | 100 % |
| Uppladdning | 50 % | 25 % | 40 % | 60 % |
| Acceleration | 10 % | 0 % | 0 % | 20 % |
| Träff | 0 % | 0 % | 0 % | 5 % |
| Efterrörelse | 0 % | 0 % | 0 % | 10 % |
| Återhämtning | 75 % | 75 % | 75 % | 80 % |

Prova att återge kontrollen gradvis. Jämför med ett dolkstick där spelaren kan fortsätta ta sidsteg längre in i rörelsen. Låt procent och grader/s vara två sätt att visa samma vridgräns i fasen.

#### Blockering och parering

| Handling och fas | Framåt | Bakåt | Sidled | Vridning |
| --- | ---: | ---: | ---: | ---: |
| Höja garden | 80 % | 80 % | 80 % | 100 % |
| Hålla garden | 65 % | 80 % | 70 % | 90 % |
| Ta emot en träff | 0 % | 20 % | 0 % | 20 % |
| Återhämta sig efter träff | 40 % | 50 % | 40 % | 60 % |
| Sänka garden | 100 % | 100 % | 100 % | 100 % |
| Bruten gard | 0 % | 0 % | 0 % | 0 % |
| Förbereda parering | 80 % | 80 % | 80 % | 100 % |
| Aktiv parering | 20 % | 20 % | 20 % | 40 % |
| Lyckad parering | 60 % | 60 % | 60 % | 80 % |
| Misslyckad parering | 20 % | 20 % | 20 % | 30 % |
| Återhämtning efter parering | 80 % | 80 % | 80 % | 100 % |

En lyckad parering kan ge tid att byta position inför en kontring. Vid bruten gard kan slaget fortfarande föra försvararen bakåt trots att spelaren saknar kontroll över steget.

#### Undanmanöver

| Fas | Spelarstyrd förflyttning | Justering av riktning |
| --- | ---: | ---: |
| Förberedelse | 50 % | 100 % |
| Frånskjut | 0 % | 20 % |
| Själva undanmanövern | 0 % | 5 % |
| Landning | 0 % | 20 % |
| Återhämtning | 80 % | 80 % |

Låt varje teknik styra sin egen bana. Jämför hur mycket det går att styra om en rullning i fart och ett kort garderat sidsteg.

#### Rörlig gard och att ta spjärn

**Gör försvarets effektivitet under rörelse redigerbar.** Att kunna backa i 80 % av vanlig fart med höjd sköld säger inget om hur bra skölden tar emot nästa träff. Ge stillastående, framryckning, reträtt, sidsteg och en ställning med spjärn egna inställningar för uthållighetskostnad vid träff, tillfällig obalans, trauma och hur långt försvararen knuffas. Börja med samma skydd i alla riktningar och låt oss slå på varje skillnad för sig. Utgå från faktisk rörelse i förhållande till den inkommande stöten.

- **Rörlig gard.** Prova att en försvarare som följer med slaget bakåt får mindre strukturskada men ger upp mark. Den som går mot slaget kan ta emot en kraftigare stöt men komma närmare en kontring. Testa om skillnaden känns rimlig innan vi bestämmer värdena.
- **Ta spjärn.** Som möjlig inlärd teknik kan riddaren plantera fötterna inför en rusande fiende. Prova lägre uthållighetskostnad vid träff, mindre strukturskada och större motstånd mot knuffar. I gengäld står riddaren stilla och kan bara vrida sig långsamt, vilket öppnar för anfall från sidan.

Visa skyddsvinkeln framför kroppen som en båge. Prova en total vinkel på 45° med dolk, 70° med svärd, 80° med tvåhandsyxa, 90° med bucklare, 120° med sköld och 160° med tornsköld. Jämför vinkelgränsen med var vapnet faktiskt möter skölden eller försvararens vapen. Ett slag inom bågen kan fortfarande passera vid sidan av skyddet.

#### Försvarsprov i Game Lab

Visa tillåten rörelseyta, skyddsbåge, planerad förflyttning och faktisk bana medan vi drar i tidslinjen. Logga fas, ingångsfart, riktning, träffpunkt, förbrukad uthållighet, obalans, trauma och förflyttning efter stöten.

1. Upprepa samma tunga hugg utan riktningsknapp och sedan med rörelse framåt, bakåt och i sidled. Kontrollera vad som kommer från spelarens styrning och vad som hör till animationen.
2. Låt samma riddare ta emot samma slag på plan mark med höjd sköld. Stå stilla, gå framåt, backa, ta sidsteg och ta spjärn. Håll last, startuthållighet, strukturskada och slagets riktning lika. Jämför först med samma försvarsvärden och sedan med en ändring i taget.
3. Byt från bucklare till tornsköld. Flytta angriparen från rakt fram till strax innanför och utanför skyddsbågen. Hinner en försvarare som tagit spjärn vända sig? Upprepa på grus och i en backe.
4. Jämför lyckad parering, misslyckad parering och bruten gard. När kan spelaren ta ett eget steg, vrida sig och kontra igen? Granska samma ögonblick med fri kamera och mållåsning.
5. Spela upp en rullning och ett garderat sidsteg. Försök styra om under frånskjut, mitt i rörelsen och vid landning. Jämför slutpositionen och när styrningen återkommer.

### Rörelseprioritet och avbrott

En riddare sprintar nedför en backe, börjar ett tungt hugg och blir påsprungen av en fiende. För att avgöra vad som händer behöver vi först veta vilka handlingar som är tillåtna, sedan om stöten kan avbryta hugget och till sist vem som styr varje del av rörelsen. Samma regler gäller för spelare och AI.

#### Vem får styra rörelsen?

- **Frivilliga avbrott** följer fönstren i *Actions* och övergångarna i *Combos*. Vi kan gå från sprint till undanmanöver, avbryta en besvärjelse, byta från hugg till blockering eller fortsätta en kedja. En undanmanöver med hög prioritet måste ändå vänta tills fasen tillåter den.
- **Påtvingade avbrott** kommer från exempelvis en träff, en knuff, förlorad balans, bruten gard, bedövning eller en förmåga som drar målet till sig. En fiende kan stoppa ett hugg även efter att spelaren förlorat möjligheten att själv avbryta det.
- **Prioriteten** avgör vilken av de tillåtna rörelserna som får styra när flera vill göra samma sak samtidigt. Bedöm förflyttning, kroppsvridning, överkropp, ben, försvar och kamera var för sig. Alla siffror nedan är förslag för speltest.

| Prioritet | Kategori | Exempel |
| ---: | --- | --- |
| 0 | Passiv | Vila och automatiska korrigeringar av hållningen |
| 10 | Grundrörelse | Gång, sidsteg och smygande |
| 20 | Krävande rörelse | Sprint och hopp |
| 30 | Stridshandling | Anfall, besvärjelse och blockering |
| 40 | Snabbt försvar | Undanmanöver och parering |
| 50 | Mindre reaktion | Rycka till eller snubbla |
| 60 | Större reaktion | Vackla eller få garden bruten |
| 70 | Påtvingad förflyttning | Knuffas, dras eller kastas |
| 80 | Utslagen | Ligga omkull, vara fastfrusen eller bedövad |
| 100 | Fullständig kontroll | Död eller en förutbestämd sekvens |

En fastrotad karaktär kan stå kvar och ändå vända sig och anfalla. Med fastfrusna ben kan man hålla upp skölden men varken gå eller rulla. Tystnad kan hindra besvärjelser medan svärdshugg fungerar som vanligt. En knuff kan flytta en sköldbärare bakåt med bibehållen gard. Även vid bedövning kan spelaren se sig omkring.

#### Hybridmodell för avbrott vid träff

1. Kontrollera vilka reaktioner träffen kan orsaka, vad försvaret stoppade och om målet är immunt mot någon av effekterna. En färdighet kan till exempel skydda hugget mot avbrott medan en knuff fortfarande flyttar karaktären.
2. Jämför träffens **avbrottsstyrka** med målets **aktuella avbrottsmotstånd**. Överstiger styrkan motståndet avbryts handlingen säkert. Vid lika värden håller målet emot i grundprovet.
3. En svagare träff kan fortfarande ge hälsoskada och bygga upp strukturskada inför nästa träff. En frisk och utvilad karaktär som håller emot får fortsätta utan slumpmässigt avbrott.
4. Låt strukturskada gradvis sänka motståndet. Vid 100 % kan vi dessutom pröva en extra risk för avbrott när en tillåten träff annars hade varit för svag. Gör högst en sådan prövning per träff. Behåll de separata reglerna för egna misstag under ansträngning och för risken att förlora en redan skadad, oskyddad lem. Att mätaren fylls orsakar i sig varken avbrott eller fall.

| Strukturskada | 0 % | 25 % | 50 % | 75 % | 100 % |
| --- | ---: | ---: | ---: | ---: | ---: |
| Föreslagen minskning av motståndet | 0 % | 5 % | 15 % | 30 % | 50 % |

Skilj på motstånd mot **avbrott, att vackla, knuffar, omkullslagning, bedövning och att dras mot någon**. Låt grundegenskaper, ras, klass, utrustning, färdigheter, karaktärsdrag, tillfälliga effekter, animationsfas och fysisk kondition bidra till de värden de faktiskt påverkar.

**Dvärg med sköld.** Dvärgen står naturligt emot knuffar. Tung rustning gör det svårare att få dvärgen att vackla. En försvarsställning gör handlingen svårare att avbryta och att ta spjärn med skölden ger ytterligare skydd mot knuffar. Vid utmattning kan bonusen från ställningen minska. En anstormande jätte kan ändå slå omkull dvärgen.

#### Samma träff vid olika tidpunkter

Prova ett tungt hugg med järnyxan. Tabellen visar slutvärden före strukturskada. Svingens acceleration och träff har här samma värde.

| Fas | Avbrottsmotstånd | Vad händer vid avbrottsstyrka 40? |
| --- | ---: | --- |
| Förberedelse | 10 | Hugget avbryts. |
| Uppladdning | 30 | Hugget avbryts. |
| Sving | 80 | Hugget fortsätter. |
| Efterrörelse | 50 | Rörelsen fortsätter. |
| Återhämtning | 15 | Återhämtningen avbryts. |

En snabb attack med låg hälsoskada men hög avbrottsstyrka kan hinna stoppa yxan under uppladdningen. När svingen fått fart tar riddaren fortfarande skada av samma träff men fullföljer hugget. Prova även en rusande riddare i plåt och en *Rogue* som förbereder ett dolkkast.

**Samspel.** En spelare med stridshammare bygger upp 75 % strukturskada på riddaren. Svingens motstånd sjunker då från 80 till 56. Medspelaren kan nu avbryta svingen med ett snabbt svärdshugg med styrka 60. Låt en fientlig präst återställa balansen och se när gruppen behöver avbryta läkningen för att behålla öppningen.

#### Hur mycket av handlingen går förlorad?

Låt varje färdighet eller effekt ange möjliga följder. En träff kan passera utan synlig reaktion, ge ett kort ryck medan hugget fortsätter, fördröja rörelsen eller avbryta den helt. Den kan också få målet att vackla och kort förlora kontrollen, flyttas bakåt eller falla och behöva resa sig. Visa vilka följder som kan kombineras och när varje del av styrningen återkommer.

Om flera svaga fiender kan hålla en spelare försvarslös, prova tillfälligt högre motstånd efter ett avbrott, kortare upprepade bedövningar, en skyddad stund efter ett fall, särskilda försvar under obalans eller krav på allt starkare träffar i följd. Jämför skydden ett i taget med egna inställningar för spelare, gobliner och bossar.

#### Avbrottsprov i Game Lab

- **Game Data → Combat Rules → Interruptions** samlar prioritet, hur motstånd räknas ut, effekten av strukturskada och skydd mot upprepade avbrott. Visa gränsen för när slump kan spela in.
- **Actions → Interruptions** visar motstånd för varje fas på tidslinjen. Prova 10, 20, 60 och 10 i motstånd mot att vackla samt 0, 10, 25 och 0 mot knuffar under förberedelse, uppladdning, sving och återhämtning. Visa grundvärde, fasens bidrag, ärvda undantag och slutvärde. Behåll förklaringar, återställning per reglage, *Extend*, *Full screen*, *Save* och *Cancel*.
- **Playtest → Movement → Interruptions** låter oss välja angripare, mål och bådas handlingar. Flytta träffmarkören på målets tidslinje, spela långsamt och stega över fasgränsen. Visa träffen, aktiv fas, vem som styr rörelsen och varför handlingen fortsatte eller avbröts.

**Exempel i händelseloggen.** Grundmotstånd 20 och fasbonus 60 ger 80. Med ett manuellt testavdrag på 15 poäng för strukturskada återstår 65. Träffens styrka är 40 och hugget fortsätter. Visa poäng och procent separat så att vi ser skillnaden mot den vanliga kurvan.

| Försök i *Comparison Mode* | Vad vill vi kontrollera? |
| --- | --- |
| Flytta träffen från sista bildrutan i uppladdningen till första i svingen. | Avbryts bara det första hugget? Tar båda hälsoskada? |
| Försök rulla precis före och efter att ett avbrottsfönster öppnas. Upprepa med en fiendeträff. | Följer spelaren fönstret även när fienden kan bryta igenom tidigare? |
| Upprepa samma träff med annan rustning, fasbonus, uthållighet eller strukturskada. | Ändra en sak i taget. Kontrollera styrka strax under, lika med och strax över motståndet. |
| Kör samma försök vid 0 och 100 % strukturskada. | Behåll samma slumpfrö i varje jämförelsepar. Byt frö mellan paren för att mäta hur ofta svaga träffar avbryter. |
| Knuffa en sköldbärare med och utan spjärn. | Mät förflyttningen och följ separat om garden bröts och när spelaren kunde styra igen. |
| Låt en grupp turas om att slå i *Encounter*. | Jämför utan skydd och med 1,5 sekunders extra motstånd. Hinner målet försvara sig utan att bli osårbart? |

### Kollisioner, knuffar och att hålla en position

**Vi vill prova att låta situationen avgöra hur medspelare kolliderar.** Två spelare ska kunna mötas i en smal dörröppning på väg genom ett värdshus. Samma öppning ska gå att försvara när den ena spelaren planterar fötterna och tar spjärn bakom en sköld. Det ska synas på hållningen när någon aktivt håller sin position.

| Vilka möts? | Första beteendet att prova |
| --- | --- |
| Två medspelare | Ge varandra lite plats vid vanlig förflyttning. Den som tagit spjärn kan hålla sin plats tills garden bryts eller spelaren släpper ställningen. |
| Spelare och fiende | Blockera vägen för varandra. Den som vinner mark kan tränga undan den andra. |
| Två fiender | Försök gå runt varandra och ta hänsyn till att en kamrat redan upptar platsen. |
| Spelare och civil | Låt den civila kliva åt sidan om det finns plats. |
| Karaktär och vägg | Stoppa rörelsen in i väggen. Låt det gå att fortsätta längs väggen. |
| Fallande karaktär och någon i vägen | Pröva om fallet får nästa person att tappa balansen. |
| Karaktär och död kropp | Prova ett litet hinder som går att kliva över även i en trång passage. |

#### Vanlig kroppskontakt och avsiktliga knuffar

En stor orch kan långsamt tränga undan en liten goblin men få svårt att flytta en riddare som tar spjärn bakom en tornsköld. Vid vanlig gång ska lätt kontakt i sig varken skada någon eller avbryta ett anfall. Ta hänsyn till bådas kroppsvikt, utrustning, styrka, fart, riktning, ställning, grepp mot marken, strukturskada och om de aktivt håller emot.

Ge avsiktliga tekniker egna animationer, krav och uthållighetskostnader i *Game Data* och *Actions*. En knuff med händerna skapar avstånd. En axeltackling utnyttjar ansatsen. En kort sköldstöt rubbar balansen medan ett längre tryck med skölden driver motståndaren bakåt. En spark kan öppna garden och en kroppstackling kan hejda en framrusande fiende. Försvararen kan möta stöten genom att ta spjärn.

**Samma riddare i full fart mot fem olika motståndare.** Prova först rakt framifrån och upprepa från sidan och bakifrån. Jämför hur en förberedd försvarare tar emot stöten med vad som händer när samma försvarare blir överraskad.

| Motståndare | Möjligt utfall |
| --- | --- |
| Liten goblin | Knuffas bakåt eller faller. |
| Lätt utrustad *Rogue* | Förlorar mark eller vacklar. |
| Mötande riddare i full fart | Båda tappar balansen. |
| Sköldbärare som tagit spjärn | Angriparen bromsas upp eller snubblar. |
| Jätte | Angriparen får själv ta den största delen av stöten. |

#### När den som knuffas träffar något annat

Följ förflyttningen fram till nästa kontakt. Utgå från den fart som då finns kvar och vad karaktären träffar. En hård stöt mot en stenmur kan ge ytterligare strukturskada. Ett trästaket kan ge vika och en annan fiende kan dras med i fallet. En knuff vid en trappa kan leda till att någon tumlar nerför stegen. Vid ett stup avgör själva fallet följderna. Eld kan ge brännskador och vatten kan göra det svårt att återfå fotfästet.

#### Hålla en passage tillsammans

En riddare tar spjärn i en smal gång. Bakom riddaren kan en *Rogue* eller magiker utnyttja öppningar i försvaret. Fienderna kan försöka pressa sig igenom, bryta garden med ett tungt slag, dra riddaren ur position, anfalla på avstånd eller välja en annan väg.

Prova också två sköldbärare som pressar mot varandra. Båda förbrukar uthållighet så länge de aktivt trycker på. Styrka, vikt, fotfäste, återstående ork och hjälp bakifrån kan avgöra vem som vinner mark. När den ena blir utmattad kan garden brytas och hela ledet ge vika. Pröva hur en medspelare avsiktligt kan hjälpa till utan att ett vanligt försök att gå förbi får samma effekt.

#### Kollisionsprov i Game Lab

Under *Playtest → Movement → Collision & Pushing* väljer vi två karaktärer och sparar ett gemensamt startläge. Börja på plan sten med ett möte rakt framifrån (0°). Värdena nedan är ett provfall.

| Inställning | Karaktär A | Karaktär B |
| --- | ---: | ---: |
| Kroppsvikt | 85 kg | 70 kg |
| Utrustning | 35 kg | 15 kg |
| Styrka | 18 | 12 |
| Fart | 6 m/s | 0 m/s |
| Ställning | Rusar fram | Tar spjärn |

Låt oss ändra underlag, lutning och infallsvinkel. Slå av och på rörelsemängd, utrustningsvikt, styrka, strukturskada, följdkollisioner och miljöskador var för sig. Visa kontaktpunkten, riktning, relativ hastighet och stötens styrka med pilar och mätvärden. Markera var båda stod före och efter stöten. Logga förflyttning, förbrukad uthållighet, förlorad balans, eventuell skada och när båda kan agera igen.

| Försök | Vad vill vi kontrollera? |
| --- | --- |
| Möt en medspelare i en dörröppning. Prova fast blockering, mjuk undanträngning och situationsberoende kollision. | Kan båda passera vid utforskning? Går det att hålla dörren när någon tar spjärn och öppna vägen igen när garden sänks? |
| Gå in i samma mål, knuffa det och tackla sedan med ansats. | När ger målet vika? Hur skiljer sig träningsdockan, en aktiv fiende och samma fiende i en grupp? |
| Upprepa tacklingen mot de fem motståndarna. Ändra därefter bara vinkeln eller markens grepp. | Vem flyttas, vem vacklar och hur långt fortsätter angriparen? |
| Placera en mur, ett staket, en andra fiende eller en trappa bakom målet. Variera avståndet. | Skilj den första knuffen från följderna av nästa kontakt i loggen. Kontrollera även fall, eld och vatten. |
| Pressa sköld mot sköld med och utan hjälp bakifrån. | När tar orken slut, när bryts garden och hur reagerar resten av ledet? |
| Kör samma försök från två datorer. | Ser båda spelarna samma positioner, avbrott och öppningar utan ryck eller upprepade knuffar från en enda stöt? |

### Rörelsehjälp

**Spelaren väljer hur mycket hjälp styrningen ska ge. Karaktärens förmågor avgör vad kroppen klarar av.** Låt spelaren ställa in exempelvis hur tidigt ett knapptryck får registreras. En ny karaktär ska svara direkt på styrningen redan från början. Ras, kroppsmått, rörlighet, utrustning, skador och inlärda tekniker kan påverka vilka hinder karaktären kan ta sig över och hur mycket ett hugg kan riktas om.

Om spelaren stänger av automatisk riktning ska en skicklig svärdsman fortfarande kunna utnyttja sin rörlighet manuellt. Om spelaren väljer mycket hjälp måste vridningen ändå rymmas inom handlingens gränser. Visa spelarens önskemål, karaktärens gräns och den faktiska korrigeringen var för sig i Game Lab. Alla värden här är förslag att prova.

#### Fötter, trappor och hinder

Låt karaktären automatiskt kliva över små stenar och trösklar, hålla kontakt med marken i nedförsbackar och anpassa varje fot till underlaget. Släpp markkontakten vid ett avsiktligt hopp eller ett fall. När spelaren går snett mot en vägg kan karaktären fortsätta längs väggen. Låt spelaren själv välja när karaktären ska klättra eller häva sig över ett hinder.

| Hindrets höjd | Exempel på rörelse |
| --- | --- |
| Upp till 10 cm | Gå över utan att ändra gångarten. |
| Över 10 till 30 cm | Anpassa fotplaceringen till trappsteget. |
| Över 30 till 50 cm | Ta ett tydligt högre steg om rörligheten räcker. |
| Över 50 till 100 cm | Kräv att spelaren väljer att klättra eller ta sig över med stöd av händerna. |
| Över 100 cm | Kontrollera att karaktären har rätt klätterförmåga. |

Prova samma bana med en tungt rustad dvärg och en lätt utrustad alv. Byt sedan bara rustningen på samma karaktär för att se hur mycket begränsningen beror på utrustningen.

#### Kantskydd och dörröppningar

På en borgmur ska vi kunna backa försiktigt med höjd sköld. En fiende ska fortfarande kunna knuffa oss över kanten. Prova att bromsa det steg som skulle föra karaktären över kanten och låt spelaren gå vidare genom att medvetet hålla kvar riktningen. Behåll möjligheten att gå längs kanten.

| Situation | Föreslaget kantskydd |
| --- | --- |
| Gång, smygande och rörelse bakåt | Starkt |
| Löpning | Måttligt |
| Sprint | Svagt |
| Undanmanöver eller avsiktligt hopp | Av |
| Knuff, tillbakaslag eller annan påtvingad förflyttning | Av |

Om axeln precis skulle fastna i en dörrkarm kan vi försiktigt justera vägen genom öppningen. Låt oss ställa in största avstånd i sidled, största vinkel och hur snabbt ändringen sker. Välj separat om hjälpen gäller vid sprint och strid. Stäng av korrigeringen vid påtvingad förflyttning. En smal passage ska fortfarande gå att hålla med en sköld.

#### Tidiga knapptryck och sena hopp

En **inmatningsbuffert** minns ett knapptryck en kort stund. Trycker spelaren på undanmanöver 80 ms innan hugget får avbrytas kan en buffert på 120 ms fånga upp det. Utför undanmanövern en gång när fönstret öppnas om spelaren fortfarande får göra den och har tillräcklig uthållighet. Släpp för gamla kommandon och rensa väntande handlingar som blivit ogiltiga vid exempelvis en bedövning.

| Handling | Hur tidigt får spelaren trycka? |
| --- | ---: |
| Anfall | 150 ms |
| Undanmanöver | 120 ms |
| Blockering | 100 ms |
| Parering | 50 ms |
| Hopp | 150 ms |

Behåll ett kort intervall för parering så att tidpunkten fortfarande spelar roll. Själva pareringsfönstret börjar när pareringen utförs.

Med **hoppmarginal** (*coyote time*) kan spelaren hoppa strax efter att ha sprungit över kanten. Prova 100 ms. Ett tryck 80 ms efter sista markkontakten lyckas då. Jämför samma hopp med och utan marginal. Kontrollera att ett redan utfört hopp inte ger ett extra avstamp i luften.

#### Hjälp i strid

Under *Actions* kan vi välja hur mycket ett enskilt anfall får riktas mot målet. Ett tungt yxhugg som siktar strax till vänster om fienden kan korrigeras tidigt. När svingen väl är i gång får målet möjlighet att kliva undan. Räkna in hjälpen i fasens befintliga vridgräns.

| Fas | Största automatiska korrigering under hela fasen |
| --- | ---: |
| Förberedelse | 10° |
| Uppladdning | 5° |
| Acceleration | 2° |
| Sving, efterrörelse och återhämtning | 0° |

Jämför ett stick, ett svepande hugg och en magisk projektil. Börja med automatisk avståndskorrigering avstängd. Det steg som redan ingår i hugget ska synas och vapnets räckvidd ska spela roll.

Prova att vrida skölden något mot ett inkommande slag, styra en undanmanöver förbi ett litet hinder, hålla kroppen vänd mot en fiende under sidsteg och justera fotställningen i försvar. Automatisk parering och automatisk undanmanöver är avstängda från början. De skulle senare kunna vara effekter av särskilda färdigheter eller egenskaper.

| Förmåga, utrustning eller skada | Exempel på påverkan |
| --- | --- |
| *Sure Footed* | Stadigare nära kanter och på ojämn mark. |
| *Acrobatics* | Lättare att ta sig över hinder. |
| *Experienced Swordsman* | Kan rikta om svärdet mer under förberedelsen. |
| *Shield Training* | Kan lättare rikta skölden mot en attack. |
| *Battle Awareness* | Lättare att hålla sig vänd mot en motståndare i rörelse. |
| Allvarlig benskada | Sänker höjden på steg som karaktären klarar automatiskt. |
| Klätterstövlar | Ger bättre grepp i svår terräng. |

#### Profiler och inställningar i Game Lab

Under *Movement → Settings → Assistance* kan vi fälla ut fyra grupper för kropp och fotplacering, inmatning, omgivning och strid. Låt oss börja med *Balanced*, ändra en inställning i taget och återställa varje värde. Håll hjälpprofilen separat från valet av hur karaktären styrs och vänder sig.

| Funktion | Minimal | Balanced | Assisted |
| --- | --- | --- | --- |
| Automatiska steg och markkontakt | På | På | På |
| Korrigering vid hörn | Av | Liten | Måttlig |
| Kantskydd | Av | Situationsberoende | Starkt vid egen förflyttning |
| Inmatningsbuffert | Kort | Enligt tabellen ovan | Lång |
| Hoppmarginal | 0 ms | 100 ms | 200 ms |
| Riktning av anfall | Av | Liten korrigering | Måttlig korrigering |
| Avstånd till målet | Oförändrat | Oförändrat | Valbar korrigering |

#### Speltest av rörelsehjälp

Öppna *Playtest → Movement* och bygg en bana i det gemensamma verktyget *Environment*. Använd *Comparison Mode* för att köra samma inmatning från samma startläge med hjälpen avstängd på ena sidan och påslagen på den andra. Jämför sedan profilerna. Visa spelarens önskade väg och den faktiska vägen med var sin färg.

| Prov | Vad vill vi kontrollera? |
| --- | --- |
| Trappa med olika steghöjder | När krävs ett högre steg eller ett aktivt val? Står foten på steget? |
| Smal dörröppning | Går det att passera utan att fastna eller dras in genom dörren när vi går förbi? |
| Avsats | Backa, smyg, sprinta och hoppa precis före och efter gränsen för hoppmarginalen. |
| Ojämn stenig backe | Följer fötterna marken utan att karaktären studsar eller dras ned mitt i ett hopp? |
| Smal bro med fiender | Jämför ett eget steg, en undanmanöver och en knuff mot samma kant. |
| Mål i rörelse | När slutar yxan följa målet? Missar ett hugg fortfarande om fienden hinner ur räckhåll? |
| Snabb följd av hugg och undanmanöver | Tryck precis innanför och utanför bufferten. Lägg sedan in en lång bedövning och kontrollera att ingen gammal rullning utlöses. |

**Exempel i rörelsemonitorn.** Spelaren styr mot 35°. Vid dörrkarmen korrigeras riktningen med +4° till 39°. Markkontakten och hörnhjälpen är aktiva medan kantskyddet är av. En undanmanöver väntar med 84 ms kvar. Visa på tidslinjen när spelaren tryckte, när handlingen blev tillåten och varför den utfördes eller föll bort.

### Rörelse i flerspelarläge

**Välj en hybridmodell som ger spelaren viss tidsmarginal i samarbetsläget.** En gäst ska kunna parera i rätt ögonblick även om knapptryckningen når värden strax efter träffen. Samtidigt ska alla se samma följder av slaget. Värden avgör var karaktärerna får stå, hur mycket uthållighet som finns kvar och vem som träffas, avbryts eller faller.

Vi delar redan position, riktning, fart, hopp, smygande, blockering och undanmanöverns förlopp. Det finns också stöd för byte av värd. Följande är ett förslag på hur vi kan bygga vidare på det.

#### Vem styr vad?

| Del | Ansvar |
| --- | --- |
| Inmatning och kamera | Varje spelare styr sin egen karaktär och kamera. Kameran svarar direkt även när nätverket är långsamt. |
| Rörelse | Spelarens dator visar rörelsen direkt. Värden räknar på samma inmatning och bekräftar position, fart, rörelsebegränsningar och kostnader. |
| Möten mellan karaktärer | Värden avgör kollisioner, knuffar, skada, avbrott och påtvingade förflyttningar samt styr NPC:ernas beslut och rörelser. |
| Animation | Dela handling, starttid och aktuell fas. Varje dator visar animationen och anpassar fotplacering, andning och kläder lokalt. |

**Den egna karaktären.** När spelaren trycker framåt börjar karaktären gå direkt. Numrera kommandona så att värden kan ange vilket som senast behandlats. Utgå från värdens bekräftade position och hastighet och kör sedan om endast de senare kommandona. Om spelaren redan hunnit svänga följer svängen då med. Kontrollera att en undanmanöver som räknas om bara kostar uthållighet en gång.

Jämför den nya beräkningen med det som syns på skärmen. Rätta spelläget direkt och prova följande gränser för hur snabbt den synliga modellen kommer ikapp.

| Avvikelse efter omräkning | Förslag för visningen |
| --- | --- |
| Under 2 cm | Så liten att den normalt knappt märks. |
| 2–15 cm | Mjuk korrigering. |
| Över 15 till 50 cm | Snabbare korrigering. |
| Över 50 cm | Mycket snabb eller omedelbar korrigering. |
| Ogiltigt läge, exempelvis på fel sida av en stängd port | Flytta modellen direkt till giltigt läge oavsett avstånd. |

**Medspelarna.** Visa deras rörelser med en kort fördröjning så att vi kan beräkna mellanlägen mellan bekräftade uppdateringar. Den som springer över borggården ska röra sig jämnt även när uppdateringarna kommer med ojämna mellanrum. Dela position, hastighet, kroppens riktning, färdriktning, rörelseläge, hopp och fall, försvarsställning, aktiva modifierare och pågående avbrott eller knuffar. Visa en teleportering som ett direkt byte av plats.

**Rörelsehjälp.** Spelaren väljer kamerans följsamhet och fotplaceringens visuella detaljer. Tidiga knapptryck får sparas inom gemensamma gränser. Både värden och spelarens dator behöver känna till vald hörnhjälp, kantskydd och hoppmarginal när de påverkar förflyttningen. Karaktärens förmågor avgör steghöjden och handlingens regler begränsar hur mycket ett anfall får riktas om.

#### Två spelare i samma dörröppning

Båda spelarna kan tro att de kommer igenom först. Vid vanlig gång kan vi direkt visa hur de mjukt viker undan för varandra. Om en spelare tar spjärn med skölden avgör värden om passagen är blockerad. Prova att stå tätt tillsammans utan att karaktärerna hela tiden rättas fram och tillbaka.

Låt värden avgöra vad som händer när två spelare sprintar in i varandra, när någon rusar fram med skölden eller när en knuff leder till ett fall från en avsats. Om två spelare trycker på samma fiende ska bådas bidrag räknas med och den gemensamma förflyttningen tillämpas en gång.

#### Hur sent kan en parering komma fram?

| Tid i försöket | Händelse |
| ---: | --- |
| 0 ms | Fienden påbörjar sitt yxhugg. |
| 450 ms | Spelaren trycker för att parera. |
| 500 ms | Yxan når spelaren. |
| 530 ms | Värden tar emot kommandot för pareringen. |

Spara en kort historik hos värden. Uppskatta när spelaren tryckte i värdens tidslinje och begränsa hur långt bak vi får gå. Kontrollera att spelaren kunde påbörja pareringen vid 450 ms och att pareringen faktiskt skyddade mot yxan vid 500 ms. Då kan värden godkänna den trots att meddelandet kom fram 30 ms efter träffen.

Kontrollera position, räckvidd, anfallsfas, pareringsfönster, sköldens riktning, uthållighet, avbrottsmotstånd och eventuella skyddade faser i en undanmanöver. Ett för tidigt eller sent försvar kan fortfarande misslyckas. Nätverksmarginalen ska inte förlänga själva pareringsfönstret. Låt värden fastställa ett enda slutligt utfall per träff så att samma hugg inte både skadar spelaren och ger en lyckad parering.

Jämför strikt bedömning vid ankomst med begränsad tidskompensation. Börja med den senare och prova hur stor marginal som känns rätt för samarbete. Visa när en begäran hamnar utanför historiken och varför den nekas.

#### När värden försvinner mitt i striden

Prova ett värdbyte medan en boss slungar en spelare bakåt. Spara position, hastighet, markkontakt, återstående knuff och riktning, handling och animationsfas, uthållighet, strukturskada, aktiva effekter med tid kvar och vilka träffar som redan räknats. Låt reservvärden fortsätta från det senast bekräftade läget. Kontrollera att spelaren fortsätter genom luften utan att först återgå till vilopos eller ta skada en gång till.

#### Network som gemensamt verktyg i Game Lab

Öppna *Network* i alla lägen under *Playtest* på samma sätt som *Environment*. Behåll samma bana, karaktärer och inmatning medan vi ändrar anslutningen. Siffrorna är provvärden. Fördröjningen gäller tur och retur och *jitter* anger hur mycket fördröjningen varierar.

| Profil | Tur och retur | Paketförlust | Jitter |
| --- | ---: | ---: | ---: |
| Local | 0 ms | 0 % | 0 ms |
| Excellent | 20 ms | 0 % | 2 ms |
| Good | 50 ms | 0,1 % | 5 ms |
| Average | 100 ms | 0,5 % | 15 ms |
| Poor | 200 ms | 2 % | 30 ms |
| Terrible | 350 ms | 5 % | 75 ms |

Låt oss även fördröja en enskild uppdatering, bryta anslutningen tillfälligt och prova både ett planerat värdbyte och en krasch.

**Exempel i nätverksmonitorn.** Gäst med 3 av 4 spelare anslutna, 86 ms tur och retur, 12 ms jitter och 0,4 % paketförlust. Lokal förutsägelse är aktiv. Avvikelsen är 0,08 m med två korrigeringar per sekund och som mest 0,14 m. Ett tungt hugg väntar på värdens bekräftelse.

Visa genomskinliga, märkta kopior av karaktären. Grönt visar den egna förutsägelsen, blått värdens bekräftade läge och gult vad en annan spelare ser. Markera stora avvikelser i rött. Ange tidpunkten för varje läge så att vi kan skilja visningsfördröjning från en verklig skillnad i position.

#### Jämför samma rörelse på två datorer

Kör samma inmatning i *Comparison Mode* med två nätverksprofiler. Pausa vid träffen och jämför vad spelaren gjorde, när värden fick kommandot och vilket utfall båda såg. Upprepa på två datorer över skilda nätverk och byt vem som är värd.

| Försök | Vad vill vi kontrollera? |
| --- | --- |
| Sprinta och stanna tvärt på borggården. | Hur ofta och hur långt rättas positionen? Stannar medspelaren på rätt plats? |
| Byt riktning snabbt och vrid kamerorna åt olika håll. | Svarar den egna styrningen direkt och fungerar kamerorna oberoende? |
| Möt en medspelare i dörren och upprepa med höjd sköld och spjärn. | Kan vi passera utan ryck och sedan hålla öppningen på båda skärmarna? |
| Parera i sista ögonblicket och flytta sedan knapptrycket precis utanför fönstret. | Godkänns den giltiga pareringen även om kommandot dröjer? Nekas den sena? |
| Väj för samma hugg med ett steg, en rullning och en kort teleportering (*Blink*). | Stämmer träff, slutposition och kostnad på båda datorerna? |
| Rusa med sköld och knuffa sedan samma fiende tillsammans. | Stämmer riktning, förflyttning och avbrott utan dubbla stötar? |
| Knuffa någon över en kant med kantskydd på. | Ser båda samma fall, landning och skada? |
| Låt värden lämna mitt i en knuff under en bossfight. | Kan den nya värden fortsätta rörelsen och återstående effekter utan att upprepa träffen? |

### Första rörelseprovet i Game Lab

Ta med karaktären, utrustningen och rörelseprofilen från *Characters* och *Movement* till *Playtest → Movement*. Bygg en bana med dörröppning, trappa, backe och olika underlag i *Environment*.

1. Låt två spelare färdas tillsammans och sedan gå in i strid. Kontrollera att resestövlarna hjälper på vägen och att ingen får tillbaka bonusen genom att stoppa undan vapnet mitt i striden.
2. Spring genom dörren, stanna i en nedförsbacke och byt riktning i strid. Jämför först lätt och tung packning med samma rustning. Byt sedan rustning och håll totalvikten konstant.
3. Undvik samma yxhugg med rullning och garderat sidsteg. Jämför slutposition, uthållighet och tid till nästa handling. Ta på och av ryggsäcken och kontrollera att den inlärda tekniken finns kvar.
4. Ge en spelare och en NPC tillgång till samma teknik på olika sätt. Byt mellan klasskrav och färdighetspoäng utan att ändra animationen eller rörelsekoden.
