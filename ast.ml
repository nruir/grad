(* ast.ml *)
type id = string

type op = Add | Sub | Mul | Div | Eq | Gt

type expr =
  | Int of int
  | Var of id
  | BinOp of expr * op * expr
  | Input
  | Alloc of expr
  | Ref of id
  | Deref of expr
  | Null
  | Call of expr * expr list

type stmt =
  | Assign of id * expr
  | Store of expr * expr
  | Output of expr
  | If of expr * stmt * stmt option
  | While of expr * stmt
  | Block of stmt list

type func = {
  fname : id;
  params : id list;
  locals : id list;
  body : stmt list;
  ret : expr;
}

type program = func list