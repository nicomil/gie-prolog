%Base di conoscenza dimostrativa (2026): diagnosi di una connessione internet che non va.
%Mostra le quattro capacità del motore: deduzione a catena, certezza che si propaga,
%domande mirate all'utente con spiegazione (why) e priorità fra regole in conflitto.

%fact(id,fatto,certezza): le osservazioni di partenza, cioè il caso da diagnosticare.
%Togliendo il fatto 3 il motore smette di sospettare la linea e cambia le domande che fa.

fact(1,pagine_non_caricano,1).
fact(2,wifi_connesso,0.9).
fact(3,luce_internet_rossa,0.8).

%rule(id,testa,corpo,priorità,certezza)

%ipotesi di primo livello
rule(1,problema_esterno,and([pagine_non_caricano,luce_internet_rossa]),5,0.9).
rule(2,problema_dispositivo,and([pagine_non_caricano,wifi_connesso,altri_dispositivi_navigano]),5,0.9).

%cause: ognuna ha bisogno di un fatto che solo l'utente conosce
rule(3,linea_sospesa,and([problema_esterno,bolletta_scaduta]),5,0.95).
rule(4,guasto_di_zona,and([problema_esterno,vicini_senza_internet]),5,0.8).
rule(5,cavo_difettoso,and([problema_esterno,cavo_allentato]),5,0.7).

%consigli: hanno tutti la stessa testa, quindi vanno in conflitto e scattano in ordine di priorità
rule(6,consiglio(pagare_la_bolletta),and([linea_sospesa]),9,1).
rule(7,consiglio(fissare_il_cavo),and([cavo_difettoso]),7,1).
rule(8,consiglio(attendere_il_ripristino),and([guasto_di_zona]),6,1).
rule(9,consiglio(riavviare_il_dispositivo),and([problema_dispositivo]),4,1).
rule(10,consiglio(chiamare_operatore),or([linea_sospesa,guasto_di_zona]),3,0.8).

%fatti chiedibili all'utente

demandable(altri_dispositivi_navigano).
demandable(bolletta_scaduta).
demandable(vicini_senza_internet).
demandable(cavo_allentato).
