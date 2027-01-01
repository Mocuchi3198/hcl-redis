use hcl::{parse, Body, Structure, BlockLabel};
use hcl::expr::{Expression, ObjectKey}; 
use std::ffi::{CStr, CString};
use std::os::raw::c_char;
use serde_json::json;

fn expr_to_json(expr: &Expression) -> serde_json::Value {
    match expr {
        Expression::String(s) => json!(s),
        Expression::Number(n) => {
        	let val = n.as_f64().unwrap_or(0.0);
        	if val.fract() == 0.0 {
        		let val_interger = val as i64;
        		json!(val_interger)
        	} else {
        		json!(val)
        	}
        }
        Expression::Bool(b) => json!(b),
        Expression::Array(arr) => {
            let mut vec = Vec::new();
            for v in arr {
                vec.push(expr_to_json(v));
            }
            json!(vec)
        }
        Expression::Object(obj) => {
            let mut map = serde_json::Map::new();
            for (k, v) in obj.iter() {
                // CORRECCIÓN AQUÍ:
                // En lugar de buscar ObjectKey::String, usamos match para Identifier
                // y el resto lo pasamos a string directamente.
                let key_str = match k {
                    ObjectKey::Identifier(i) => i.to_string(),
                    _ => k.to_string(), // Esto atrapa las claves con comillas
                };
                map.insert(key_str, expr_to_json(v));
            }
            json!(map)
        }
        _ => json!(format!("{:?}", expr)), 
    }
}

fn body_to_json(body: &Body) -> serde_json::Value {
    let mut blocks = Vec::new();
    let mut attributes = serde_json::Map::new();

    for structure in &body.0 {
        match structure {
            Structure::Block(block) => {
                let labels: Vec<String> = block.labels.iter().map(|l| {
                    match l {
                        BlockLabel::String(s) => s.to_string(),
                        BlockLabel::Identifier(i) => i.to_string(),
                    }
                }).collect();

                let block_obj = json!({
                    "identifier": block.identifier.to_string(),
                    "labels": labels,
                    "body": body_to_json(&block.body)
                });
                blocks.push(block_obj);
            }
            Structure::Attribute(attr) => {
                // Usamos la nueva función expr_to_json
                attributes.insert(attr.key.to_string(), expr_to_json(&attr.expr));
            }
        }
    }

    json!({
        "attributes": attributes,
        "blocks": blocks
    })
}

#[unsafe(no_mangle)]
pub extern "C" fn parse_hcl_to_json(input_ptr: *const c_char) -> *mut c_char {
    let c_str = unsafe {
        assert!(!input_ptr.is_null());
        CStr::from_ptr(input_ptr)
    };
    
    let hcl_string = match c_str.to_str() {
        Ok(s) => s,
        Err(_) => return CString::new("{\"error\": \"Invalid UTF-8\"}").unwrap().into_raw(),
    };

    let parsed_body: Body = match parse(hcl_string) {
        Ok(body) => body,
        Err(e) => {
            let err_json = format!("{{\"error\": \"Parse error: {:?}\"}}", e);
            return CString::new(err_json).unwrap().into_raw();
        }
    };

    let json_result = body_to_json(&parsed_body).to_string();

    CString::new(json_result).unwrap().into_raw()
}

#[unsafe(no_mangle)]
pub extern "C" fn free_hcl_string(ptr: *mut c_char) {
    if !ptr.is_null() {
        unsafe {
            let _ = CString::from_raw(ptr);
        }
    }
}
