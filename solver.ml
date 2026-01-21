(* solver.ml *)

(* --- 1. 타입 정의 --- *)
type typ =
  | TyInt
  | TyPtr of typ
  | TyFun of typ list * typ
  | TyVar of tv ref        (* Union-Find용 노드 *)

and tv =
  | Unbound of int * int   (* level, id *)
  | Link of typ            (* 다른 타입으로의 링크 *)

let current_id = ref 0

(* MakeSet: 새로운 집합(타입 변수) 생성 *)
let fresh_var () =
  incr current_id;
  TyVar (ref (Unbound (0, !current_id)))

(* --- 2. Union-Find Core --- *)

(* Find(x): 경로 압축(Path Compression) 적용 *)
let rec find t =
  match t with
  | TyVar ({ contents = Link parent } as r) ->
      let root = find parent in
      r := Link root; (* Path Compression *)
      root
  | _ -> t

(* Union(x, y): 두 집합을 합침 *)
(* 이미지의 'procedure Union(x, y)'에 해당 *)
let union t1 t2 =
  let root1 = find t1 in
  let root2 = find t2 in
  
  if root1 != root2 then
    match root1, root2 with
    (* 변수끼리 합치는 경우: 한쪽을 다른 쪽에 Link *)
    | TyVar r1, TyVar r2 -> r1 := Link (TyVar r2)
    
    (* 변수와 구체적인 타입을 합치는 경우: 변수가 타입을 가리키게 함 *)
    | TyVar r, other -> r := Link other
    | other, TyVar r -> r := Link other
    
    (* 주의: 둘 다 구체적인 타입(예: int vs ptr)인 경우, 
       Union 함수에서는 처리하지 않고 Unify에서 재귀적으로 처리하거나 에러 *)
    | _, _ -> failwith "Union Error: Cannot union two concrete types directly"

(* --- 3. Unify (Solver) --- *)

(* Unify(t1, t2): 타입 제약 조건 해결 *)
let rec unify t1 t2 =
  let root1 = find t1 in
  let root2 = find t2 in
  
  if root1 == root2 then () 
  else match (root1, root2) with
  (* Case 1: 둘 다 타입 변수인 경우 -> Union *)
  | TyVar _, TyVar _ -> 
      union root1 root2

  (* Case 2 & 3: 하나만 타입 변수인 경우 -> Union *)
  | TyVar _, _ 
  | _, TyVar _ -> 
      union root1 root2

  (* Case 4: 둘 다 같은 생성자(Constructor)를 가진 경우 -> 재귀적 Unify *)
  
  (* 4-1. 포인터: ^T1 == ^T2 *)
  | TyPtr sub1, TyPtr sub2 ->
      (* 부모는 이미 같다고 가정하고 내부를 봅니다. 하지만 구현상 
         Union-Find 구조 유지를 위해 Union을 먼저 호출할 수도 있으나,
         구조적 동등성을 위해 내부를 Unify 합니다. *)
      unify sub1 sub2

  (* 4-2. 함수: (A)->B == (C)->D *)
  | TyFun (args1, ret1), TyFun (args2, ret2) ->
      if List.length args1 <> List.length args2 then
        failwith "Type Error: Argument length mismatch"
      else (
        List.iter2 unify args1 args2;
        unify ret1 ret2
      )

  (* 4-3. Int *)
  | TyInt, TyInt -> ()

  (* Case 5: 실패 (Mismatch) *)
  | _ -> failwith "Type Error: Unification Failure"

(* --- 4. 결과 출력용 (Mu Type 변환) --- *)
(* 내부 그래프 타입을 사람이 읽기 좋은 문자열로 변환 *)
module Printer = struct
  type syntax_type =
    | SInt
    | SPtr of syntax_type
    | SFun of syntax_type list * syntax_type
    | SVar of string
    | SMu of string * syntax_type

  let finalize t =
    let name_map = Hashtbl.create 10 in
    let visited = Hashtbl.create 10 in
    let counter = ref 0 in
    let new_name () = let n = !counter in incr counter; "t" ^ string_of_int n in

    let rec convert t =
      let root = find t in
      if Hashtbl.mem visited root then (
        if not (Hashtbl.mem name_map root) then
          Hashtbl.add name_map root (new_name ());
        SVar (Hashtbl.find name_map root)
      ) else (
        Hashtbl.add visited root true;
        let res = match root with
          | TyInt -> SInt
          | TyPtr sub -> SPtr (convert sub)
          | TyFun (as_, r) -> SFun (List.map convert as_, convert r)
          | TyVar _ -> SInt
        in
        Hashtbl.remove visited root;
        match Hashtbl.find_opt name_map root with
        | Some name -> SMu (name, res)
        | None -> res
      )
    in
    convert t

  let rec to_string st =
    match st with
    | SInt -> "int"
    | SPtr t -> "↑" ^ to_string t
    | SFun (args, ret) -> 
        let a = String.concat ", " (List.map to_string args) in 
        Printf.sprintf "(%s) -> %s" a (to_string ret)
    | SVar s -> s
    | SMu (s, t) -> Printf.sprintf "µ%s.%s" s (to_string t)
end