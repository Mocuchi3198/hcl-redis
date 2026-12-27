module ast_hcls

/*pub struct Attribute {
	key string
	value Value
}*/

pub type Attribute = map[string]Value
type TNumber = i64 | f64

pub struct Ident {
	pub mut:
		value string
}

pub struct Text {
	pub mut:
		value string
}

pub struct Number {
	pub mut:
		value TNumber
}

pub struct Bool {
	pub mut:
		value bool
}

pub struct Null {}

pub struct List {
	pub mut:
		value []Value
}

pub struct Object {
	pub mut:
		value map[string]Value
}

pub type Value = Ident
	| Text
	| Number
	| Bool
	| Null
	| List
	| Object

pub struct Block {
	pub mut:
		block_type string
		labels []string
		body Body
}

pub struct Body {
	pub mut:
		attributes Attribute
		blocks []Block
}
