## Il sudoku a colori, in Nim: la tavola di legno da giocare, il controllo della partenza,
## i suggerimenti spiegati, e la fotocamera che legge la tavola. Tutto nel browser.
## Build: sh deps.sh && nim r index.nim   (da questa cartella; scrive ../index.html)
import std/[strformat, os, random, strutils]
import nimib
import tabelline, tabelline/nimib
import lib/[blocks, colorsudoku, vision, toc, neural, lab, modelRaw, modelWb, digits, modelDigits]
import tools/ppm
import lib/style as pagestyle   # (as: tabelline exports a `style` too)
import review   # tabelline's review mode (config.nims)

let here = currentSourcePath().parentDir

nbInit
nb.doc.filename = here.parentDir / "index.html"
nb.title = "Il sudoku a colori, in Nim"
nb.useSudokuStyle
nbReview(tpage = "sudoku-a-colori", tsource = "sudoku-a-colori/src/index.nim")

const
  wikiSudoku = "https://it.wikipedia.org/wiki/Sudoku"
  sudokuwiki = "https://www.sudokuwiki.org/Intersection_Removal"
  heckbert = "https://www.cs.cmu.edu/~ph/texfund/texfund.pdf"
  scottlogic = "https://blog.scottlogic.com/2020/01/03/webassembly-sudoku-solver.html"
  buster = "https://github.com/taylorjg/sudoku-buster"
  opencvSize = "https://answers.opencv.org/question/229032/opencv_jswasm-is-too-large"
  ortDeploy = "https://onnxruntime.ai/docs/tutorials/web/deploy.html"
  emscriptenTut = "https://github.com/treeform/nim_emscripten_tutorial"
  wikiLab = "https://it.wikipedia.org/wiki/Spazio_colore_Lab"
  kmeans = "https://it.wikipedia.org/wiki/K-means"

nbText: """
# Il sudoku <span class="rainbow">a colori</span>, in Nim
"""

nbLede: """
Una tavola di bambù, 81 fori e nove colori di pioli: è il **sudoku a colori** comprato da
Tiger. Le regole sono quelle di sempre, solo senza numeri: in ogni riga, in ogni colonna e in
ognuno dei nove quadrati 3×3 ogni colore compare una volta sola. Qui sotto c'è la scheda della
scatola, pronta da giocare col dito. Sceglie il colore in basso, tocca un foro.
"""

nbBoard("La scheda della foto della scatola: 29 pioli di partenza (quelli col puntino chiaro non si spostano). I pioli si **trascinano**: dalla tavolozza a un foro, da un foro all'altro, o fuori dalla tavola per toglierli; mentre trascini, i puntini arancioni sono i fori dove quel colore può andare. Toccare funziona ancora: scegli un colore, tocca un foro. 💡 aiuta a gradini, ✓ dice se finora è tutto giusto, ▶ risolve una mossa alla volta, 🤖 mostra come la risolve un computer. In **Prepara** si costruisce o si controlla una scheda nuova.")

nbText: """
Tutto quello che succede sulla tavola (le regole, i suggerimenti, il controllo, le animazioni,
il generatore di schede nuove e la lettura delle foto più giù) è **Nim compilato in
JavaScript**, dentro questa pagina. Niente server, niente WebAssembly, niente modelli da
scaricare: funziona anche offline, e in tasca.
"""

nbNote(nkNim, """
Il trascinamento è **dichiarativo**, come nella pagina
[Declarative Dragging, in Nim](https://pietroppeter.github.io/claude-artifacts/declarative-dragging-nim/)
(dall'idea di Dragology di Horowitz, Blinn e Heer): nessun codice dice "se il dito è qui,
sposta il piolo là". `lib/drag.nim` riceve l'elenco degli stati che il trascinamento può
raggiungere (il piolo in ognuno dei fori vuoti) e mostra quello in cui il piolo atterra più
vicino al dito, `closest(stati).within(raggio).orElse(aCasa)`. Fuori dal raggio di ogni foro, il
piolo torna a casa: nella tavolozza, o nella gomma se veniva dalla tavola.
""")

nbTocHere

nbText: """
## La scheda della scatola

La foto era mossa, ma i pioli si contano: 29, uno solo viola e due verdi. Li ho trascritti
in una stringa di 81 caratteri, riga per riga, con un numero per colore (`1` viola,
`2` giallo, `3` rosso, `4` fucsia, `5` arancione, `6` blu, `7` verde, `8` acquamarina,
`9` rosa) e un punto per i fori vuoti. È lo stesso formato dei sudoku classici, così ogni
sudoku con i numeri diventa un sudoku a colori.
"""

nbCode:
  let scatola = parseGrid(".1...23.......4......5.6.47.42..8.7..9..5..2885....43.6...8..5.....4....52839....")
  echo pretty(scatola)
  echo "pioli: ", scatola.filled, ", soluzioni: ", countSolutions(scatola, limit = 10)

nbText: """
**Una soluzione sola**: è il primo controllo che conta, ed è anche la prova che ho letto bene
la foto. Come funziona il conto è spiegato poco più giù.
"""

nbText: """
### Come si controlla che la soluzione sia una sola

L'idea è contare le soluzioni, ma senza contarle tutte: **basta arrivare a due**. Se la
ricerca ne trova una e poi una seconda, la scheda è ambigua e ci si può fermare. Se finisce
dopo averne trovata una sola, era unica. La ricerca è un backtracking, cioè un "prova e torna
indietro" ordinato:

1. Per ogni foro vuoto calcola i **colori ancora possibili**, togliendo quelli già presenti
   nella sua riga, nella sua colonna e nel suo quadrato. Sono nove bit, uno per colore.
2. Prende il foro con **meno possibilità**. Se un foro ne ha zero, questa strada è un vicolo
   cieco e si torna indietro. Se ne ha una sola, è una mossa obbligata, non un tentativo.
3. Prova i colori di quel foro uno alla volta e per ognuno **ricomincia dal punto 1** con la
   tavola un po' più piena. Se la tavola si riempie, ha trovato una soluzione e la conta.

Scegliere sempre il foro più vincolato è il trucco che rende tutto veloce: quasi sempre c'è un
foro con una sola possibilità, e i veri tentativi sono pochissimi. Per la scheda della
scatola:
"""

nbCode:
  let st = searchStats(scatola)
  echo st.solutions, " soluzione; posizioni visitate: ", st.nodes,
    "; al massimo ", st.maxDepth, " tentativi aperti insieme"
  var vuota: Grid
  let sv = searchStats(vuota)
  echo "tavola vuota: ", sv.solutions, " soluzioni trovate dopo ", sv.nodes, " posizioni (e si ferma lì)"

nbText: """
Gli zero, uno o due risultati sono proprio le tre risposte che servono: **zero**, la partenza è
sbagliata; **due**, è ambigua e manca un piolo; **una**, è buona. In **Prepara** questo conto
si rifà a ogni piolo che metti, e prende pochi millisecondi. È anche il motivo per cui ero
sicuro della trascrizione della foto: un piolo letto male avrebbe quasi certamente dato zero
o due.
"""

nbNote(nkIdea, """
Una buona scheda ha **una e una sola** soluzione. Con zero non si arriva in fondo; con due o
più, a un certo punto bisogna tirare a indovinare, e una bambina che sbaglia non può sapere
se ha sbagliato lei o la scheda.
""")

nbText: """
## Come ragiona l'aiuto

Il computer potrebbe semplicemente dire il colore giusto, ma non è un bell'aiuto. Il bottone
💡 cerca invece la mossa **più facile da vedere** e la regala **a gradini**, un po' alla
volta, così si può smettere di chiedere appena si è capito:

1. ●○○ **Dove guardare**: illumina una riga, una colonna o un quadrato ("qui c'è un colore
   che può andare in un posto solo").
2. ●●○ **Che ragionamento**: dice il tipo di mossa e, se serve, il ragionamento preliminare,
   con le caselle che esclude segnate da un trattino, ma non dice ancora il foro.
3. ●●● **La mossa**: il foro e il colore, con il perché.
4. Alla quarta pressione il piolo va al suo posto.

Le mosse che cerca sono di due tipi:

- **Un solo colore possibile in questo foro**: la sua riga, la sua colonna e il suo quadrato
  hanno già gli altri otto colori.
- **Un solo foro possibile per questo colore**: in una riga (o colonna, o quadrato) il rosso
  manca, e tutti gli altri fori vuoti lo vedono già da qualche parte.

Quando nessuna delle due basta, l'aiuto racconta prima un ragionamento in più, per esempio:
*nel quadrato 2 il rosso può stare solo nella riga 3, quindi non altrove in quella riga*
(si chiama [intersezione]({sudokuwiki}), o "candidati bloccati"), oppure *due caselle possono
essere solo blu o verde, quindi quei due colori non vanno altrove*. Ecco le prime mosse della
scheda della scatola:
""".fmt

nbCode:
  var g = scatola
  for n in 1..4:
    var s: Step
    var perche: seq[Elim]
    discard nextLogicalStep(g, s, perche)
    for e in perche: echo "   (", e.why, ")"
    echo n, ". riga ", row(s.cell) + 1, ", colonna ", col(s.cell) + 1, ": ",
      colorName(s.color), " — ", s.kind, (if s.unit.len > 0: " (" & s.unit & ")" else: "")
    g[s.cell] = s.color

nbText: """
Mettendo in fila tutte le mosse si arriva in fondo senza mai tirare a indovinare. Quanti
ragionamenti in più servono dice anche quanto è difficile la scheda:
"""

nbCode:
  var mosse: seq[Step]
  var ragionamenti: int
  let fine = logicalSolve(scatola, mosse, ragionamenti)
  echo mosse.len, " mosse, ", fine.filled, "/81 pioli, al massimo ", ragionamenti,
    " ragionamenti in più per una mossa"
  echo "difficoltà: ", difficulty(scatola)
  echo "il computer, provando a caso: ", backtrackTrace(scatola).len, " mosse"

nbText: """
La scheda della scatola è quindi tosta: un paio di volte serve il ragionamento sulle
intersezioni. Il bottone 🤖 mostra l'altro modo, quello del computer: mette un colore,
va avanti, e quando si blocca torna indietro (i fori cerchiati di rosso). È più veloce di noi
ma molto meno elegante, e vederlo lavorare è divertente.

## Controllare la partenza

La parte che serve davvero con la tavola vera: prima di giocare, **la partenza è giusta?**
Nella scheda **Prepara** si mettono i pioli di partenza col dito (o arrivano da una foto, più
giù) e la riga in alto dice subito una di queste quattro cose: due pioli uguali si vedono;
nessuna soluzione; più di una soluzione; una sola soluzione, con la difficoltà. Per esempio,
togliendo il piolo viola alla scheda della scatola:
"""

nbCode:
  var senzaViola = scatola
  senzaViola[1] = 0
  let due = twoSolutions(senzaViola)
  var diverse: seq[string]
  for i in 0..80:
    if due[0][i] != due[1][i]: diverse.add "r" & $(row(i) + 1) & "c" & $(col(i) + 1)
  echo due.len, " soluzioni, diverse in ", diverse.len, " fori: ", diverse.join(" ")

nbText: """
Senza l'unico viola le soluzioni sono almeno due, e differiscono proprio in quei fori: lì,
a metà partita, non c'è modo di decidere. Il viola solitario non è un caso: è il piolo che
rende unica la soluzione.

E la fine? **✓ Controlla** confronta la tavola con l'unica soluzione e cerchia i pioli
sbagliati, anche a metà partita: un errore all'inizio si vede subito, non dopo venti mosse.
A tavola piena, la festa (onda e coriandoli) parte da sola.

### Schede nuove

Le schede della scatola finiscono. In **Prepara** ci sono tre modi per averne altre:

- **✨ Crea**: una tavola piena a caso, poi si tolgono pioli a coppie simmetriche finché la
  soluzione resta unica *e* si arriva in fondo ragionando, senza tirare a indovinare. Il
  cursore sceglie quanti pioli lasciare: più pioli, più facile. Sotto i 28 circa il
  generatore spesso non ci arriva e si ferma prima.
- **Da un sudoku con i numeri**: si incollano le 81 cifre di qualunque sudoku (giornali,
  siti, libri) e diventa a colori, con i colori mescolati a caso.
- **🔀 Cambia colori**: la stessa scheda con i colori scambiati. Per una bambina è una
  scheda nuova; la soluzione è la stessa, con gli stessi scambi.
"""

nbCode:
  var rng = initRand(2026)
  for pioli in [44, 34, 28]:
    let nuova = generate(rng, pioli)
    echo nuova.filled, " pioli: ", difficulty(nuova), "   ", $nuova

nbText: """
Il bottone 🔗 dà il codice di 81 cifre e un link: la scheda (e la partita a metà) sta
nell'indirizzo della pagina, dopo il `#`, quindi si può mandare a qualcuno senza un server.

## La fotocamera legge la tavola

La parte più divertente: fotografare la tavola e farla leggere al telefono. Si può fare con
un modello di intelligenza artificiale, ma per **questa** tavola basta molto meno, ed è tutto
Nim, nella pagina. Prova con la foto della scatola, o con la tua tavola:
"""

nbCamera(dataUrl(here / "assets" / "scatola.jpg"),
  "La foto della scatola, rimpicciolita. I cerchietti pieni sono i pioli letti, quelli vuoti i fori vuoti. **Usa come partenza** porta la lettura in Prepara (lì si correggono gli errori); **Controlla la mia partita** la prende come la tavola a metà gioco, sopra la partenza che c'è già, e cerchia gli errori.")

nbText: """
Come funziona, in tre passi (`lib/vision.nim`, 300 righe):

1. **Trovare la tavola.** Il bambù ha un colore caldo e saturo: si segnano i pixel color
   legno su una griglia grossolana della foto e si prende la macchia più grande. I suoi
   quattro punti estremi (in alto a sinistra, in alto a destra…) sono gli angoli della tavola,
   e i fori d'angolo stanno sempre al 10,5% verso l'interno.
2. **Raddrizzare la griglia.** La foto è storta e in prospettiva. Una
   [omografia]({heckbert}), la mappa che porta un quadrato in un quadrilatero qualunque,
   dice dove cade il centro di ognuno degli 81 fori. Di ogni foro si prende il colore medio
   di un dischetto, un po' spostato in su perché i pioli sporgono.
3. **Riconoscere i colori.** Quasi due fori su tre sono vuoti, quindi il colore *mediano* è
   "foro vuoto": serve a correggere la luce (bilanciamento del bianco). Poi, nello
   [spazio colore Lab]({wikiLab}) (dove le distanze somigliano a quelle che vede l'occhio), i
   fori lontani dal "vuoto" hanno un piolo, e un [k-means]({kmeans}) con i nove colori come
   punti di partenza dice quale. Infine le regole aiutano la vista: se due pioli uguali si
   vedono, quello letto con meno sicurezza passa alla sua seconda scelta.
""".fmt

nbCode:
  # dove cade il foro al centro (riga 5, colonna 5), con gli angoli trovati nella foto della scatola
  let fori: Quad = [(121.9, 106.7), (507.4, 139.9), (472.5, 518.8), (92.6, 502.5)]
  echo holeCentre(fori, 4, 4)
  echo "il rosa visto nella foto, in Lab: ", toLab((235.0, 195.0, 215.0))

nbNote(nkCareful, """
Sulla foto della scatola questo lettore legge giusti **tutti e 81 i fori**, sia dalla foto
intera sia ritagliata, e sulla foto della tavola vuota trova zero pioli. Ma c'è un trucco: i
nove colori di riferimento li ho misurati *proprio su quella foto*. È come studiare sulle
domande dell'esame. Con i colori "nominali" delle vernici, senza calibrare, ne legge 77.
Il confronto onesto è nella prossima sezione.
""")

nbText: """
**📹 Dal vivo** prova la stessa cosa sul video della fotocamera, tre volte al secondo, e ferma
l'immagine quando la tavola è letta. Dentro l'app di Claude la fotocamera dal vivo di solito
non è permessa (la pagina è in un riquadro); **📷 Scatta** invece apre sempre la fotocamera
del telefono. I quattro bottoni sopra la foto scelgono il lettore: i due classici e le due
reti della prossima sezione.

## Classica contro neurale

Il lettore qui sopra è computer vision "vecchio stile": regole scritte a mano (che colore ha
il legno, dove stanno i fori, che distanza tra colori). L'alternativa neurale è *imparare* la
regola dagli esempi. Ma prima di scegliere un modello conviene chiedersi **quale pezzo** del
problema gli si dà, perché i pezzi sono due e molto diversi:

1. **Dov'è la tavola?** (localizzazione) Quattro angoli in una foto qualunque, con sfondo,
   mani, ombre. È il pezzo difficile.
2. **Cosa c'è in ogni foro?** (classificazione) Una volta raddrizzata la griglia, sono 81
   ritagli piccoli, sempre uguali, da mettere in 10 scatole: vuoto o uno dei nove colori. È
   il pezzo facile, e il più adatto a una rete minuscola.

Qui ho fatto il secondo: una **rete convoluzionale da 10 mila pesi** che guarda un ritaglio
di 16×16 pixel e dà 10 punteggi. Due strati di convoluzione 3×3 (8 e 16 filtri, ognuno seguito
da ReLU e da un max-pooling 2×2), poi due strati densi. È scritta in Nim da zero, senza
librerie: avanti, indietro (backpropagation a mano) e Adam, in `tools/train.nim`; in tutto
tre minuti di CPU.

### Dati sintetici: la rete non ha mai visto la foto della scatola

Con una foto sola, addestrare sulla foto e poi provarla sulla stessa foto non dimostrerebbe
niente. Così la rete impara solo da **ritagli finti**: fori veri presi dalla foto della tavola
*vuota* (il retro della scatola), con sopra un piolo dipinto al computer (un disco del colore
nominale, con riflesso, ombra e bordo morbido) e poi una luce a caso: bilanciamento del bianco,
esposizione, contrasto, mosso e rumore. Ogni passo di addestramento vede ritagli nuovi: in
tutto 240 mila. Nel gergo si chiama *domain randomization*: se la rete ha visto mille luci
finte, si spera che quella vera sia una delle tante.
"""

nbPicture(dataUrl(here / "assets" / "sheet-synth.png"), "Una riga per classe (vuoto, poi i nove colori): alcuni dei ritagli finti su cui la rete impara. Sono 16×16 pixel, ingranditi.")
nbPicture(dataUrl(here / "assets" / "sheet-real.png"), "Gli 81 ritagli veri della foto della scatola, raddrizzati dall'omografia: il test. I pioli veri sono più piatti e netti di quelli finti, e la luce del negozio è più calda di quasi tutte quelle inventate.")

nbText: """
Poi due versioni della stessa rete:

- **rete, pixel grezzi**: riceve il ritaglio così com'è. Deve imparare da sola a ignorare la
  luce.
- **rete + bilanciamento**: prima del ritaglio passa lo stesso bilanciamento del bianco del
  lettore classico (il foro mediano diventa color legno). La luce è già quasi tolta e la rete
  deve solo riconoscere i colori. È un sistema **ibrido**: un pezzo di regola scritta a mano,
  un pezzo imparato.

Ecco le quattro letture della foto della scatola, calcolate mentre la pagina veniva costruita:
"""

nbCode:
  let foto = loadPpm(here / "assets" / "scatola.ppm")
  loadNets(modelRawB64, modelWbB64)
  let angoli = insetQuad(findBoard(foto))
  for lettore in Reader:
    echo align($lettore, 28), ": ", score(read(lettore, foto, angoli)), "/81"

nbText: """
Il punteggio sulla foto pulita però dice poco. Più interessante è cambiarle la luce e vedere chi
regge. `tools/compare.nim` lo fa per otto condizioni. Nella prima tabella la tavola viene
cercata di nuovo nella foto cambiata. Nella seconda gli angoli sono quelli giusti, come se li
avesse sistemati il dito: così si vede solo la lettura dei colori.
"""

proc compareTable(which, title, sub: string): Tabella =
  var rows: seq[tuple[cond, a, b, c, d: string]]
  for line in readFile(here / "data" / "compare.txt").splitLines:
    let f = line.split('|')
    if f.len == 6 and f[0] == which: rows.add (f[1], f[2], f[3], f[4], f[5])
  result = tabella(rows):
    optCssTheme()
    optRowStriping()
    tabHeader title, sub
    colsLabel {"cond": "Foto", "a": "classico, nominale", "b": "classico, calibrato", "c": "rete grezza", "d": "rete + bil."}

nbTable compareTable("found", "Fori giusti su 81: tavola cercata da capo", "")
nbTable compareTable("fixed", "Fori giusti su 81: angoli giusti", "solo la lettura dei colori")

nbText: """
Cosa insegna, in ordine di sorpresa:

- **Il punto debole è trovare la tavola, non i colori.** Con la luce calda la scatola bianca
  diventa "color legno" e la macchia più grande non è più la tavola: tutti i lettori crollano
  insieme, perché sbagliano tutti nello stesso posto. Con gli angoli giusti, invece, il classico
  calibrato e la rete ibrida fanno 81 su 81 in ogni condizione. Se c'è un posto dove una rete
  vera si guadagna lo stipendio, è qui: un piccolo modello che trova i quattro angoli
  (*keypoint detection*) al posto della regola "pixel color legno".
- **La rete grezza soffre del salto dal finto al vero** (*sim-to-real gap*): 75 su 81 anche
  sulla foto pulita. Sbaglia l'arancione (lo prende per rosso o per vuoto), il blu (verde) e
  il rosa (viola). Nella foto la luce del negozio è più calda di quasi tutte quelle inventate.
  Più finzione non basta: servono le foto vere.
- **Un po' di regola davanti alla rete vale più di tanti dati.** Il bilanciamento del bianco,
  tre righe di codice, toglie alla rete il problema più difficile. È la scelta di quasi tutti i
  sistemi reali: si normalizza prima, si impara dopo.
- **Il classico nominale perde con il buio** (55): le distanze nello spazio Lab cambiano con la
  luminosità, e i colori nominali sono lontani da quelli della foto. Il calibrato non perde
  perché ha "studiato sulle domande dell'esame".

### Prova tu: il laboratorio

Cambia la luce della foto della scatola e guarda chi regge. I quadratini cerchiati di rosso
sono i fori sbagliati. **📌 Angoli fissi** usa gli angoli della foto pulita.
"""

nbLab("Ogni volta che lasci un cursore, la foto viene cambiata pixel per pixel e la leggono tutti e quattro i lettori, nel telefono: le due reti fanno 81 ritagli ciascuna, in aritmetica intera. Qui la foto è un JPEG (nella tabella sopra un PPM senza compressione), quindi qualche numero cambia di poco.")

nbText: """
### Quantizzare: da 40 a 10 KB

I 10 mila pesi della rete in `float32` occupano 40 KB. Quantizzati in **int8** (ogni tensore
diventa interi da −127 a 127 più un solo numero di scala, `w ≈ q · s`) ne occupano 10, e
stanno nella pagina come una stringa base64 (`lib/modelRaw.nim`, `lib/modelWb.nim`). Anche le
attivazioni sono interi: la scala di ogni strato è calibrata su 500 ritagli finti (il
99,9° percentile). Così nel browser ogni convoluzione è una somma di prodotti di interi in un
`int32`, con una sola moltiplicazione in virgola per uscita. Sulla foto della scatola le reti
int8 danno **gli stessi risultati** di quelle float (75 e 81 su 81): per una rete così piccola
e problemi così facili la quantizzazione è gratis. Nei modelli grandi di solito costa qualche
punto, ed è lì che servono tecniche come la quantizzazione per canale o l'addestramento
consapevole della quantizzazione (QAT).
"""

nbCode:
  let q = decodeQ(modelWbB64)
  var pesi = 0
  for t in q.q: pesi += t.len
  echo pesi, " pesi int8, scale delle attivazioni: ", q.act
  let ritaglio = cropAt(foto, angoli, 0, 1, gain = boardGain(foto, angoli))   # riga 1, colonna 2: il viola
  let p = softmax(qforward(q, ritaglio))
  echo "riga 1, colonna 2: ", colorName(argmax(p)), " al ", int(p[argmax(p)] * 100), "%"

nbText: """
## Un sudoku con le cifre, a colori

Le schede della scatola finiscono, ma i sudoku con i numeri sono ovunque: app, giornali,
libri. Qui sotto uno **screenshot o una foto** di un sudoku qualunque diventa una scheda a
colori, e il colore di ogni cifra lo scegli tu. Gli esempi sono un'app finta e la sua foto
storta, mossa e calda, scritti in Inter, un font che nessuno dei due lettori ha mai visto.
"""

nbDigits(dataUrl(here / "assets" / "digits-screen.png"), dataUrl(here / "assets" / "digits-photo.jpg"),
  "Il cerchietto colorato accanto a ogni cifra è il colore che prenderà. **Usa come partenza** porta la scheda in Prepara, dove la riga in alto ricontrolla che la soluzione sia una sola.")

nbText: """
Sono gli stessi passi dei pioli, con due differenze:

1. **Trovare la griglia.** Le linee del sudoku sono scure e tutte attaccate tra loro: la
   macchia scura connessa più grande *che non tocca il bordo della foto* (quella che lo tocca
   è il tavolo, o un'ombra) è la griglia. I suoi quattro punti estremi sono gli angoli.
2. **Il ritaglio di ogni casella**, senza le sue linee, diventa una mappa di "inchiostro"
   rispetto alla carta di quella casella. Poco inchiostro: casella vuota. Altrimenti il
   riquadro dell'inchiostro viene ingrandito in un quadrato 16×16, così una cifra piccola,
   grande o spostata diventa sempre la stessa.
3. **Quale cifra.** Qui i due approcci sono più diversi che per i colori:
   - **classico, confronto con i font**: il browser disegna le cifre 1-9 con i font che ha
     (otto famiglie, normale e grassetto), le passa per gli stessi due passi, e ogni casella
     prende la cifra a cui somiglia di più (*template matching*, somiglianza del coseno).
     Niente addestramento, ma conosce solo i font del tuo telefono.
   - **rete**: la stessa architettura da 9.880 pesi dei pioli, addestrata su 30 mila caselle
     disegnate con 17 font (`tools/digitcells.js` le fa disegnare a Chromium; Nim non ha una
     libreria per i font), con linee di griglia, sfocatura e rumore. Riconosce anche le
     caselle vuote (classe 0).
4. **Le regole del sudoku** come ultimo controllo: due cifre uguali che si vedono, o nessuna
   soluzione, vogliono dire che qualcosa è letto male.

Con i due esempi, mentre la pagina veniva costruita, la rete int8:
"""

nbCode:
  let qd = decodeQ(modelDigitsB64)
  for (nome, file, giusta) in [("screenshot", "digits-screen.ppm", "530070000600195000098000060800060003400803001700020006060000280000419005000080079"),
                               ("foto", "digits-photo.ppm", "000260701680070090190004500820100040004602900050003028009300074040050036703018000")]:
    let im = loadPpm(here / "assets" / file)
    let letta = readDigits(im, findGrid(im), drNeural, @[], qd)
    var ok = 0
    for i in 0..80:
      if letta[i] == parseGrid(giusta)[i]: inc ok
    echo nome, ": ", ok, "/81 caselle giuste"

nbText: """
Il lettore classico si prova solo nel browser, perché i suoi modelli sono i font del browser
stesso. Nel Chromium dove ho provato la pagina, sui due esempi legge giuste tutte le cifre
anche lui (le schede risultano con una sola soluzione): per cifre stampate in un font
normale il confronto basta. La differenza verrà con i font strani e, soprattutto, con le cifre
**scritte a mano**: lì i modelli di un font non servono, e la strada è la rete, addestrata su
MNIST (70 mila cifre scritte a mano), dove una rete come questa supera di solito il 98%.
"""

nbText: """
## I modelli piccoli, oggi

La rete qui è piccola apposta, per vedere ogni pezzo. Ma per fare sul serio non serve
scriverla e addestrarla da zero: si parte da un modello **preaddestrato** su milioni di foto,
lo si adatta con poche decine di foto vere (*fine-tuning*, spesso solo l'ultimo strato), lo
si quantizza e lo si esporta in ONNX. Le taglie, a spanne:
"""

var modelli: seq[tuple[cosa, esempi, taglia, qui: string]] = @[
  ("Classificatore minuscolo", "questa pagina: 2 convoluzioni + 2 densi", "10 mila pesi, 10 KB int8", "Cosa c'è in un foro, a griglia già raddrizzata"),
  ("Classificatore mobile preaddestrato", "MobileNetV3-Small, EfficientNet-Lite0", "≈ 2,5–5 milioni, 2,5–5 MB int8", "Lo stesso, ma robusto a luci e pioli mai visti, dopo un fine-tuning sui ritagli veri"),
  ("Rilevatore di punti chiave", "YOLO 'nano' in versione pose, piccole U-Net a mappe di calore", "≈ 3 milioni, 3–6 MB", "Trovare i quattro angoli della tavola in qualunque foto: il pezzo fragile qui"),
  ("Rilevatore di oggetti", "YOLO nano, SSD-MobileNet", "≈ 3 milioni, 3–6 MB", "Trovare ogni piolo come oggetto, anche fuori dalla tavola"),
  ("Segmentazione \"a prompt\"", "MobileSAM, EfficientSAM", "≈ 10 milioni, 10–40 MB", "Ritagliare la tavola con un tocco, senza addestrare niente"),
  ("Visione + linguaggio", "CLIP, OWL-ViT, piccoli VLM", "da 150 MB a qualche GB", "Troppo per questo; utile per \"dimmi cosa vedi\" senza addestramento"),
]
let tabModelli = tabella(modelli):
  optCssTheme()
  optRowStriping()
  tabHeader "Dal più piccolo al più grande", "numeri indicativi"
  colsLabel {"cosa": "Tipo", "esempi": "Esempi", "taglia": "Pesi, peso", "qui": "Cosa farebbe qui"}
nbTable tabModelli

nbText: """
Fino a qualche centinaio di migliaia di pesi, una rete si scrive in Nim come qui e gira in
JavaScript senza fatica. Da qualche milione in su conviene un motore fatto apposta, come
[ONNX Runtime Web]({ortDeploy}) (WebAssembly, o WebGPU dove c'è) o TensorFlow.js, chiamato da
Nim con qualche `importjs`. Si pagano qualche MB di motore più il modello, e si guadagnano
SIMD, thread e GPU. Il piano che seguirei per la tavola vera:

1. **Foto vere**: una decina di foto della tavola piena (81 pioli, nove per colore, posizioni
   note dalla soluzione) sotto luci diverse. Sono 800 ritagli etichettati senza fatica, perché
   l'etichetta la dà il sudoku stesso.
2. **Rete ibrida rifinita** su quei ritagli: probabilmente basta questa da 10 KB.
3. **Angoli con un modello**: se "pixel color legno" sbaglia troppo, un piccolo rilevatore di
   punti chiave addestrato su foto vere e sintetiche (la tavola è un oggetto rigido: si
   generano bene).
4. **Le regole del sudoku come ultimo filtro**, come già adesso: una lettura che ha due
   pioli uguali in vista, o nessuna soluzione, è sbagliata, e l'app chiede di correggerla.
""".fmt

nbText: """
## Si può fare tutto in Nim, nel browser?

Sì, e questa pagina ne è la prova: tutto gira in JavaScript compilato da Nim, circa 380 KB
non compressi per gioco, risolutore, generatore, visione classica e le due reti. La domanda vera è *quando* serve
di più, e cosa conviene usare:
""".fmt

var opzioni: seq[tuple[cosa, come, peso, quando: string]] = @[
  ("Nim → JavaScript (questa pagina)", "`nim js`, `std/dom`, canvas e `getImageData` per i pixel", "≈ 380 KB, tutto compreso", "Logica, solver, visione classica e reti minuscole: per 81 fori basta e avanza"),
  ("Nim → WebAssembly (emscripten)", "`nim c -d:emscripten` + emcc, [tutorial di treeform](" & emscriptenTut & ")", "da ≈ 100 KB", "Elaborare ogni frame del video ad alta risoluzione, o portare codice C"),
  ("Nimony → wasm, senza C", "il backend `nimony w` già usato per l'app AoC", "piccolo, ma sperimentale", "Per gioco: un secondo PoC tutto Nimony"),
  ("OpenCV.js", "contorni, prospettiva, soglie già fatti; si chiama da Nim con `importjs`", "[≈ 6 MB, 2 MB ridotto](" & opencvSize & ")", "Tavole qualunque, sfondi difficili, angoli trovati dai bordi"),
  ("ONNX Runtime Web / TF.js", "un modello preaddestrato (vedi sopra), esportato in ONNX; [solo wasm o WebGPU](" & ortDeploy & ")", "motore alcuni MB + modello", "Modelli da milioni di pesi: trovare la tavola in foto qualunque"),
]
let tabOpzioni = tabella(opzioni):
  optCssTheme()
  optRowStriping()
  tabHeader "Strade per il PoC", "tutte client-only"
  colsLabel {"cosa": "Strada", "come": "Come", "peso": "Peso", "quando": "Quando conviene"}
nbTable tabOpzioni

nbText: """
I progetti noti di "sudoku dalla fotocamera" ([Scott Logic]({scottlogic}),
[sudoku-buster]({buster})) usano OpenCV.js per trovare la griglia più una rete per riconoscere
le **cifre**. Anche questa pagina adesso legge le cifre, nella sezione
[Un sudoku con le cifre, a colori](#un-sudoku-con-le-cifre-a-colori): stessa omografia, una
griglia di linee scure al posto della tavola di legno, e una rete da 10 KB al posto di quella
per i colori.

""".fmt

nbText: """
## Altre idee

Cose che si possono aggiungere, tutte nella stessa pagina e senza server:

- **Tavole per piccoli**: 4×4 con quattro colori e 6×6 con sei, per arrivare al 9×9 un passo
  alla volta. Il solver è lo stesso, cambia solo la misura.
- **Forme oltre ai colori**: cerchio, stella, cuore… per chi confonde rosa e fucsia o per i
  daltonici (il bottone *1-9 Numeri* è già un inizio).
- **Calibrare la fotocamera**: una foto della tavola risolta insegna i nove colori di
  *quella* tavola con *quella* luce (e dà 81 ritagli etichettati per rifinire la rete), e si
  salva nel telefono.
- **Rivedere la partita**: la tavola registra le mosse; alla fine un film della partita, con
  gli errori corretti in rosso.
- **Il colore del giorno**: una scheda nuova ogni giorno, la stessa per tutti (il seme del
  generatore è la data), da confrontare con i nonni.
- **Stampare le schede** come quelle della scatola, con i cerchietti colorati, per giocare
  senza telefono.
- **Spiegare a voce**: l'aiuto letto ad alta voce (sintesi vocale del browser), per chi non
  legge ancora.
- **Inventare schede insieme**: in Prepara la bambina mette i pioli, la pagina dice quando la
  scheda è diventata "buona" (soluzione unica) e la sfida è passarla a papà.
- **Varianti**: diagonali (anche le due diagonali con nove colori diversi), "killer" con
  gruppi da contare, o pioli che si accendono di notte.

## Come è fatta la pagina

Un documento [nimib](https://github.com/pietroppeter/nimib). Il gioco (`lib/app.nim`) è
compilato con `nim js` mentre si costruisce la pagina e incollato dentro; usa gli stessi
`lib/colorsudoku.nim` (regole, risolutore, aiuti, generatore), `lib/vision.nim` (la
lettura classica), `lib/neural.nim` (la rete e la sua versione int8) e `lib/lab.nim` (i
lettori e il laboratorio) che fanno girare i blocchi di codice qui sopra. Le reti le addestra
`tools/train.nim`, la tabella del confronto la fa `tools/compare.nim`; le foto entrano nei
tool come PPM, così non serve nessuna libreria di immagini. La tabella è fatta con
[tabelline](https://pietroppeter.github.io/tabelline/). Il modo revisione (✎ in basso) è
quello di tabelline.
""".fmt

nbNote(nkNim, """
`vision.nim` non conosce il browser: lavora su un `Img` con i byte RGBA, quelli che dà
`getImageData` di un canvas. Lo stesso file, compilato in C, ha un `isMainModule` che legge
una foto in formato PPM e stampa la lettura: è così che l'ho provato sulla foto della
scatola prima di metterlo nella pagina.
""")

for f in ["lib/colorsudoku.nim", "lib/drag.nim", "lib/vision.nim", "lib/neural.nim", "lib/lab.nim", "lib/digits.nim", "tools/train.nim", "tools/nettrain.nim", "tools/train_digits.nim", "tools/digitcells.js", "tools/compare.nim", "tools/ppm.nim", "lib/app.nim", "index.nim", "lib/blocks.nim", "lib/style.nim", "lib/toc.nim", "config.nims", "deps.sh"]:
  nbFile f, folded = true

nbScript compileApp(here / "lib" / "app.nim", getTempDir() / "sudoku-build")

nbSave
addToc(nb.doc.filename)
block:   # the description claude.ai search reads, right after <title>
  var html = readFile(nb.doc.filename)
  let meta = """<meta name="claude:search" content="Un sudoku a colori su una tavola di legno da giocare col dito, con aiuti spiegati, controllo della partenza, animazioni e un generatore di schede. Una fotocamera legge la tavola da una foto, con visione classica e con una piccola rete neurale int8, e un laboratorio confronta i due approcci cambiando luce, buio, mosso e rumore. Tutto scritto in Nim e compilato in JavaScript.">"""
  let at = html.find("</title>")
  if at >= 0 and not html[at .. min(at + 200, html.high)].contains("claude:search"):
    html.insert(meta, at + len("</title>"))
    writeFile(nb.doc.filename, html)
