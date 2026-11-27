# GIE – Generic Inferential Engine

Un motore inferenziale **forward chaining** scritto in Prolog nel 2013 come
progetto d'esame di Intelligenza Artificiale (Università degli Studi di Bari,
Informatica Magistrale), autore Nicola Milella. Rimesso in funzione nel 2026 con
una riga di comando e una pagina web in cui gira direttamente nel browser.

Prolog di suo ragiona all'indietro: parte da una domanda e cerca i fatti che la
dimostrano. GIE fa il contrario: parte dai fatti, applica le regole e accumula
conclusioni finché non c'è più nulla da derivare. In più gestisce:

- **certezza** su fatti e regole (`and` prende il minimo, `or` il massimo, `no`
  il complemento, poi si moltiplica per la certezza della regola);
- **condizioni annidate** `and/or/no`;
- **priorità** fra regole in conflitto, cioè con la stessa testa;
- **domande all'utente** quando a una regola soddisfatta a metà manca un fatto,
  con risposta a «perché me lo chiedi?»;
- **indicizzazione** delle regole, usata anche per le spiegazioni.

## Contenuto

| Cartella | Cosa contiene |
|---|---|
| `originale/` | Il motore com'era nel 2013, con il suo menu. Rispetto ad allora è stato tolto solo il numero di matricola dalle intestazioni ed è stata aggiunta la base di conoscenza di esempio `gie_wifi_kb.pl`. |
| `gie/` | Lo stesso motore con quattro correzioni e un'interfaccia senza menu: è la versione usata dalla riga di comando e dalla pagina web. |
| `index.html` | La pagina dimostrativa: il motore gira nel browser con SWI-Prolog in WebAssembly. |

## Provarlo

Serve [SWI-Prolog](https://www.swi-prolog.org/) (provato con la versione 9.2.9).

### Riga di comando

```sh
swipl gie/gie_cli.pl -- gie/gie_wifi_kb.pl
```

Il motore fa le sue domande una alla volta: `s` per sì (poi chiede quanto ne sei
sicuro, da 0 a 1), `n` per no, `p` per sapere perché lo chiede. Alla fine elenca
le conclusioni con la certezza e la regola che le ha prodotte. Un secondo
argomento facoltativo cambia la soglia oltre la quale una regola incompleta
merita una domanda (0.5 se manca).

### Pagina web

```sh
python3 -m http.server
```

e poi <http://localhost:8000>. La pagina va servita da un server web perché
legge i file del motore dalla cartella `gie/`; aperta come file non funziona.
Fatti e regole si possono modificare prima di avviare l'inferenza.

### Menu originale

```sh
cd originale
swipl gie_start.pl
```

Al prompt di Prolog ogni input termina con un punto:

```prolog
?- start.
1.                    % carica una base di conoscenza
'gie_wifi_kb.pl'.     % il percorso va scritto fra apici
2.                    % avvia l'inferenza
no.                   % non cambiare la soglia; poi risponde yes/no/why alle domande
4.                    % mostra i fatti derivati
0.                    % esce dal menu
```

Gli avvisi «Singleton variables» al caricamento sono innocui. Lo stesso menu
funziona anche in `gie/`.

### Prove automatiche

```sh
swipl -g run_tests -t halt gie/gie_test.pl
```

## Basi di conoscenza

| File | Contenuto |
|---|---|
| `gie_wifi_kb.pl` | Diagnosi di una connessione internet che non va. Scritta nel 2026 per mostrare domande, spiegazioni e priorità. |
| `gie_kb.pl` | Relazioni di parentela: 4 fatti e 5 regole, adatta a seguire a mano il ciclo di inferenza. |
| `gie_SEDUCE_kb.pl` | Interpretazione del linguaggio del corpo, dal progetto SEDUCE di Nunzio Gianfelice: 104 regole. |

### Formalismo

```prolog
fact(Id, Fatto, Certezza).
rule(Id, Testa, Condizione, Priorita, Certezza).
demandable(Fatto).   % fatto che il motore può chiedere all'utente
```

- Gli id sono interi unici; fatti e regole hanno numerazioni separate.
- La certezza è maggiore di 0 e al massimo 1.
- La condizione è sempre un termine `and([...])`, `or([...])` o `no(...)`, anche
  con un solo elemento, e i tre si possono annidare.
- Fra le regole pronte nello stesso ciclo e con la stessa testa scatta prima
  quella a priorità più alta.

## Cosa è cambiato in `gie/` rispetto all'originale

Il motore è lo stesso. `diff -r originale gie` mostra tutto; in sintesi:

**Correzioni**, ognuna commentata nel codice con «corretto nel 2026»:

1. `gie_confl.pl` – la lista delle regole in conflitto veniva ordinata per
   priorità, ma poi si usava quella non ordinata: la priorità non aveva effetto.
2. `gie_confl.pl` – mancava il caso base di `ass_rule/1`, che quindi falliva
   sempre: i gruppi di conflitto restavano in memoria e al ciclo successivo si
   mescolavano con regole di testa diversa.
3. `gie_confl.pl` – quando una conclusione era già nota, la rimozione
   dell'indice falliva per le regole derivate e scartava il resto del gruppo.
   Con la base di parentela l'originale deriva 9 fatti, la versione corretta 14.
4. `gie_expl.pl` – nel calcolo del grado di completamento di un `no(...)` si
   controllava una variabile mai legata.

**Aggiunte**:

- `gie_api.pl` – `gie_run/5` esegue un'inferenza senza menu e restituisce o la
  prossima domanda o le conclusioni con la loro spiegazione. Ogni chiamata
  riparte da zero con le risposte raccolte fin lì, così non resta stato fra una
  chiamata e l'altra.
- `gie_cli.pl`, `gie_test.pl`, `gie_wifi_kb.pl`.
- Due clausole, in `gie_expl.pl` e `gie_forward.pl`, che in modalità senza menu
  prendono risposte e soglia da `gie_api.pl` invece che dalla tastiera.

### File del motore

| File | Ruolo |
|---|---|
| `gie_start.pl` | Menu e punto d'ingresso |
| `gie_forward.pl` | Ciclo principale e motore forward |
| `gie_cond.pl` | Valutazione delle condizioni |
| `gie_confl.pl` | Risoluzione dei conflitti |
| `gie_expl.pl` | Domande all'utente e spiegazioni |
| `gie_indexing.pl` | Indicizzazione delle regole |
| `gie_utility.pl` | Utilità (minimo/massimo, gestione degli id, salvataggio) |

## Limiti noti

- Si carica una base di conoscenza alla volta.
- Senza menu, le relazioni con argomenti mancanti (per esempio `nonno(X, Y)`)
  non vengono chieste all'utente.
- Le regole soddisfatte in parte vengono copiate a ogni fatto che le tocca: con
  104 regole e 21 fatti il motore ne crea alcune centinaia. Va bene per basi di
  decine o poche centinaia di regole.
- La combinazione delle certezze è euristica (minimo e massimo), non
  probabilistica.
