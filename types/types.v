module types

pub struct Create {
	pub mut:
		name string
		t_type string
		value ?string
		fields map[string]string
		values []string
}

pub struct Assign {
	pub mut:
		name string
		fields map[string]string
}

pub struct Add {
	pub mut:
		name string
		values []string
}

pub struct Get {
	pub mut:
		name string
		fields ?string
}

pub struct Delete {
	pub mut:
		name string
		field ?string
}

pub struct Document {
	pub mut:
		create []Create
		assign []Assign
		add []Add
		get []Get
		delete []Delete
}
