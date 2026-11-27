%Prove del motore attraverso gie_api.pl.
%Uso: swipl -g run_tests -t halt gie/gie_test.pl

:-consult('gie_api.pl').
:-use_module(library(plunit)).

kb(Name,Path):-
	source_file(kb(_,_),This),
	file_directory_name(This,Dir),
	directory_file_path(Dir,Name,Path).

run(Name,Answers,Result):-kb(Name,Kb),gie_run(Kb,Answers,0.5,Result,_).

tutte([altri_dispositivi_navigano-no,bolletta_scaduta-yes(0.9),
	   vicini_senza_internet-no,cavo_allentato-yes(0.6)]).

:-begin_tests(gie).

test(prima_domanda,Q==altri_dispositivi_navigano):-
	run('gie_wifi_kb.pl',[],ask(Q,_)).

test(perche_della_domanda,Goals==[linea_sospesa,consiglio(chiamare_operatore),consiglio(pagare_la_bolletta)]):-
	run('gie_wifi_kb.pl',[altri_dispositivi_navigano-no,cavo_allentato-no,vicini_senza_internet-no],
		ask(bolletta_scaduta,Goals)).

test(tutti_no,Fs==[problema_esterno]):-
	run('gie_wifi_kb.pl',[altri_dispositivi_navigano-no,bolletta_scaduta-no,
						  vicini_senza_internet-no,cavo_allentato-no],done(Cs)),
	findall(F,member(c(F,_,_),Cs),Fs).

%and prende il minimo, poi si moltiplica per la certezza della regola
test(certezza):-
	tutte(A),run('gie_wifi_kb.pl',A,done(Cs)),
	memberchk(c(linea_sospesa,Crt,by(3,_)),Cs),
	abs(Crt-0.72*0.95)<1.0e-9.

%i consigli hanno la stessa testa: scattano in ordine di priorità 9, 7, 3
test(priorita,Fs==[pagare_la_bolletta,fissare_il_cavo,chiamare_operatore]):-
	tutte(A),run('gie_wifi_kb.pl',A,done(Cs)),
	findall(F,member(c(consiglio(F),_,_),Cs),Fs).

%due esecuzioni di fila danno lo stesso esito: lo stato viene azzerato
test(ripetibile,R1==R2):-
	tutte(A),run('gie_wifi_kb.pl',A,R1),run('gie_kb.pl',[],_),run('gie_wifi_kb.pl',A,R2).

test(parentela,N==14):-
	run('gie_kb.pl',[],done(Cs)),length(Cs,N).

test(seduce,N==12):-
	run('gie_SEDUCE_kb.pl',[],done(Cs)),length(Cs,N).

:-end_tests(gie).
