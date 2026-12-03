import xml.etree.ElementTree as ET
from pathlib import Path

types = dict(object="u32", int="i32", uint="u32", fd="linux.Fd", string="string", new_id="u32", fixed="Fixed", array="[]byte")

# edit this if generation is needed in an already existing package
package_name = "client"

BITFIELD_ENUMS = set()
EVENT_NAMES = set()

def is_bitfield_enum(iface_name, enum):
	if "." in enum:
		iname, ename = enum.split(".", 1)
	else:
		iname, ename = iface_name, enum
	return (iname.title(), ename.title()) in BITFIELD_ENUMS

def enum_base(iface_name, enum):
	if "." in enum:
		base = enum.replace(".", "_").title()
	else:
		base = "{}_{}".format(iface_name.title(), enum.title())
	normalized = base
	if normalized.endswith("_Flags"):
		normalized = normalized[:-len("_Flags")]
	elif normalized.endswith("_Flag"):
		normalized = normalized[:-len("_Flag")]
	if normalized != base:
		bitfield = is_bitfield_enum(iface_name, enum)
		if normalized + "_Flag" in EVENT_NAMES or (bitfield and normalized + "_Flags" in EVENT_NAMES):
			return base
	return normalized

def enum_type(iface_name, enum):
	base = enum_base(iface_name, enum)
	if is_bitfield_enum(iface_name, enum):
		return base + "_Flags"
	return base + "_Flag"

def identifier(name):
	name = name.title()
	if name[0].isdigit():
		name = "_" + name
	return name

def event_field_type(iface_name, arg):
	arg_type = arg.get("type")
	enum = arg.get("enum")
	if enum != None:
		return enum_type(iface_name, enum)
	if arg_type in ("object", "new_id") and arg.get("interface") != None:
		return arg.get("interface").title()
	if arg_type != None:
		return types[arg_type]
	return None

DIR = Path(__file__).resolve().parent

files = list((DIR / "protocols").glob('*.xml'))

for xml_file in files:
	root = ET.parse(xml_file).getroot()
	for interface in root.findall("interface"):
		for enum in interface.findall("enum"):
			if enum.get("bitfield") == "true":
				BITFIELD_ENUMS.add((interface.get("name").title(), enum.get("name").title()))
		for event in interface.findall("event"):
			EVENT_NAMES.add("{}_{}".format(interface.get("name").title(), event.get("name").title()))

for xml_file in files:
	tree = ET.parse(xml_file)
	root = tree.getroot()
	protocol = root.attrib.get("name")

	# scan for interfaces
	interfaces = list()

	for child in root:
		if child.tag == "interface":
			interfaces.append(child)

	# scan for interface stuff
	requests = list()
	events   = list()
	enums    = list()

	# generate protocol file

	file = open(DIR / "{}.odin".format(protocol), "w")


	file.write("package {}\n\n".format(package_name))

	imports = "import \"core:sys/linux\"\n\n"
	file.write(imports)

	for interface in interfaces:
		iface_name = interface.get("name").title()
		obj = iface_name + " :: distinct u32\n\n"
		file.write(obj)
		if iface_name.lower() == "wl_display":
			file.write("@(rodata)\n")
			file.write("wl_display := Wl_Display(1)\n\n")
		req_idx = 0
		event_idx = 0
		for child in interface:
			if child.tag == "request":
				request = child

				# signature
				req_name = request.get("name")
				proc_start = "{}_{} :: proc(connection: ^Connection, {}: {}".format(iface_name.lower(), req_name, iface_name.lower(), iface_name)
				file.write(proc_start)
				args = ""
				return_arg = ""
				for arg in request:
					arg_name = arg.get("name")
					arg_type = arg.get("type")
					enum = arg.get("enum")
					if arg_type == "new_id":
						if arg.get("interface") != None:
							return_arg = arg.get("interface").title()
						else:
							args = args + ", interface: string, version: u32"
							return_arg = "u32"
					elif enum != None:
						args = args + ", {}: {}".format(arg_name, enum_type(iface_name, enum))
					elif arg_type == "object" and arg.get("interface") != None:
						args = args + ", {}: {}".format(arg_name, arg.get("interface").title())
					else:
						if arg_type != None:
							arg_type = types[arg_type]
							args = args + ", {}: {}".format(arg_name, arg_type)
				file.write(args)
				file.write(")")
				if return_arg != "":
					file.write(" -> {}".format(return_arg))
				file.write(" {\n")

				# header
				file.write("\tobj    := u32({})\n".format(iface_name.lower()))
				file.write("\topcode := u16({})\n".format(req_idx))
				file.write("\tsize   := u16(8")

				# size
				for arg in request:
					arg_type = arg.get("type")
					if arg_type != None:
						if arg_type == "new_id":
							if arg.get("interface") == None:
								file.write(" + size_of(u32) + compute_string_size(interface) + size_of(u32)")
						if arg_type != "fd":
							arg_type = types[arg_type]
							file.write( " + size_of({})".format(arg_type))
				file.write(")\n")

				ret_iface = ""
				new_id_interface = None
				returns = False
				# marshalling
				file.write("\twrite(&connection.req_buf, obj, opcode, size)\n")
				for arg in request:
					arg_name = arg.get("name")
					arg_type = arg.get("type")
					enum     = arg.get("enum")
					if arg_name != None:
						if arg_type == "new_id":
							returns = True
							if arg.get("interface") == None:
								file.write("\twrite(&connection.req_buf, interface)\n")
								file.write("\twrite(&connection.req_buf, version)\n")
								new_id_interface = "interface"
							else:
								ret_iface = arg.get("interface").title()
								new_id_interface = '"{}"'.format(arg.get("interface").lower())
						elif arg_type == "fd":
							file.write("\tappend(&connection.out_fds, fd)\n")
						elif arg_type == "object" and arg.get("interface") != None:
							file.write("\twrite(&connection.req_buf, u32({}))\n".format(arg_name))
						elif enum != None and is_bitfield_enum(iface_name, enum):
							file.write("\twrite(&connection.req_buf, transmute(u32){})\n".format(arg_name))
						else:
							arg_name = arg.get("name")
							file.write("\twrite(&connection.req_buf, {})\n".format(arg_name))
				if returns:
					file.write("\tnew_id: u32\n")
					file.write("\t if len(connection.ids_free_list) == 0 {\n")
					file.write("\t\tconnection.object_id += 1\n")
					file.write("\t\tnew_id = connection.object_id\n")
					file.write("\t} else {\n")
					file.write("\t new_id = pop(&connection.ids_free_list)\n\t}\n")
					file.write("\twrite(&connection.req_buf, new_id)\n")
					file.write("\tconnection.id_to_interface[new_id] = {}\n".format(new_id_interface))

				# return
				if returns:
					if ret_iface == "":
						file.write("\treturn new_id\n")
					else:
						file.write("\treturn {}(new_id)\n".format(ret_iface))
				file.write("}\n\n")
				req_idx += 1
			if child.tag == "enum":
				enum = child
				enum_name = enum.get("name")
				enum_type_name = enum_base(iface_name, enum_name)
				bitfield = enum.get("bitfield") == "true"
				file.write("{}_Flag :: enum u32".format(enum_type_name))
				file.write(" {\n")
				if bitfield:
					# A bit set only needs the single-bit flags, as bit indices.
					# Their values are implied by their order, so omit them.
					flags = list()
					for entry in enum:
						name = entry.get("name")
						value = entry.get("value")
						if name != None and value != None:
							v = int(value, 0)
							if v != 0 and v & (v - 1) == 0:
								flags.append((v, name))
					for _, name in sorted(flags):
						file.write("\t{},\n".format(identifier(name)))
				else:
					for entry in enum:
						name = entry.get("name")
						value = entry.get("value")
						if name != None and value != None:
							file.write("\t{} = {},\n".format(identifier(name), value))
				file.write("}\n\n")
				if bitfield:
					file.write("{}_Flags :: distinct bit_set[{}_Flag; u32]\n\n".format(enum_type_name, enum_type_name))
			if child.tag == "event":
				event = child
				ev_name = event.get("name")
				file.write("{}_{} :: struct".format(iface_name.title(), ev_name.title()))
				file.write(" {\n")
				file.write("\t{}: {},\n".format(iface_name.lower(), iface_name.title()))
				for arg in event:
					name = arg.get("name")
					if name == None:
						continue
					field_type = event_field_type(iface_name, arg)
					if field_type != None:
						file.write("\t{}: {},\n".format(name, field_type))

				file.write("}\n\n")

# generate event file

event_file = open(DIR / "event.odin", "w")

event_file.write("package client\n\n")

# generate union

event_file.write("Event :: union {\n")

for xml_file in files:
	tree = ET.parse(xml_file)
	root = tree.getroot()
	protocol = root.attrib.get("name")

	# scan for interfaces
	interfaces = list()

	for child in root:
		if child.tag == "interface":
			interface = child
			iface_name = interface.get("name")
			for child in interface:
				if child.tag == "event":
					event = child
					ev_name = event.get("name")
					event_file.write("\t{}_{},\n".format(iface_name.title(), ev_name.title()))

event_file.write("}\n\n")

event_file.write("read :: proc(connection: ^Connection) -> (ev: Event, read: int) {\n")
event_file.write("\tbuf := connection.ev_buf[connection.ev_idx:]\n")
event_file.write("\tobj, opcode, size, n := read_header(buf[:])\n")
event_file.write("\tbuf = buf[n:int(size)]\n")
event_file.write("\tinterface := connection.id_to_interface[obj]\n")
event_file.write("\tswitch interface {\n")
for xml_file in files:
	tree = ET.parse(xml_file)
	root = tree.getroot()
	for child in root:
		if child.tag == "interface":
			interface = child
			iface_name = interface.get("name")
			event_file.write("\tcase \"{}\":\n".format(iface_name))
			event_file.write("\t\tswitch opcode {\n")
			opcode = 0
			for child in interface:
				if child.tag == "event":
					event = child
					event_name = event.get("name")
					event_file.write("\t\tcase {}:\n".format(opcode))
					event_file.write("\t\t\tr: int\n")
					event_file.write("\t\t\tevent: {}_{}\n".format(iface_name.title(), event_name.title()))
					event_file.write("\t\t\tevent.{0} = {1}(obj)\n".format(iface_name, iface_name.title()))
					for child in event:
						if child.tag == "arg":
							arg = child
							arg_name = arg.get("name")
							arg_type = arg.get("type")
							enum = arg.get("enum")
							if arg_type == "fd":
								continue
							read_type = "uint" if arg_type in ("object", "new_id") else arg_type
							field_type = event_field_type(iface_name.title(), arg)
							needs_cast = enum != None or field_type not in (types["uint"], types["int"], types["fixed"], types["string"], types["array"])
							if needs_cast:
								value_type = "i32" if read_type == "int" else "u32"
								event_file.write("\t\t\tval_{}: {}\n".format(arg_name, value_type))
								event_file.write("\t\t\tval_{0}, r = read_{1}(buf[read:])\n".format(arg_name, read_type))
								event_file.write("\t\t\tread += r\n")
								if enum != None:
									value = "transmute({})(val_{})".format(field_type, arg_name)
								else:
									value = "{}(val_{})".format(field_type, arg_name)
								event_file.write("\t\t\tevent.{} = {}\n".format(arg_name, value))
							else:
								event_file.write("\t\t\tevent.{}, r = read_{}(buf[read:])\n".format(arg_name, read_type))
								event_file.write("\t\t\tread += r\n")

					event_file.write("\t\t\tev = Event(event)\n")
					opcode += 1

			event_file.write("\t\t}\n")
event_file.write("\t}\n")
event_file.write("\tread = int(size)\n")
event_file.write("\treturn\n")
event_file.write("}\n")