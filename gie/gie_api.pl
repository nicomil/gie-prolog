%Interfaccia senza menu per GIE (aggiunta nel 2026): la usano la riga di comando
%(gie_cli.pl) e la pagina web (index.html). Il motore del 2013 resta quello di gie_forward.pl.
%
%Il motore si ferma a metà inferenza per fare domande. Qui invece ogni chiamata riparte da
%zero con le risposte raccolte fin lì: alla prima domanda senza risposta l'inferenza si
%interrompe e la domanda torna a chi ha chiamato, che la pone e richiama con una risposta in più.

:-style_check(-singleton).
:-consult('gie_start.pl').

:-dynamic gie_headless/0.
:-dynamic gie_answer/2.
:-dynamic used_fact/3.
:-dynamic maxinitialidr/1.
:-dynamic maxinitialidf/1.

%gie_run(+Kb, +Risposte, +Soglia, -Esito, -Log)
%Risposte: lista di Fatto-no oppure Fatto-yes(Certezza)
%Esito: ask(Fatto, ServePer) oppure done(Conclusioni), con Conclusioni lista di
%       c(Fatto, Certezza, Perche) nell'ordine in cui il motore le ha derivate
%Log: quello che il motore avrebbe scritto a video
gie_run(Kb,Answers,Threshold,Result,Log):-
	gie_reset,
	retractall(min_threshold(_)),
	assert(min_threshold(Threshold)),
	forall(member(F-A,Answers),assertz(gie_answer(F,A))),
	load_files(Kb,[silent(true)]),
	assert(gie_headless),
	with_output_to(string(Log),
		catch((initialrules,initialfacts,initindexing,mainloop,Stop=done),
			  gie_ask(R,Q),
			  Stop=ask(R,Q))),
	retractall(gie_headless),
	gie_result(Stop,Result).

%riporta la memoria di lavoro allo stato di un motore appena avviato
gie_reset:-
	retractall(gie_headless),
	retractall(gie_answer(_,_)),
	forall(member(N/A,[fact/3,used_fact/3,rule/5,frule/5,used_rule/5,irule/3,verified/2,
					   idf/1,idr/1,confl/1,fireset/1,initrules/1,initfacts/1,
					   maxinitialidr/1,maxinitialidf/1,min_threshold/1,demandable/1]),
		   (functor(H,N,A),retractall(H))),
	assert(idf([])),
	assert(idr([])),
	assert(fireset([])),
	assert(initrules([])),
	assert(initfacts([])),
	assert(min_threshold(0.5)).

%chiamata dal motore (gie_expl.pl) al posto della domanda da tastiera
gie_headless_ask(_,F):-fact(_,F,_),!.
gie_headless_ask(_,F):-used_fact(_,F,_),!.
%shortcut: le relazioni con argomenti mancanti non vengono chieste; servirebbe far scrivere il termine a chi risponde
gie_headless_ask(_,F):-not(ground(F)),!.
gie_headless_ask(_,F):-gie_answer(F,no),!.
gie_headless_ask(_,F):-gie_answer(F,yes(Cnf)),!,asserting(F,0,0,Cnf,1,2).
gie_headless_ask(R,F):-throw(gie_ask(R,F)).

gie_result(ask(R,Q),ask(Q,Goals)):-
	gie_useful_for(R,[],Chain),
	Goals=[R|Chain].
gie_result(done,done(Conclusions)):-
	maxinitialidf(Max),
	findall(c(F,Crt,Why),
			(used_fact(Idf,F,Crt),Idf>Max,gie_why(F,Why)),
			Conclusions).

%a cosa serve sapere R: le teste delle regole che lo hanno fra le condizioni, e così via a salire
gie_useful_for(R,Seen,Chain):-
	initrules(Init),
	findall(Idr-H,
			(member(Idr,Init),not(member(Idr,Seen)),copy_term(R,R1),rule(Idr,H,C,_,_),memb(R1,C)),
			Next),
	gie_useful_for_(Next,Seen,Chain).

gie_useful_for_([],_,[]).
gie_useful_for_([Idr-H|T],Seen,[H|Chain]):-
	gie_useful_for(H,[Idr|Seen],Up),
	gie_useful_for_(T,[Idr|Seen],Rest),
	append(Up,Rest,Chain).

%perché F è stato concluso: asked se lo ha detto l'utente, altrimenti by(IdRegola, Condizione)
%dove al posto di ogni fatto usato c'è la coppia Fatto-Certezza
gie_why(F,by(Idr,Expl)):-
	used_rule(_,F,Cond,P,Crt),
	initrules(Init),
	member(Idr,Init),
	rule(Idr,F,C0,P,Crt),
	gie_expl_cond(C0,Cond,Expl),
	!.
gie_why(_,asked).

%sovrappone la condizione scritta nella regola a quella che il motore ha riempito di certezze
gie_expl_cond(T,N,T-N):-number(N),!.
gie_expl_cond(and(L0),and(L),and(E)):-!,maplist(gie_expl_cond,L0,L,E).
gie_expl_cond(or(L0),or(L),or(E)):-!,maplist(gie_expl_cond,L0,L,E).
gie_expl_cond(no(T0),no(T),no(E)):-!,gie_expl_cond(T0,T,E).
gie_expl_cond(T,T,T).

%----------------------testo leggibile, usato sia dalla riga di comando sia dalla pagina web----------------------

%luce_internet_rossa -> "luce internet rossa"
gie_label(T,S):-
	copy_term(T,T1),
	numbervars(T1,0,_),
	format(string(S0),'~W',[T1,[numbervars(true)]]),
	split_string(S0,"_","",Parts),
	atomic_list_concat(Parts,' ',A),
	atom_string(A,S).

gie_why_text(asked,"risposta dell'utente").
gie_why_text(by(Idr,Expl),S):-
	gie_cond_text(Expl,C),
	format(string(S),'regola ~w: ~s',[Idr,C]).

gie_cond_text(T-N,S):-!,gie_label(T,L),format(string(S),'~s (~2f)',[L,N]).
gie_cond_text(and(L),S):-!,gie_list_text(L,' e ',S).
gie_cond_text(or(L),S):-!,gie_list_text(L,' oppure ',S).
gie_cond_text(no(T),S):-!,gie_cond_text(T,S0),format(string(S),'non ~s',[S0]).
gie_cond_text(T,S):-gie_label(T,L),format(string(S),'~s (non noto)',[L]).

gie_list_text(L,Sep,S):-
	maplist(gie_cond_text,L,Parts),
	atomic_list_concat(Parts,Sep,A),
	format(string(S),'[~w]',[A]).

%----------------------ingresso per la pagina web: testo in entrata, dict in uscita----------------------

%gie_web(+TestoKb, +TestoRisposte, +Soglia, -Dict)
%TestoRisposte è una lista Prolog scritta come testo, es. "[bolletta_scaduta-no,cavo_allentato-yes(0.6)]"
gie_web(KbText,AnswersText,Threshold,Out):-
	catch(gie_web_(KbText,AnswersText,Threshold,Out),
		  E,
		  (gie_error_text(E,M),Out=_{status:"error",message:M})).

gie_error_text(error(syntax_error(What),stream(_,Line,_,_)),M):-
	!,
	format(string(M),'Errore di sintassi alla riga ~w: ~w',[Line,What]).
gie_error_text(E,M):-term_string(E,M).

gie_web_(KbText,AnswersText,Threshold,Out):-
	gie_check_syntax(KbText),
	term_string(Answers,AnswersText),
	current_prolog_flag(tmp_dir,Dir),
	directory_file_path(Dir,'gie_web_kb.pl',Path),
	setup_call_cleanup(open(Path,write,S),write(S,KbText),close(S)),
	gie_run(Path,Answers,Threshold,Result,Log),
	gie_web_result(Result,Log,Out).

%load_files segnala gli errori di sintassi senza fermarsi: qui si leggono i termini prima, per poterli riferire
gie_check_syntax(Text):-
	setup_call_cleanup(open_string(Text,S),
					   (repeat,read_term(S,T,[]),T==end_of_file,!),
					   close(S)).

gie_web_result(ask(Q,Goals),Log,_{status:"ask",key:Key,question:Label,why:Why,log:Log}):-
	format(string(Key),'~q',[Q]),
	gie_label(Q,Label),
	maplist(gie_label,Goals,Why).
gie_web_result(done(Cs),Log,_{status:"done",conclusions:List,log:Log}):-
	findall(_{fact:L,certainty:Crt,why:W,asked:Asked},
			(member(c(F,Crt,Why),Cs),gie_label(F,L),gie_why_text(Why,W),(Why==asked->Asked=1;Asked=0)),
			List).
