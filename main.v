module main

import os
import parser
import translator
import client
import repl

fn main() {
    println('Hola hcl-redis')

    if os.args.len < 2 {
        println('Uso: hcl-redis apply <archivo.hcl>')
        exit(1)
    }

    command := os.args[1]
    mut addr := '127.0.0.1:6379'

    if command == 'apply' && os.args.len >= 4 {
        addr = os.args[3]
    } else if command == 'repl' && os.args.len >= 3 {
        addr = os.args[2]
    }

    mut cli := client.new_client(addr)
    defer {
        cli.close() or {}
    }

    match command {
        'apply' {
            if os.args.len < 3 {
                println('Uso: hcl-redis apply <archivo.hcl> [addr]')
                exit(1)
            }
            file := os.args[2]
            doc := parser.parse_file(file) or {
                println('Error al parsear: ${err}')
                exit(1)
            }
            translator.translator(doc, fn [mut cli] (cmd translator.CommandRedis) ! {
                cli.execute(cmd)!
            }) or {
                println('Error: ${err}')
                exit(1)
            }
            println('OK')
        }
        'repl' {
            // TODO: aquí irá el REPL cuando lo tengas
            //println('I oew you the REPL')
            repl.run(mut cli)
        }
        else {
            println('Comando desconocido: ${command}')
            exit(1)
        }
    }
}
