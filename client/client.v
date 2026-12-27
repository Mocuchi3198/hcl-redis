module client

import xiusin.vredis
import translator

pub struct Client {
pub mut:
    rdb &vredis.Redis
}

pub fn new_client(addr string) Client {
    // Parseamos "host:port"
    parts := addr.split(':')
    host := parts[0]
    port := parts[1].int()
    
    rdb := vredis.new_client(
        host: host
        port: port
        db: 0
        name: 'vclient'
        requirepass: ''
    ) or { panic(err) }
    
    return Client{
        rdb: rdb
    }
}

pub fn (mut cli Client) close() ! {
    cli.rdb.close()!
}

pub fn (mut cli Client) execute(cmd translator.CommandRedis) ! {
    println('DEBUG: ejecutando ${cmd.command} ${cmd.args}')
    
    match cmd.command {
        'SET' {
            if cmd.args.len != 2 {
                return error('(error) ERR syntax error')
            }
            cli.rdb.set(cmd.args[0], cmd.args[1])!
        }
        'GET' {
            val := cli.rdb.get(cmd.args[0]) or {
                if err.msg().contains('nil') {
                    println('(nil)')
                    return
                }
                return error('error ejecutando GET: ${err.msg()}')
            }
            println(val)
        }
        'HSET' {
            if cmd.args.len < 3 {
                return error('(error) ERR wrong number of arguments for HSET')
            } else if cmd.args.len > 3 {
            	cli.rdb.hmset(cmd.args[0], cmd.args[1], cmd.args[2], ...cmd.args[3..])!
            } else {
            	cli.rdb.hset(cmd.args[0], cmd.args[1], cmd.args[2])!
            }
        }
        'HGET' {
            val := cli.rdb.hget(cmd.args[0], cmd.args[1]) or {
                if err.msg().contains('nil') {
                    println('(nil)')
                    return
                }
                return error('error ejecutando HGET: ${err.msg()}')
            }
            println(val)
        }
        'RPUSH' {
            if cmd.args.len < 2 {
                return error('(error) ERR wrong number of arguments for RPUSH')
            }
            for i in 1 .. cmd.args.len {
                cli.rdb.rpush(cmd.args[0], cmd.args[i])!
            }
        }
        'SADD' {
            if cmd.args.len < 2 {
                return error('(error) ERR wrong number of arguments for SADD')
            }
            for i in 1 .. cmd.args.len {
                cli.rdb.sadd(cmd.args[0], cmd.args[i])!
            }
        }
        'DEL' {
            cli.rdb.del(cmd.args[0])!
        }
        'HDEL' {
            cli.rdb.hdel(cmd.args[0], cmd.args[1])!
        }
        'PING' {
            cli.rdb.ping()!
        }
        else {
            return error('comando no soportado: ${cmd.command}')
        }
    }
}
