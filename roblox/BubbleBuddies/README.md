# 🫧 Bubble Buddies: gioco Roblox per bambini dai 6 anni in su

Un **simulator** colorato e semplice: soffi bolle, le vendi per monete, compri
bacchette e barattoli più grandi, schiudi uova piene di animaletti che ti seguono
e sblocchi nuovi mondi. Si gioca con **un dito solo** e funziona su telefono,
tablet, PC e console.

## Perché può diventare virale

| Ingrediente | Come c'è nel gioco |
|---|---|
| **Ciclo semplicissimo** (tocca → vendi → compra) | Un pulsante enorme "SOFFIA!", e quando il barattolo è pieno una freccia verde ti porta al punto vendita |
| **Animaletti da collezionare** | 22 animali in 6 rarità, che ti seguono nel mondo e si mettono da soli se sono migliori |
| **Momenti "WOW" da registrare** | Uovo che trema, flash, coriandoli; tutto il server vede l'annuncio quando trovi un Leggendario |
| **Motivi per tornare** | Premio giornaliero con serie di giorni, regalo ogni 5 minuti, forziere in cima all'obby ogni 15 minuti |
| **Progressione lunga** | 10 bacchette, 10 barattoli, 4 mondi (x1, x3, x8, x25), Rinascite infinite con moltiplicatore permanente |
| **Codici da condividere** | `BUBBLES`, `POP`, `FRIENDS`, `BUBBLEKING` (animale segreto Mitico). Mettili nella descrizione del gioco, su TikTok e YouTube |
| **Classifica globale** | Tabellone "TOP BUBBLES" nel mondo + classifica dei giocatori del server |
| **Sicuro per i piccoli** | Nessun pericolo né morte (l'obby non ha blocchi che uccidono), nessuna violenza, nessun acquisto a sorpresa con soldi veri, probabilità delle uova sempre visibili |
| **Due lingue** | Inglese per tutto il mondo e italiano automatico se il Roblox del giocatore è in italiano |

## Come aprirlo in Roblox Studio (2 minuti)

1. Installa **Roblox Studio** da <https://create.roblox.com>.
2. Apri il file **`BubbleBuddies.rbxlx`** (doppio clic, oppure *File → Open from File*).
3. Premi **▶ Play**. La mappa (4 mondi, obby, negozio, uova, classifica) si costruisce da sola.

> Per salvare i progressi anche in Studio: *File → Game Settings → Security →
> Enable Studio Access to API Services* (bisogna prima pubblicare il gioco).
> Senza questa opzione il gioco funziona lo stesso, ma mostra "non possiamo salvare".

### Con Rojo (per chi programma)

```bash
rojo serve          # usa default.project.json
python3 tools/build_rbxlx.py   # rigenera BubbleBuddies.rbxlx dopo le modifiche
```

## Pubblicare

1. In Studio: *File → Publish to Roblox*.
2. In *Creator Dashboard → il tuo gioco*:
   - **Questionario di maturità**: rispondi onestamente (il gioco non ha
     violenza, sangue, paura né chat aggiuntiva) → risulterà adatto a tutti.
   - **Genere**: Simulator. **Dispositivi**: tutti (telefono, tablet, computer, console).
   - Rendi il gioco **Pubblico**.
3. Metti un'**icona** e **3 miniature** luminose: un bambino sorridente con una
   bolla gigante e animaletti. Testo grande, poche parole: *"HATCH PETS! 🫧"*.

## Piano per farlo crescere

1. **Titolo con aggiornamento**: `[🐉 UPDATE 1] Bubble Buddies 🫧`. Cambia
   l'emoji e il numero a ogni aggiornamento: Roblox premia i giochi aggiornati.
2. **Un aggiornamento ogni settimana o due**: nuovo uovo, nuovo animale, nuovo
   codice. Tutto si aggiunge in `src/shared/Config.lua`, senza toccare altro.
3. **Video brevi** (TikTok, YouTube Shorts) del momento in cui esce un Leggendario.
4. **Gruppo Roblox** con un codice esclusivo per i membri.
5. **Sponsor/Ads** di Roblox con poco budget nei primi giorni, per far partire i
   numeri (giocatori contemporanei e minuti di gioco sono ciò che l'algoritmo guarda).

## Guadagnare in modo corretto per i bambini (opzionale)

Il gioco è completo e giusto **senza pagare**: anche l'auto-soffio è gratis.
Idee di Game Pass che non rovinano il gioco agli altri:

- **2x Bolle** e **+2 posti animali**: comodità, non obblighi.
- **Animale VIP** cosmetico o **scia di bolle colorata**.

Da evitare con un pubblico di 6 anni: uova comprate con Robux (sono "scatole a
sorpresa"; se le aggiungi, Roblox richiede di mostrare le probabilità), pop-up
di acquisto insistenti e vantaggi enormi solo a pagamento.

## Personalizzare

Tutto si cambia in **`src/shared/Config.lua`**:

- `Config.Wands` / `Config.Bottles`: prezzi e potenza.
- `Config.Pets` e `Config.Eggs`: animali, colori, rarità, probabilità.
- `Config.Zones`: mondi, moltiplicatori, prezzi.
- `Config.Codes`: aggiungi codici nuovi (in MAIUSCOLO).
- Lingue: `src/shared/Lang.lua` (copia la tabella `en` per aggiungerne una).

Vuoi disegnare tu la mappa? Premi Play, copia `Workspace.World`, ferma il gioco
e incollala in Workspace: il gioco userà la tua mappa invece di crearne una
(basta tenere i tag `SellPad`, `Coin`, `Gate`, `ZoneSpawn` e gli attributi `Zone`).

## Struttura

```
src/shared   → ReplicatedStorage.Shared       (Config, Formulas, Lang, Util)
src/server   → ServerScriptService.Server     (Main, DataService, WorldBuilder, PetService, Leaderboard)
src/client   → StarterPlayerScripts.Client    (Main, UIKit, Effects)
```

Il server decide tutto (monete, uova, acquisti, con controlli anti-trucco);
il client mostra soltanto l'interfaccia e gli effetti.
