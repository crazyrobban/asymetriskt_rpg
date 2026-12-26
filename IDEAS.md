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

### Magikern som glaskanon

Magikern ska vara en glaskanon av rang. Magin gör enorm skada och skapar kaos runt magikern, men magikern själv tål väldigt lite. Den som vill kunna ta fler smällar kan välja underklassen *Battle Mage*.

### Fiender som lär sig spelarens stridsstil

Fiender skulle kunna lära sig känna igen mönster i hur spelaren slåss och anpassa sin taktik därefter. Om spelaren ofta gör två snabba hugg följda av ett tungt slag kan fienden till exempel börja väja efter det andra hugget.

## Spelvärlden

### Start i den senaste trygga zonen

När du startar spelet börjar du alltid i den trygga zon du besökte senast. Det kan vara en by, ett slott eller en grotta. Där finns handlare och uppdragsgivare.

### Variation mellan besök

Varje gång du går in i en zon slumpas zonens utseende så att det känns mindre repetitivt att återvända.
