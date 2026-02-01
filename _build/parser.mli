
(* The type of tokens. *)

type token = 
  | WHILE
  | VAR
  | TIMES
  | SEMI
  | RPAREN
  | RETURN
  | RBRACE
  | PLUS
  | OUTPUT
  | NULL
  | MINUS
  | LPAREN
  | LBRACE
  | INT of (int)
  | INPUT
  | IF
  | ID of (string)
  | GT
  | EQ
  | EOF
  | ELSE
  | DOT
  | DIV
  | COMMA
  | COLON
  | ASSIGN
  | AMPERSAND
  | ALLOC

(* This exception is raised by the monolithic API functions. *)

exception Error

(* The monolithic API. *)

val program: (Lexing.lexbuf -> token) -> Lexing.lexbuf -> (Ast.program)
