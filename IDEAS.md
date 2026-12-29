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

### Egna attackkedjor och kombinationseffekter

Spelaren skulle kunna bygga egna attackkedjor av tekniker som hen låst upp. Var ett slag slutar och åt vilket håll vapnet rör sig avgör vilka attacker som kan följa direkt. Efter ett tungt svep med tvåhandsyxan kan spelaren dra nytta av rörelsen och hugga uppåt, för att sedan hugga nedåt. För att upprepa svepet från samma sida måste spelaren först föra tillbaka yxan.

En attack kan få en extra effekt beroende på var i kedjan den används. Ett hugg uppifrån kanske får fienden att vackla när det används för sig. Som tredje slag kan samma hugg också skada rustningen. Är det värt att vänta på det tredje slaget om fienden hinner undan?

I Combat Lab skulle vi kunna ange grundeffekten och eventuella bonusar för varje attack i *Config*. I *Combos* skulle vi kunna sätta ihop kedjan, granska övergångarna och se vad varje slag tillför. Ska spelaren även kunna välja en särskild effekt för en hel kedja, eller ska vissa kombinationer ge en unik bonus?

Kedjan går redan snabbare om spelaren slipper återgå till utgångsläget mellan slagen. Jämför samma tre attacker var för sig och i följd innan vi lägger till extra skada. Prova också om lägre kostnad i uthållighet eller större chans att få fienden ur balans gör valet av attackordning mer intressant.

### Samspel i strid med stridsklubba och dolk

En specialförmåga kan ge en medspelare ett kort tillfälle att utföra en reaktiv attack. Med rätt vapen och position kan medspelaren utnyttja öppningen med en vanlig riktningsstyrd attack.

Tänk er två spelare som möter en riddare i tung plåtrustning. Dolken rår varken på hjälmen eller bröstplåten.

1. **Fäll riddaren.** Spelaren med dolken trycker på Q och sveper undan benen på riddaren. Riddaren blir liggande (*prone*) i exempelvis tre sekunder.
2. **Slå av hjälmen.** Så länge riddaren ligger ner får hjälmen ett gyllene sken på krigarens skärm när krigaren är nära nog att träffa. Med W och vänsterklick slår krigaren uppifrån med stridsklubban. Träffar slaget huvudet flyger hjälmen av.
3. **Träffa det oskyddade huvudet.** Spelaren med dolken kan nu göra stor skada med ett välriktat stick i huvudet. Ett stick mot bröstplåten gör fortfarande ingen skada.

Varje rustningsdel skyddar sin egen kroppsdel. När riddaren reser sig är huvudet fortfarande oskyddat, så spelarna kan dra nytta av samarbetet under resten av striden.

### Dold strukturskada hos fiender

Varje fiende skulle kunna ha ett dolt värde för strukturskada (*structural damage*) vid sidan av sina hälsopoäng. Ju mer strukturskada fienden samlar på sig, desto lättare tappar den balansen och desto längre tid tar det att återfå fotfästet. Spelarna läser av det på hållningen, andningen och de allt fler snedstegen. Någon mätare visas aldrig.

En första skala att prova är 0–100 %. Vid 25 % börjar fienden vackla längre och kan knuffas längre bak. Vid 50 % blir det lättare att slå sönder skadad rustning, vid 75 % ökar risken för fall och förlorade lemmar och vid 90 % öppnar sig fler tillfällen för avslutande slag.

**Pareringar och motattacker.** En lyckad parering får fienden att vackla en kort stund (*stagger*). Ju mer kraft fienden lagt i slaget, desto mer strukturskada kan pareringen ge. Hur länge öppningen varar beror på fiendens grundstabilitet, slaget och den samlade strukturskadan. Spelaren väljer själv hur öppningen ska utnyttjas med sina vanliga attacker.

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

### Magikern som glaskanon

Magikern ska vara en glaskanon av rang. Magin gör enorm skada och skapar kaos runt magikern, men magikern själv tål väldigt lite. Den som vill kunna ta fler smällar kan välja underklassen *Battle Mage*.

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
