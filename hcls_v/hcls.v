module hcls_v

import x.json2
import ast_hcls

// 1. Enlazamos la librería de Rust
#flag /home/Gherith/Documentos/hcls_v/libhcl_bridge.so
#include "hcl_bridge.h"

// 2. Declaramos las funciones de C
fn C.parse_hcl_to_json(input_ptr &char) &char
fn C.free_hcl_string(ptr &char)

// --- PROCESADORES DE DATOS ---

fn value_processor(value json2.Any) ast_hcls.Value {
    match value {
        string {
            return ast_hcls.Value(ast_hcls.Text{ value: value })
        }
        i64, f64 {
            return ast_hcls.Value(ast_hcls.Number{ value: value })
        }
        bool {
            return ast_hcls.Value(ast_hcls.Bool{ value: value })
        }
        json2.Null {
            return ast_hcls.Value(ast_hcls.Null{})
        }
        []json2.Any {
            mut list := ast_hcls.List{}
            for element in value {
                list.value << value_processor(element)
            }
            return ast_hcls.Value(list)
        }
        map[string]json2.Any {
            mut object := ast_hcls.Object{}
            for key, sub_value in value {
                object.value[key] = value_processor(sub_value)
            }
            return ast_hcls.Value(object)
        }
        else {
            return ast_hcls.Value(ast_hcls.Text{ value: value.str() })
        }
    }
}

fn body_processor(body_json json2.Any) ast_hcls.Body {
    mut new_body := ast_hcls.Body {}
    
    if body_json is map[string]json2.Any {
        is_map := body_json as map[string]json2.Any {}
        
        // Atributos
        if 'attributes' in is_map {
            attrs := is_map['attributes'] or { return new_body }
            if attrs is map[string]json2.Any {
                for k, v in attrs {
                    new_body.attributes[k] = value_processor(v)
                }
            }
        }
        
        // Bloques
        if 'blocks' in is_map {
            blocks := is_map['blocks'] or { return new_body }
            if blocks is []json2.Any {
                for block in blocks  {
                    new_body.blocks << block_processor(block)
                }
            }
        }
    }
    return new_body
}

fn block_processor(block_json json2.Any) ast_hcls.Block {
    mut new_block := ast_hcls.Block{}
    
    if block_json is map[string]json2.Any {
        is_map := block_json as map[string]json2.Any
        
        if 'identifier' in is_map {
            identifier := is_map['identifier'] or { return new_block }
            if identifier is string {
                new_block.block_type = identifier
            }
        }
        
        if 'labels' in is_map {
            labels := is_map['labels'] or { return new_block }
            if labels is []json2.Any {
                for label in labels as []json2.Any {
                    new_block.labels << label.str()
                }
            }
        }
        
        if 'body' in is_map {
            body := is_map['body'] or { return new_block }
            if body is map[string]json2.Any {
                new_block.body = body_processor(body)
            }
        }
    }
    return new_block
}

fn parse_hcls(root_json json2.Any) ast_hcls.Body {
    return body_processor(root_json)
}

pub fn decode(source string) ?ast_hcls.Body {
    result_ptr := C.parse_hcl_to_json(source.str)
    result_str := unsafe { result_ptr.vstring() }
    parsed_json := json2.decode[json2.Any](result_str) or {
        println("Error decodificando el JSON")
        return none
    }
    ast_body := parse_hcls(parsed_json)
    C.free_hcl_string(result_ptr)
    return ast_body
}

pub fn decode_hcl_to_json(source string) !json2.Any {
	result_ptr := C.parse_hcl_to_json(source.str)
	result_str := unsafe { result_ptr.vstring() }
	decode_json := json2.decode[json2.Any](result_str) or {
		return error("Error decoding JSON")
	}
	C.free_hcl_string(result_ptr)
	return decode_json
}

// --- MAIN ---
/*
fn main() {
    hcl_source := '
create "persona" {
  type = "hash"
  fields = {
    nombre = "Ana"
    edad   = 30
  }
}'
    result := decode(hcl_source) or {
        println("Error decodificar JSON")
        return
    }
    println("HCL decodificado: ${result}")
    
    ----------------------
    
    // Llamamos a Rust
    result_ptr := C.parse_hcl_to_json(hcl_source.str)
    result_str := unsafe { result_ptr.vstring() }
    
    println("JSON crudo desde Rust:")
    println(result_str)
    println("---------------------------------")
    
    // Decodificamos
    parsed_json := json2.decode[json2.Any](result_str) or {
        println("Error decodificando el JSON")
        return
    }
    
    // Convertimos a nuestro AST de V
    ast_body := parse_hcls(parsed_json)
    println("AST construido en V:")
    println(ast_body)
    
    // Liberar memoria
    C.free_hcl_string(result_ptr)
}
*/

/*
{
    "attributes": {},
    "blocks":
    [
        {
        "body": {
            "attributes": {
                "fields": {
                    "edad":30,
                    "nombre":"Ana"
                },
                "type":"hash"
            },"blocks":[]
        },
        "identifier":"create",
        "labels":["persona"]
        }
    ]
}*/
