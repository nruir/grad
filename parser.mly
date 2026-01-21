/* parser.mly */
%{
open Ast
%}

%token <int> INT
%token <string> ID
%token PLUS MINUS DIV EQ GT  /* MUL 삭제됨 */
%token INPUT ALLOC NULL OUTPUT
%token IF ELSE WHILE RETURN VAR
%token ASSIGN AMPERE TIMES LPAREN RPAREN LBRACE RBRACE SEMI COMMA
%token EOF

/* 우선순위 설정 (매우 중요) */
%nonassoc GT EQ
%left PLUS MINUS
%left TIMES DIV      /* 곱셈(TIMES)과 나눗셈은 같은 우선순위 */
%right ALLOC AMPERE 
%nonassoc UPREC      /* 포인터(*p)를 위한 가장 높은 우선순위 */

%start program
%type <Ast.program> program

%%

program:
  | funcs EOF { $1 }
  ;

funcs:
  | func funcs { $1 :: $2 }
  | func       { [$1] }
  ;

func:
  | ID LPAREN arg_list RPAREN LBRACE var_decls stmts RETURN expr SEMI RBRACE
    { { fname = $1; params = $3; locals = $6; body = $7; ret = $9 } }
  ;

arg_list:
  | /* empty */ { [] }
  | ne_arg_list { $1 }
  ;

ne_arg_list:
  | ID                   { [$1] }
  | ID COMMA ne_arg_list { $1 :: $3 }
  ;

var_decls:
  | /* empty */ { [] }
  | VAR ne_arg_list SEMI var_decls { $2 @ $4 } 
  ;

stmts:
  | /* empty */ { [] }
  | stmt stmts  { $1 :: $2 }
  ;

stmt:
  | ID ASSIGN expr SEMI
      { Assign($1, $3) }
  | TIMES expr ASSIGN expr SEMI
      { Store($2, $4) }
  | OUTPUT expr SEMI
      { Output($2) }
  | IF LPAREN expr RPAREN LBRACE stmts RBRACE
      { If($3, Block($6), None) }
  | IF LPAREN expr RPAREN LBRACE stmts RBRACE ELSE LBRACE stmts RBRACE
      { If($3, Block($6), Some(Block($10))) }
  | WHILE LPAREN expr RPAREN LBRACE stmts RBRACE
      { While($3, Block($6)) }
  ;

expr:
  | INT                     { Int($1) }
  | ID                      { Var($1) }
  | INPUT                   { Input }
  | NULL                    { Null }
  | expr PLUS expr          { BinOp($1, Add, $3) }
  | expr MINUS expr         { BinOp($1, Sub, $3) }
  
  /* [수정됨] MUL 대신 TIMES 사용 */
  | expr TIMES expr         { BinOp($1, Mul, $3) } 
  | expr DIV expr           { BinOp($1, Div, $3) }
  
  | expr EQ expr            { BinOp($1, Eq, $3) }
  | expr GT expr            { BinOp($1, Gt, $3) }
  | ALLOC expr              { Alloc($2) }
  | AMPERE ID               { Ref($2) }
  
  /* [수정됨] 포인터 역참조: 우선순위를 높이기 위해 %prec 사용 */
  | TIMES expr %prec UPREC  { Deref($2) }
  
  | ID LPAREN call_args RPAREN { Call(Var($1), $3) } 
  | LPAREN expr RPAREN      { $2 }
  | LPAREN expr RPAREN LPAREN call_args RPAREN { Call($2, $5) } 
  ;

call_args:
  | /* empty */          { [] }
  | ne_expr_list         { $1 }
  ;

ne_expr_list:
  | expr                   { [$1] }
  | expr COMMA ne_expr_list { $1 :: $3 }
  ;