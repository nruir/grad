(* lexer.mll *)
{
open Parser
exception Eof
}

let white = [' ' '\t' '\n' '\r']+
let digit = ['0'-'9']
let id = ['a'-'z' 'A'-'Z' '_'] ['a'-'z' 'A'-'Z' '0'-'9' '_']*

rule token = parse
  | white       { token lexbuf }
  | "//" [^ '\n']* { token lexbuf } (* 한 줄 주석 *)
  
  | digit+ as num  { INT(int_of_string num) }
  
  (* Keywords *)
  | "input"     { INPUT }
  | "output"    { OUTPUT }
  | "alloc"     { ALLOC }
  | "null"      { NULL }
  | "var"       { VAR }    (* TIP 표준 var *)
  | "if"        { IF }
  | "else"      { ELSE }
  | "while"     { WHILE }
  | "return"    { RETURN }
  
  (* Operators *)
  | "+"         { PLUS }
  | "-"         { MINUS }
  | "*"         { TIMES }  (* 곱셈 겸 포인터 *)
  | "/"         { DIV }
  | "=="        { EQ }
  | ">"         { GT }
  | "="         { ASSIGN }
  | "&"         { AMPERE }
  
  (* Symbols *)
  | "("         { LPAREN }
  | ")"         { RPAREN }
  | "{"         { LBRACE }
  | "}"         { RBRACE }
  | ";"         { SEMI }
  | ","         { COMMA }
  
  | id as s     { ID(s) }
  | eof         { EOF }
  | _           { failwith ("Unknown char: " ^ Lexing.lexeme lexbuf) }