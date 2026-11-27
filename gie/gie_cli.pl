%Riga di comando per GIE (aggiunta nel 2026).
%Uso: swipl gie/gie_cli.pl -- <file della base di conoscenza> [soglia]
%Fa le domande una alla volta: s (sì), n (no), p (perché me lo chiedi).

:-consult('gie_api.pl').
:-initialization(main,main).

main([Kb|Rest]):-
	!,
	(Rest=[T|_]->atom_number(T,Threshold);Threshold=0.5),
	exists_file(Kb),
	loop(Kb,[],Threshold).
main(_):-
	format(user_error,'Uso: swipl gie/gie_cli.pl -- <file della base di conoscenza> [soglia]~n',[]),
	halt(1).

loop(Kb,Answers,Threshold):-
	gie_run(Kb,Answers,Threshold,Result,_),
	step(Result,Kb,Answers,Threshold).

step(done(Conclusions),_,_,_):-
	format('~nConclusioni, nell\'ordine in cui il motore le ha derivate:~n~n',[]),
	forall(member(c(F,Crt,Why),Conclusions),
		   (gie_label(F,L),gie_why_text(Why,W),format('  ~2f  ~s~n        ~s~n',[Crt,L,W]))).
step(ask(Q,Goals),Kb,Answers,Threshold):-
	gie_label(Q,L),
	format('~n~s? [s/n/p] ',[L]),
	read_answer(Line),
	answer(Line,Q,Goals,Answers,Answers1),
	loop(Kb,Answers1,Threshold).

%a fine input si risponde no, così uno script non resta appeso
read_answer(Line):-
	flush_output,
	read_line_to_string(user_input,L0),
	(L0==end_of_file->Line="n";normalize_space(string(Line),L0)).

answer("s",Q,_,Answers,Answers1):-
	!,
	format('Quanto ne sei sicuro, da 0 a 1? [1] ',[]),
	read_answer(Line),
	(number_string(Cnf,Line),Cnf>0,Cnf=<1->true;Cnf=1),
	append(Answers,[Q-yes(Cnf)],Answers1).
answer("p",_,Goals,Answers,Answers):-
	!,
	maplist(gie_label,Goals,Labels),
	atomic_list_concat(Labels,', che serve per sapere: ',Chain),
	format('Serve per sapere: ~w~n',[Chain]).
answer(_,Q,_,Answers,Answers1):-
	append(Answers,[Q-no],Answers1).
