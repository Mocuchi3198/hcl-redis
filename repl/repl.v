module repl

import os
import parser
import translator
import client
import types

pub fn run(mut cli client.Client) {
    println('hcl-redis REPL')
    println('Escribe HCL. Usa .help para ayuda, .exit para salir.')
    println('')
    
    mut buffer := ''
    
    for {
        // Prompt según si estamos dentro de un bloque
        prompt := if buffer.len == 0 { '> ' } else { '  ' }
        print(prompt)
        
        line := os.input('')
        
        trim := line.trim_space()
        
        // Comandos especiales (solo fuera de bloques)
        if buffer.len == 0 {
            if trim == '' {
                continue
            }
            if trim == '.exit' {
                break
            }
            if trim == '.help' {
                show_help()
                continue
            }
            if trim == '.clear' {
                buffer = ''
                println('Buffer limpiado.')
                continue
            }
        }
        
        buffer += line + '\n'
        
        // Si no está balanceado, seguir acumulando
        if !balanced(buffer) {
            continue
        }
        
        // Parsear y ejecutar
        content := buffer
        buffer = ''
        
        doc := parser.parse_string(content) or {
            println('Error: ${err}')
            continue
        }
        
        translator.translator(doc, fn [mut cli] (cmd translator.CommandRedis) ! {
            cli.execute(cmd)!
        }) or {
            println('Error: ${err}')
        }
    }
}

fn balanced(text string) bool {
    mut count := 0
    for c in text {
        if c == `{` {
            count++
        } else if c == `}` {
            count--
        }
    }
    return count == 0
}

fn show_help() {
    println('
Bloques disponibles:

  create "<nombre>" {
    type   = "string" | "hash" | "list" | "set"
    value  = "..."           # para string
    fields = { ... }         # para hash
    values = [ ... ]         # para list o set
  }

  assign "<nombre>" {
    fields = { campo = "valor" }
  }

  add "<nombre>" {
    values = ["a", "b", "c"]
  }

  get {
    name  = "<nombre>"
    field = "<campo>"        # opcional, solo para hash
  }

  delete {
    name  = "<nombre>"
    field = "<campo>"        # opcional, solo para hash
  }

Comandos del REPL:

  .help    Muestra esta ayuda
  .clear   Limpia el buffer actual
  .exit    Sale del REPL
')
}
