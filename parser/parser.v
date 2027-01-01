module parser

import hcls_v
import types
import x.json2
import os

pub fn parse_string(content string) !types.Document {
    // 1. Parsear el HCL a JSON con el puente de Rust
    root := hcls_v.decode_hcl_to_json(content) or {
    	return error("Error: decode_hcl_to_json | ${err}")
    }
    
    // 2. Decodificar el JSON a un mapa dinámico
    /*root := json2.decode[json2.Any](json_str) or {
        return error('Error decodificando JSON: ${err}')
    }*/
    
    root_map := root.as_map()
    blocks_any := root_map['blocks'] or { return types.Document{} }
    blocks := blocks_any.as_array()
    
    mut doc := types.Document{}
    
    // 3. Recorrer los bloques y clasificarlos
    for block in blocks {
        block_map := block.as_map()
        identifier := block_map['identifier'] or { continue }.str()
        labels := block_map['labels'] or { continue }.as_array()
        body := block_map['body'] or { continue }.as_map()
        attrs := body['attributes'] or { continue }.as_map()
        
        match identifier {
            'create' {
                doc.create << map_to_create(labels, attrs)!
            }
            'assign' {
                doc.assign << map_to_assign(labels, attrs)!
            }
            'add' {
                doc.add << map_to_add(labels, attrs)!
            }
            'get' {
                doc.get << map_to_get(attrs)!
            }
            'delete' {
                doc.delete << map_to_delete(attrs)!
            }
        }
    }
    
    return doc
}

fn map_to_create(labels []json2.Any, attrs map[string]json2.Any) !types.Create {
    // El nombre viene en el primer label
    name := if labels.len > 0 { labels[0].str() } else { '' }
    
    // Tipo (atributo "type")
    t_type := attrs['type'] or { return error('Falta "type" en create') }.str()
    
    // Value (opcional)
    mut value := ""
    if 'value' in attrs {
        value = attrs['value'].str()
    }
    
    // Fields (opcional, objeto)
    mut fields := map[string]string{}
    if 'fields' in attrs {
        fields_map := attrs['fields'].as_map()
        for k, v in fields_map {
            fields[k] = v.str()
        }
    }
    
    // Values (opcional, lista)
    mut values := []string{}
    if 'values' in attrs {
        values_arr := attrs['values'].as_array()
        for v in values_arr {
            values << v.str()
        }
    }
    
    return types.Create{
        name: name
        t_type: t_type
        value: value
        fields: fields
        values: values
    }
}

fn map_to_assign(labels []json2.Any, attrs map[string]json2.Any) !types.Assign {
    name := if labels.len > 0 { labels[0].str() } else { '' }
    
    mut fields := map[string]string{}
    if 'fields' in attrs {
        fields_map := attrs['fields'].as_map()
        for k, v in fields_map {
            fields[k] = v.str()
        }
    }
    
    return types.Assign{
        name: name
        fields: fields
    }
}

fn map_to_add(labels []json2.Any, attrs map[string]json2.Any) !types.Add {
    name := if labels.len > 0 { labels[0].str() } else { '' }
    
    mut values := []string{}
    if 'values' in attrs {
        values_arr := attrs['values'].as_array()
        for v in values_arr {
            values << v.str()
        }
    }
    
    return types.Add{
        name: name
        values: values
    }
}

fn map_to_get(attrs map[string]json2.Any) !types.Get {
    name := attrs['name'] or { return error('Falta "name" en get') }.str()
    
    mut fields := ""
    if 'field' in attrs {
        fields = attrs['field'].str()
    }
    
    return types.Get{
        name: name
        fields: fields
    }
}

fn map_to_delete(attrs map[string]json2.Any) !types.Delete {
    name := attrs['name'] or { return error('Falta "name" en delete') }.str()
    
    mut fields := ""
    if 'field' in attrs {
        fields = attrs['field'].str()
    }
    
    return types.Delete{
        name: name
        field: fields
    }
}

pub fn parse_file(route string) !types.Document {
    content := os.read_file(route) or {
        return error('No se pudo leer el archivo: ${err}')
    }
    return parse_string(content)
}
