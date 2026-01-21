(* analyzer.ml *)
open Ast
open Solver

type env = (id, typ) Hashtbl.t

(* [[E]] = T 규칙 적용 *)
let rec analyze_expr (env : env) (e : expr) : typ =
  match e with
  | Int _ -> TyInt
  | Input -> TyInt
  | Var x -> (try Hashtbl.find env x with Not_found -> failwith ("Undefined: " ^ x))
  
  | BinOp (e1, _, e2) ->
      unify (analyze_expr env e1) TyInt;
      unify (analyze_expr env e2) TyInt;
      TyInt

  | Alloc e_sub -> 
      (* [[alloc E]] = ^[[E]] *)
      TyPtr (analyze_expr env e_sub)

  | Ref x -> 
      (* [[&X]] = ^[[X]] *)
      TyPtr (Hashtbl.find env x)

  | Deref e_sub ->
      (* [[*E]] 유도: [[E]] == ^alpha *)
      let t_e = analyze_expr env e_sub in
      let alpha = fresh_var () in
      unify t_e (TyPtr alpha);
      alpha

  | Null -> 
      TyPtr (fresh_var ())

  | Call (func_expr, args) ->
      let t_func = analyze_expr env func_expr in
      let t_args = List.map (analyze_expr env) args in
      let t_ret = fresh_var () in
      unify t_func (TyFun (t_args, t_ret));
      t_ret

(* Statement 분석 *)
let rec analyze_stmt (env : env) (s : stmt) =
  match s with
  | Assign (x, e) -> 
      unify (Hashtbl.find env x) (analyze_expr env e)
  
  | Store (e1, e2) -> 
      (* *E1 = E2 implies [[E1]] == ^[[E2]] *)
      let t1 = analyze_expr env e1 in
      let t2 = analyze_expr env e2 in
      unify t1 (TyPtr t2)

  | Output e -> unify (analyze_expr env e) TyInt
  | If (c, s1, s2) -> 
      unify (analyze_expr env c) TyInt; 
      analyze_stmt env s1; 
      (match s2 with Some s -> analyze_stmt env s | None -> ())
  | While (c, s) -> 
      unify (analyze_expr env c) TyInt; 
      analyze_stmt env s
  | Block ss -> List.iter (analyze_stmt env) ss

(* 전체 프로그램 분석 *)
let run (prog : program) =
  let global_env = Hashtbl.create 20 in
  
  (* 1. 함수 시그니처 등록 *)
  List.iter (fun f ->
    let t_ps = List.map (fun _ -> fresh_var ()) f.params in
    let t_ret = fresh_var () in
    Hashtbl.add global_env f.fname (TyFun (t_ps, t_ret))
  ) prog;

  (* 2. 바디 분석 *)
  List.iter (fun f ->
    let env = Hashtbl.copy global_env in
    let (t_ps, t_ret) = match Hashtbl.find global_env f.fname with 
      | TyFun (ps, r) -> (ps, r) | _ -> failwith "Bug" in
    
    (* 파라미터 및 로컬 변수 등록 *)
    List.iter2 (fun n t -> Hashtbl.add env n t) f.params t_ps;
    List.iter (fun n -> Hashtbl.add env n (fresh_var ())) f.locals;

    List.iter (analyze_stmt env) f.body;
    unify t_ret (analyze_expr env f.ret);

    Printf.printf "Function %s : %s\n" f.fname 
      (Solver.Printer.to_string (Solver.Printer.finalize (Hashtbl.find global_env f.fname)))
  ) prog