module translator

import types

pub struct CommandRedis {
pub:
    command string
    args    []string
}

pub type Callback = fn (CommandRedis) !

pub fn translator(document types.Document, callback Callback) ! {
    for e in document.create {
        translate_create(e, callback)!
    }
    for e in document.assign {
        translate_assign(e, callback)!
    }
    for e in document.add {
        translate_add(e, callback)!
    }
    for e in document.get {
        translate_get(e, callback)!
    }
    for e in document.delete {
        translate_delete(e, callback)!
    }
}

fn translate_create(create types.Create, callback Callback) ! {
    match create.t_type {
        'string' {
            val := create.value or {
                return error("create '${create.name}': type 'string' requiere 'value'")
            }
            callback(CommandRedis{
                command: 'SET'
                args: [create.name, val]
            })!
        }
        'hash' {
            if create.fields.len == 0 {
                return error("create '${create.name}': type 'hash' requiere 'fields'")
            }
            mut args := [create.name]
            for k, v in create.fields {
                args << k
                args << v
            }
            callback(CommandRedis{
                command: 'HSET'
                args: args
            })!
        }
        'list' {
            if create.values.len == 0 {
                return error("create '${create.name}': type 'list' requiere 'values'")
            }
            mut args := [create.name]
            args << create.values
            callback(CommandRedis{
                command: 'RPUSH'
                args: args
            })!
        }
        'set' {
            if create.values.len == 0 {
                return error("create '${create.name}': type 'set' requiere 'values'")
            }
            mut args := [create.name]
            args << create.values
            callback(CommandRedis{
                command: 'SADD'
                args: args
            })!
        }
        else {
            return error("create '${create.name}': tipo desconocido '${create.t_type}'")
        }
    }
}

fn translate_assign(assign types.Assign, callback Callback) ! {
    mut args := [assign.name]
    for k, v in assign.fields {
        args << k
        args << v
    }
    callback(CommandRedis{
        command: 'HSET'
        args: args
    })!
}

fn translate_add(add types.Add, callback Callback) ! {
    mut args := [add.name]
    args << add.values
    callback(CommandRedis{
        command: 'RPUSH'
        args: args
    })!
}

fn translate_get(get types.Get, callback Callback) ! {
    if f := get.fields {
        callback(CommandRedis{
            command: 'HGET'
            args: [get.name, f]
        })!
    } else {
        callback(CommandRedis{
            command: 'GET'
            args: [get.name]
        })!
    }
}

fn translate_delete(delete types.Delete, callback Callback) ! {
    if f := delete.field {
        callback(CommandRedis{
            command: 'HDEL'
            args: [delete.name, f]
        })!
    } else {
        callback(CommandRedis{
            command: 'DEL'
            args: [delete.name]
        })!
    }
}
