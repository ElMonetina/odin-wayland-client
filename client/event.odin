package client

Event :: union {
	Wl_Display_Error,
	Wl_Display_Delete_Id,
	Wl_Registry_Global,
	Wl_Registry_Global_Remove,
	Wl_Callback_Done,
	Wl_Shm_Format,
	Wl_Buffer_Release,
	Wl_Data_Offer_Offer,
	Wl_Data_Offer_Source_Actions,
	Wl_Data_Offer_Action,
	Wl_Data_Source_Target,
	Wl_Data_Source_Send,
	Wl_Data_Source_Cancelled,
	Wl_Data_Source_Dnd_Drop_Performed,
	Wl_Data_Source_Dnd_Finished,
	Wl_Data_Source_Action,
	Wl_Data_Device_Data_Offer,
	Wl_Data_Device_Enter,
	Wl_Data_Device_Leave,
	Wl_Data_Device_Motion,
	Wl_Data_Device_Drop,
	Wl_Data_Device_Selection,
	Wl_Shell_Surface_Ping,
	Wl_Shell_Surface_Configure,
	Wl_Shell_Surface_Popup_Done,
	Wl_Surface_Enter,
	Wl_Surface_Leave,
	Wl_Surface_Preferred_Buffer_Scale,
	Wl_Surface_Preferred_Buffer_Transform,
	Wl_Seat_Capabilities,
	Wl_Seat_Name,
	Wl_Pointer_Enter,
	Wl_Pointer_Leave,
	Wl_Pointer_Motion,
	Wl_Pointer_Button,
	Wl_Pointer_Axis,
	Wl_Pointer_Frame,
	Wl_Pointer_Axis_Source,
	Wl_Pointer_Axis_Stop,
	Wl_Pointer_Axis_Discrete,
	Wl_Pointer_Axis_Value120,
	Wl_Pointer_Axis_Relative_Direction,
	Wl_Pointer_Warp,
	Wl_Keyboard_Keymap,
	Wl_Keyboard_Enter,
	Wl_Keyboard_Leave,
	Wl_Keyboard_Key,
	Wl_Keyboard_Modifiers,
	Wl_Keyboard_Repeat_Info,
	Wl_Touch_Down,
	Wl_Touch_Up,
	Wl_Touch_Motion,
	Wl_Touch_Frame,
	Wl_Touch_Cancel,
	Wl_Touch_Shape,
	Wl_Touch_Orientation,
	Wl_Output_Geometry,
	Wl_Output_Mode,
	Wl_Output_Done,
	Wl_Output_Scale,
	Wl_Output_Name,
	Wl_Output_Description,
	Zwp_Linux_Dmabuf_V1_Format,
	Zwp_Linux_Dmabuf_V1_Modifier,
	Zwp_Linux_Buffer_Params_V1_Created,
	Zwp_Linux_Buffer_Params_V1_Failed,
	Zwp_Linux_Dmabuf_Feedback_V1_Done,
	Zwp_Linux_Dmabuf_Feedback_V1_Format_Table,
	Zwp_Linux_Dmabuf_Feedback_V1_Main_Device,
	Zwp_Linux_Dmabuf_Feedback_V1_Tranche_Done,
	Zwp_Linux_Dmabuf_Feedback_V1_Tranche_Target_Device,
	Zwp_Linux_Dmabuf_Feedback_V1_Tranche_Formats,
	Zwp_Linux_Dmabuf_Feedback_V1_Tranche_Flags,
	Xdg_Wm_Base_Ping,
	Xdg_Surface_Configure,
	Xdg_Toplevel_Configure,
	Xdg_Toplevel_Close,
	Xdg_Toplevel_Configure_Bounds,
	Xdg_Toplevel_Wm_Capabilities,
	Xdg_Popup_Configure,
	Xdg_Popup_Popup_Done,
	Xdg_Popup_Repositioned,
}

read :: proc(connection: ^Connection) -> (ev: Event, read: int) {
	buf := connection.ev_buf[connection.ev_idx:]
	obj, opcode, size, n := read_header(buf[:])
	buf = buf[n:int(size)]
	interface := connection.id_to_interface[obj]
	switch interface {
	case "wl_display":
		switch opcode {
		case 0:
			r: int
			event: Wl_Display_Error
			event.wl_display = Wl_Display(obj)
			event.object_id, r = read_uint(buf[read:])
			read += r
			event.code, r = read_uint(buf[read:])
			read += r
			event.message, r = read_string(buf[read:])
			read += r
			ev = Event(event)
		case 1:
			r: int
			event: Wl_Display_Delete_Id
			event.wl_display = Wl_Display(obj)
			event.id, r = read_uint(buf[read:])
			read += r
			ev = Event(event)
		}
	case "wl_registry":
		switch opcode {
		case 0:
			r: int
			event: Wl_Registry_Global
			event.wl_registry = Wl_Registry(obj)
			event.name, r = read_uint(buf[read:])
			read += r
			event.interface, r = read_string(buf[read:])
			read += r
			event.version, r = read_uint(buf[read:])
			read += r
			ev = Event(event)
		case 1:
			r: int
			event: Wl_Registry_Global_Remove
			event.wl_registry = Wl_Registry(obj)
			event.name, r = read_uint(buf[read:])
			read += r
			ev = Event(event)
		}
	case "wl_callback":
		switch opcode {
		case 0:
			r: int
			event: Wl_Callback_Done
			event.wl_callback = Wl_Callback(obj)
			event.callback_data, r = read_uint(buf[read:])
			read += r
			ev = Event(event)
		}
	case "wl_compositor":
		switch opcode {
		}
	case "wl_shm_pool":
		switch opcode {
		}
	case "wl_shm":
		switch opcode {
		case 0:
			r: int
			event: Wl_Shm_Format
			event.wl_shm = Wl_Shm(obj)
			val_format: u32
			val_format, r = read_uint(buf[read:])
			read += r
			event.format = transmute(Wl_Shm_Format_Flag)(val_format)
			ev = Event(event)
		}
	case "wl_buffer":
		switch opcode {
		case 0:
			r: int
			event: Wl_Buffer_Release
			event.wl_buffer = Wl_Buffer(obj)
			ev = Event(event)
		}
	case "wl_data_offer":
		switch opcode {
		case 0:
			r: int
			event: Wl_Data_Offer_Offer
			event.wl_data_offer = Wl_Data_Offer(obj)
			event.mime_type, r = read_string(buf[read:])
			read += r
			ev = Event(event)
		case 1:
			r: int
			event: Wl_Data_Offer_Source_Actions
			event.wl_data_offer = Wl_Data_Offer(obj)
			val_source_actions: u32
			val_source_actions, r = read_uint(buf[read:])
			read += r
			event.source_actions = transmute(Wl_Data_Device_Manager_Dnd_Action_Flags)(val_source_actions)
			ev = Event(event)
		case 2:
			r: int
			event: Wl_Data_Offer_Action
			event.wl_data_offer = Wl_Data_Offer(obj)
			val_dnd_action: u32
			val_dnd_action, r = read_uint(buf[read:])
			read += r
			event.dnd_action = transmute(Wl_Data_Device_Manager_Dnd_Action_Flags)(val_dnd_action)
			ev = Event(event)
		}
	case "wl_data_source":
		switch opcode {
		case 0:
			r: int
			event: Wl_Data_Source_Target
			event.wl_data_source = Wl_Data_Source(obj)
			event.mime_type, r = read_string(buf[read:])
			read += r
			ev = Event(event)
		case 1:
			r: int
			event: Wl_Data_Source_Send
			event.wl_data_source = Wl_Data_Source(obj)
			event.mime_type, r = read_string(buf[read:])
			read += r
			ev = Event(event)
		case 2:
			r: int
			event: Wl_Data_Source_Cancelled
			event.wl_data_source = Wl_Data_Source(obj)
			ev = Event(event)
		case 3:
			r: int
			event: Wl_Data_Source_Dnd_Drop_Performed
			event.wl_data_source = Wl_Data_Source(obj)
			ev = Event(event)
		case 4:
			r: int
			event: Wl_Data_Source_Dnd_Finished
			event.wl_data_source = Wl_Data_Source(obj)
			ev = Event(event)
		case 5:
			r: int
			event: Wl_Data_Source_Action
			event.wl_data_source = Wl_Data_Source(obj)
			val_dnd_action: u32
			val_dnd_action, r = read_uint(buf[read:])
			read += r
			event.dnd_action = transmute(Wl_Data_Device_Manager_Dnd_Action_Flags)(val_dnd_action)
			ev = Event(event)
		}
	case "wl_data_device":
		switch opcode {
		case 0:
			r: int
			event: Wl_Data_Device_Data_Offer
			event.wl_data_device = Wl_Data_Device(obj)
			val_id: u32
			val_id, r = read_uint(buf[read:])
			read += r
			event.id = Wl_Data_Offer(val_id)
			ev = Event(event)
		case 1:
			r: int
			event: Wl_Data_Device_Enter
			event.wl_data_device = Wl_Data_Device(obj)
			event.serial, r = read_uint(buf[read:])
			read += r
			val_surface: u32
			val_surface, r = read_uint(buf[read:])
			read += r
			event.surface = Wl_Surface(val_surface)
			event.x, r = read_fixed(buf[read:])
			read += r
			event.y, r = read_fixed(buf[read:])
			read += r
			val_id: u32
			val_id, r = read_uint(buf[read:])
			read += r
			event.id = Wl_Data_Offer(val_id)
			ev = Event(event)
		case 2:
			r: int
			event: Wl_Data_Device_Leave
			event.wl_data_device = Wl_Data_Device(obj)
			ev = Event(event)
		case 3:
			r: int
			event: Wl_Data_Device_Motion
			event.wl_data_device = Wl_Data_Device(obj)
			event.time, r = read_uint(buf[read:])
			read += r
			event.x, r = read_fixed(buf[read:])
			read += r
			event.y, r = read_fixed(buf[read:])
			read += r
			ev = Event(event)
		case 4:
			r: int
			event: Wl_Data_Device_Drop
			event.wl_data_device = Wl_Data_Device(obj)
			ev = Event(event)
		case 5:
			r: int
			event: Wl_Data_Device_Selection
			event.wl_data_device = Wl_Data_Device(obj)
			val_id: u32
			val_id, r = read_uint(buf[read:])
			read += r
			event.id = Wl_Data_Offer(val_id)
			ev = Event(event)
		}
	case "wl_data_device_manager":
		switch opcode {
		}
	case "wl_shell":
		switch opcode {
		}
	case "wl_shell_surface":
		switch opcode {
		case 0:
			r: int
			event: Wl_Shell_Surface_Ping
			event.wl_shell_surface = Wl_Shell_Surface(obj)
			event.serial, r = read_uint(buf[read:])
			read += r
			ev = Event(event)
		case 1:
			r: int
			event: Wl_Shell_Surface_Configure
			event.wl_shell_surface = Wl_Shell_Surface(obj)
			val_edges: u32
			val_edges, r = read_uint(buf[read:])
			read += r
			event.edges = transmute(Wl_Shell_Surface_Resize_Flags)(val_edges)
			event.width, r = read_int(buf[read:])
			read += r
			event.height, r = read_int(buf[read:])
			read += r
			ev = Event(event)
		case 2:
			r: int
			event: Wl_Shell_Surface_Popup_Done
			event.wl_shell_surface = Wl_Shell_Surface(obj)
			ev = Event(event)
		}
	case "wl_surface":
		switch opcode {
		case 0:
			r: int
			event: Wl_Surface_Enter
			event.wl_surface = Wl_Surface(obj)
			val_output: u32
			val_output, r = read_uint(buf[read:])
			read += r
			event.output = Wl_Output(val_output)
			ev = Event(event)
		case 1:
			r: int
			event: Wl_Surface_Leave
			event.wl_surface = Wl_Surface(obj)
			val_output: u32
			val_output, r = read_uint(buf[read:])
			read += r
			event.output = Wl_Output(val_output)
			ev = Event(event)
		case 2:
			r: int
			event: Wl_Surface_Preferred_Buffer_Scale
			event.wl_surface = Wl_Surface(obj)
			event.factor, r = read_int(buf[read:])
			read += r
			ev = Event(event)
		case 3:
			r: int
			event: Wl_Surface_Preferred_Buffer_Transform
			event.wl_surface = Wl_Surface(obj)
			val_transform: u32
			val_transform, r = read_uint(buf[read:])
			read += r
			event.transform = transmute(Wl_Output_Transform_Flag)(val_transform)
			ev = Event(event)
		}
	case "wl_seat":
		switch opcode {
		case 0:
			r: int
			event: Wl_Seat_Capabilities
			event.wl_seat = Wl_Seat(obj)
			val_capabilities: u32
			val_capabilities, r = read_uint(buf[read:])
			read += r
			event.capabilities = transmute(Wl_Seat_Capability_Flags)(val_capabilities)
			ev = Event(event)
		case 1:
			r: int
			event: Wl_Seat_Name
			event.wl_seat = Wl_Seat(obj)
			event.name, r = read_string(buf[read:])
			read += r
			ev = Event(event)
		}
	case "wl_pointer":
		switch opcode {
		case 0:
			r: int
			event: Wl_Pointer_Enter
			event.wl_pointer = Wl_Pointer(obj)
			event.serial, r = read_uint(buf[read:])
			read += r
			val_surface: u32
			val_surface, r = read_uint(buf[read:])
			read += r
			event.surface = Wl_Surface(val_surface)
			event.surface_x, r = read_fixed(buf[read:])
			read += r
			event.surface_y, r = read_fixed(buf[read:])
			read += r
			ev = Event(event)
		case 1:
			r: int
			event: Wl_Pointer_Leave
			event.wl_pointer = Wl_Pointer(obj)
			event.serial, r = read_uint(buf[read:])
			read += r
			val_surface: u32
			val_surface, r = read_uint(buf[read:])
			read += r
			event.surface = Wl_Surface(val_surface)
			ev = Event(event)
		case 2:
			r: int
			event: Wl_Pointer_Motion
			event.wl_pointer = Wl_Pointer(obj)
			event.time, r = read_uint(buf[read:])
			read += r
			event.surface_x, r = read_fixed(buf[read:])
			read += r
			event.surface_y, r = read_fixed(buf[read:])
			read += r
			ev = Event(event)
		case 3:
			r: int
			event: Wl_Pointer_Button
			event.wl_pointer = Wl_Pointer(obj)
			event.serial, r = read_uint(buf[read:])
			read += r
			event.time, r = read_uint(buf[read:])
			read += r
			event.button, r = read_uint(buf[read:])
			read += r
			val_state: u32
			val_state, r = read_uint(buf[read:])
			read += r
			event.state = transmute(Wl_Pointer_Button_State_Flag)(val_state)
			ev = Event(event)
		case 4:
			r: int
			event: Wl_Pointer_Axis
			event.wl_pointer = Wl_Pointer(obj)
			event.time, r = read_uint(buf[read:])
			read += r
			val_axis: u32
			val_axis, r = read_uint(buf[read:])
			read += r
			event.axis = transmute(Wl_Pointer_Axis_Flag)(val_axis)
			event.value, r = read_fixed(buf[read:])
			read += r
			ev = Event(event)
		case 5:
			r: int
			event: Wl_Pointer_Frame
			event.wl_pointer = Wl_Pointer(obj)
			ev = Event(event)
		case 6:
			r: int
			event: Wl_Pointer_Axis_Source
			event.wl_pointer = Wl_Pointer(obj)
			val_axis_source: u32
			val_axis_source, r = read_uint(buf[read:])
			read += r
			event.axis_source = transmute(Wl_Pointer_Axis_Source_Flag)(val_axis_source)
			ev = Event(event)
		case 7:
			r: int
			event: Wl_Pointer_Axis_Stop
			event.wl_pointer = Wl_Pointer(obj)
			event.time, r = read_uint(buf[read:])
			read += r
			val_axis: u32
			val_axis, r = read_uint(buf[read:])
			read += r
			event.axis = transmute(Wl_Pointer_Axis_Flag)(val_axis)
			ev = Event(event)
		case 8:
			r: int
			event: Wl_Pointer_Axis_Discrete
			event.wl_pointer = Wl_Pointer(obj)
			val_axis: u32
			val_axis, r = read_uint(buf[read:])
			read += r
			event.axis = transmute(Wl_Pointer_Axis_Flag)(val_axis)
			event.discrete, r = read_int(buf[read:])
			read += r
			ev = Event(event)
		case 9:
			r: int
			event: Wl_Pointer_Axis_Value120
			event.wl_pointer = Wl_Pointer(obj)
			val_axis: u32
			val_axis, r = read_uint(buf[read:])
			read += r
			event.axis = transmute(Wl_Pointer_Axis_Flag)(val_axis)
			event.value120, r = read_int(buf[read:])
			read += r
			ev = Event(event)
		case 10:
			r: int
			event: Wl_Pointer_Axis_Relative_Direction
			event.wl_pointer = Wl_Pointer(obj)
			val_axis: u32
			val_axis, r = read_uint(buf[read:])
			read += r
			event.axis = transmute(Wl_Pointer_Axis_Flag)(val_axis)
			val_direction: u32
			val_direction, r = read_uint(buf[read:])
			read += r
			event.direction = transmute(Wl_Pointer_Axis_Relative_Direction_Flag)(val_direction)
			ev = Event(event)
		case 11:
			r: int
			event: Wl_Pointer_Warp
			event.wl_pointer = Wl_Pointer(obj)
			event.surface_x, r = read_fixed(buf[read:])
			read += r
			event.surface_y, r = read_fixed(buf[read:])
			read += r
			ev = Event(event)
		}
	case "wl_keyboard":
		switch opcode {
		case 0:
			r: int
			event: Wl_Keyboard_Keymap
			event.wl_keyboard = Wl_Keyboard(obj)
			val_format: u32
			val_format, r = read_uint(buf[read:])
			read += r
			event.format = transmute(Wl_Keyboard_Keymap_Format_Flag)(val_format)
			event.size, r = read_uint(buf[read:])
			read += r
			ev = Event(event)
		case 1:
			r: int
			event: Wl_Keyboard_Enter
			event.wl_keyboard = Wl_Keyboard(obj)
			event.serial, r = read_uint(buf[read:])
			read += r
			val_surface: u32
			val_surface, r = read_uint(buf[read:])
			read += r
			event.surface = Wl_Surface(val_surface)
			event.keys, r = read_array(buf[read:])
			read += r
			ev = Event(event)
		case 2:
			r: int
			event: Wl_Keyboard_Leave
			event.wl_keyboard = Wl_Keyboard(obj)
			event.serial, r = read_uint(buf[read:])
			read += r
			val_surface: u32
			val_surface, r = read_uint(buf[read:])
			read += r
			event.surface = Wl_Surface(val_surface)
			ev = Event(event)
		case 3:
			r: int
			event: Wl_Keyboard_Key
			event.wl_keyboard = Wl_Keyboard(obj)
			event.serial, r = read_uint(buf[read:])
			read += r
			event.time, r = read_uint(buf[read:])
			read += r
			event.key, r = read_uint(buf[read:])
			read += r
			val_state: u32
			val_state, r = read_uint(buf[read:])
			read += r
			event.state = transmute(Wl_Keyboard_Key_State_Flag)(val_state)
			ev = Event(event)
		case 4:
			r: int
			event: Wl_Keyboard_Modifiers
			event.wl_keyboard = Wl_Keyboard(obj)
			event.serial, r = read_uint(buf[read:])
			read += r
			event.mods_depressed, r = read_uint(buf[read:])
			read += r
			event.mods_latched, r = read_uint(buf[read:])
			read += r
			event.mods_locked, r = read_uint(buf[read:])
			read += r
			event.group, r = read_uint(buf[read:])
			read += r
			ev = Event(event)
		case 5:
			r: int
			event: Wl_Keyboard_Repeat_Info
			event.wl_keyboard = Wl_Keyboard(obj)
			event.rate, r = read_int(buf[read:])
			read += r
			event.delay, r = read_int(buf[read:])
			read += r
			ev = Event(event)
		}
	case "wl_touch":
		switch opcode {
		case 0:
			r: int
			event: Wl_Touch_Down
			event.wl_touch = Wl_Touch(obj)
			event.serial, r = read_uint(buf[read:])
			read += r
			event.time, r = read_uint(buf[read:])
			read += r
			val_surface: u32
			val_surface, r = read_uint(buf[read:])
			read += r
			event.surface = Wl_Surface(val_surface)
			event.id, r = read_int(buf[read:])
			read += r
			event.x, r = read_fixed(buf[read:])
			read += r
			event.y, r = read_fixed(buf[read:])
			read += r
			ev = Event(event)
		case 1:
			r: int
			event: Wl_Touch_Up
			event.wl_touch = Wl_Touch(obj)
			event.serial, r = read_uint(buf[read:])
			read += r
			event.time, r = read_uint(buf[read:])
			read += r
			event.id, r = read_int(buf[read:])
			read += r
			ev = Event(event)
		case 2:
			r: int
			event: Wl_Touch_Motion
			event.wl_touch = Wl_Touch(obj)
			event.time, r = read_uint(buf[read:])
			read += r
			event.id, r = read_int(buf[read:])
			read += r
			event.x, r = read_fixed(buf[read:])
			read += r
			event.y, r = read_fixed(buf[read:])
			read += r
			ev = Event(event)
		case 3:
			r: int
			event: Wl_Touch_Frame
			event.wl_touch = Wl_Touch(obj)
			ev = Event(event)
		case 4:
			r: int
			event: Wl_Touch_Cancel
			event.wl_touch = Wl_Touch(obj)
			ev = Event(event)
		case 5:
			r: int
			event: Wl_Touch_Shape
			event.wl_touch = Wl_Touch(obj)
			event.id, r = read_int(buf[read:])
			read += r
			event.major, r = read_fixed(buf[read:])
			read += r
			event.minor, r = read_fixed(buf[read:])
			read += r
			ev = Event(event)
		case 6:
			r: int
			event: Wl_Touch_Orientation
			event.wl_touch = Wl_Touch(obj)
			event.id, r = read_int(buf[read:])
			read += r
			event.orientation, r = read_fixed(buf[read:])
			read += r
			ev = Event(event)
		}
	case "wl_output":
		switch opcode {
		case 0:
			r: int
			event: Wl_Output_Geometry
			event.wl_output = Wl_Output(obj)
			event.x, r = read_int(buf[read:])
			read += r
			event.y, r = read_int(buf[read:])
			read += r
			event.physical_width, r = read_int(buf[read:])
			read += r
			event.physical_height, r = read_int(buf[read:])
			read += r
			val_subpixel: i32
			val_subpixel, r = read_int(buf[read:])
			read += r
			event.subpixel = transmute(Wl_Output_Subpixel_Flag)(val_subpixel)
			event.make, r = read_string(buf[read:])
			read += r
			event.model, r = read_string(buf[read:])
			read += r
			val_transform: i32
			val_transform, r = read_int(buf[read:])
			read += r
			event.transform = transmute(Wl_Output_Transform_Flag)(val_transform)
			ev = Event(event)
		case 1:
			r: int
			event: Wl_Output_Mode
			event.wl_output = Wl_Output(obj)
			val_flags: u32
			val_flags, r = read_uint(buf[read:])
			read += r
			event.flags = transmute(Wl_Output_Mode_Flags)(val_flags)
			event.width, r = read_int(buf[read:])
			read += r
			event.height, r = read_int(buf[read:])
			read += r
			event.refresh, r = read_int(buf[read:])
			read += r
			ev = Event(event)
		case 2:
			r: int
			event: Wl_Output_Done
			event.wl_output = Wl_Output(obj)
			ev = Event(event)
		case 3:
			r: int
			event: Wl_Output_Scale
			event.wl_output = Wl_Output(obj)
			event.factor, r = read_int(buf[read:])
			read += r
			ev = Event(event)
		case 4:
			r: int
			event: Wl_Output_Name
			event.wl_output = Wl_Output(obj)
			event.name, r = read_string(buf[read:])
			read += r
			ev = Event(event)
		case 5:
			r: int
			event: Wl_Output_Description
			event.wl_output = Wl_Output(obj)
			event.description, r = read_string(buf[read:])
			read += r
			ev = Event(event)
		}
	case "wl_region":
		switch opcode {
		}
	case "wl_subcompositor":
		switch opcode {
		}
	case "wl_subsurface":
		switch opcode {
		}
	case "wl_fixes":
		switch opcode {
		}
	case "zwp_linux_dmabuf_v1":
		switch opcode {
		case 0:
			r: int
			event: Zwp_Linux_Dmabuf_V1_Format
			event.zwp_linux_dmabuf_v1 = Zwp_Linux_Dmabuf_V1(obj)
			event.format, r = read_uint(buf[read:])
			read += r
			ev = Event(event)
		case 1:
			r: int
			event: Zwp_Linux_Dmabuf_V1_Modifier
			event.zwp_linux_dmabuf_v1 = Zwp_Linux_Dmabuf_V1(obj)
			event.format, r = read_uint(buf[read:])
			read += r
			event.modifier_hi, r = read_uint(buf[read:])
			read += r
			event.modifier_lo, r = read_uint(buf[read:])
			read += r
			ev = Event(event)
		}
	case "zwp_linux_buffer_params_v1":
		switch opcode {
		case 0:
			r: int
			event: Zwp_Linux_Buffer_Params_V1_Created
			event.zwp_linux_buffer_params_v1 = Zwp_Linux_Buffer_Params_V1(obj)
			val_buffer: u32
			val_buffer, r = read_uint(buf[read:])
			read += r
			event.buffer = Wl_Buffer(val_buffer)
			ev = Event(event)
		case 1:
			r: int
			event: Zwp_Linux_Buffer_Params_V1_Failed
			event.zwp_linux_buffer_params_v1 = Zwp_Linux_Buffer_Params_V1(obj)
			ev = Event(event)
		}
	case "zwp_linux_dmabuf_feedback_v1":
		switch opcode {
		case 0:
			r: int
			event: Zwp_Linux_Dmabuf_Feedback_V1_Done
			event.zwp_linux_dmabuf_feedback_v1 = Zwp_Linux_Dmabuf_Feedback_V1(obj)
			ev = Event(event)
		case 1:
			r: int
			event: Zwp_Linux_Dmabuf_Feedback_V1_Format_Table
			event.zwp_linux_dmabuf_feedback_v1 = Zwp_Linux_Dmabuf_Feedback_V1(obj)
			event.size, r = read_uint(buf[read:])
			read += r
			ev = Event(event)
		case 2:
			r: int
			event: Zwp_Linux_Dmabuf_Feedback_V1_Main_Device
			event.zwp_linux_dmabuf_feedback_v1 = Zwp_Linux_Dmabuf_Feedback_V1(obj)
			event.device, r = read_array(buf[read:])
			read += r
			ev = Event(event)
		case 3:
			r: int
			event: Zwp_Linux_Dmabuf_Feedback_V1_Tranche_Done
			event.zwp_linux_dmabuf_feedback_v1 = Zwp_Linux_Dmabuf_Feedback_V1(obj)
			ev = Event(event)
		case 4:
			r: int
			event: Zwp_Linux_Dmabuf_Feedback_V1_Tranche_Target_Device
			event.zwp_linux_dmabuf_feedback_v1 = Zwp_Linux_Dmabuf_Feedback_V1(obj)
			event.device, r = read_array(buf[read:])
			read += r
			ev = Event(event)
		case 5:
			r: int
			event: Zwp_Linux_Dmabuf_Feedback_V1_Tranche_Formats
			event.zwp_linux_dmabuf_feedback_v1 = Zwp_Linux_Dmabuf_Feedback_V1(obj)
			event.indices, r = read_array(buf[read:])
			read += r
			ev = Event(event)
		case 6:
			r: int
			event: Zwp_Linux_Dmabuf_Feedback_V1_Tranche_Flags
			event.zwp_linux_dmabuf_feedback_v1 = Zwp_Linux_Dmabuf_Feedback_V1(obj)
			val_flags: u32
			val_flags, r = read_uint(buf[read:])
			read += r
			event.flags = transmute(Zwp_Linux_Dmabuf_Feedback_V1_Tranche_Flags_Flags)(val_flags)
			ev = Event(event)
		}
	case "xdg_wm_base":
		switch opcode {
		case 0:
			r: int
			event: Xdg_Wm_Base_Ping
			event.xdg_wm_base = Xdg_Wm_Base(obj)
			event.serial, r = read_uint(buf[read:])
			read += r
			ev = Event(event)
		}
	case "xdg_positioner":
		switch opcode {
		}
	case "xdg_surface":
		switch opcode {
		case 0:
			r: int
			event: Xdg_Surface_Configure
			event.xdg_surface = Xdg_Surface(obj)
			event.serial, r = read_uint(buf[read:])
			read += r
			ev = Event(event)
		}
	case "xdg_toplevel":
		switch opcode {
		case 0:
			r: int
			event: Xdg_Toplevel_Configure
			event.xdg_toplevel = Xdg_Toplevel(obj)
			event.width, r = read_int(buf[read:])
			read += r
			event.height, r = read_int(buf[read:])
			read += r
			event.states, r = read_array(buf[read:])
			read += r
			ev = Event(event)
		case 1:
			r: int
			event: Xdg_Toplevel_Close
			event.xdg_toplevel = Xdg_Toplevel(obj)
			ev = Event(event)
		case 2:
			r: int
			event: Xdg_Toplevel_Configure_Bounds
			event.xdg_toplevel = Xdg_Toplevel(obj)
			event.width, r = read_int(buf[read:])
			read += r
			event.height, r = read_int(buf[read:])
			read += r
			ev = Event(event)
		case 3:
			r: int
			event: Xdg_Toplevel_Wm_Capabilities
			event.xdg_toplevel = Xdg_Toplevel(obj)
			event.capabilities, r = read_array(buf[read:])
			read += r
			ev = Event(event)
		}
	case "xdg_popup":
		switch opcode {
		case 0:
			r: int
			event: Xdg_Popup_Configure
			event.xdg_popup = Xdg_Popup(obj)
			event.x, r = read_int(buf[read:])
			read += r
			event.y, r = read_int(buf[read:])
			read += r
			event.width, r = read_int(buf[read:])
			read += r
			event.height, r = read_int(buf[read:])
			read += r
			ev = Event(event)
		case 1:
			r: int
			event: Xdg_Popup_Popup_Done
			event.xdg_popup = Xdg_Popup(obj)
			ev = Event(event)
		case 2:
			r: int
			event: Xdg_Popup_Repositioned
			event.xdg_popup = Xdg_Popup(obj)
			event.token, r = read_uint(buf[read:])
			read += r
			ev = Event(event)
		}
	}
	read = int(size)
	return
}
