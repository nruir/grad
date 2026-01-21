(* main.ml - 이 파일은 OCaml 문법이어야 합니다 *)
let () =
  if Array.length Sys.argv < 2 then (
    Printf.printf "Usage: %s <filename.tip>\n" Sys.argv.(0);
    exit 1
  );
  
  let filename = Sys.argv.(1) in
  let channel = open_in filename in
  let lexbuf = Lexing.from_channel channel in

  try
    let ast = Parser.program Lexer.token lexbuf in
    close_in channel;
    
    Printf.printf "Parsed successfully! Analyzing types...\n";
    Printf.printf "========================================\n";
    
    Analyzer.run ast;
    
    Printf.printf "========================================\n";

  with
  | Sys_error msg -> 
      Printf.eprintf "File error: %s\n" msg
  | Parsing.Parse_error ->
      Printf.eprintf "Syntax error at offset %d\n" (Lexing.lexeme_start lexbuf)
  | Failure msg ->
      Printf.eprintf "Analysis Error: %s\n" msg