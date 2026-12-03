package client

import "core:sys/linux"
import "core:c/libc"
import "core:mem"
import "core:strconv"
import "core:strings"

Connection :: struct {
	socket: linux.Fd,
	blocking: bool,
	req_buf: [dynamic]byte,
	ev_buf:  [dynamic]byte,
	ev_idx: int,
	polling_error: Error,
	out_fds, in_fds: [dynamic; 28]linux.Fd,
	object_id: u32,
	ids_free_list: [dynamic]u32,
	id_to_interface: map[u32]string,
}

connect :: proc(allocator: mem.Allocator, blocking_connection := false) -> (conn: ^Connection, err: Error) {
	conn = new(Connection, allocator) or_return
	conn.blocking = blocking_connection
	conn.object_id = 1
	conn.req_buf = make([dynamic]byte, allocator) or_return
	conn.ev_buf  = make([dynamic]byte, allocator) or_return
	conn.ids_free_list = make([dynamic]u32, allocator) or_return
	conn.id_to_interface = make(map[u32]string, allocator)
	conn.id_to_interface[1] = "wl_display"
	if conn.blocking {
		conn.socket = linux.socket(.UNIX, .STREAM, {}, .HOPOPT) or_return
	} else {
		conn.socket = linux.socket(.UNIX, .STREAM, {.NONBLOCK}, .HOPOPT) or_return
	}
	sock_string := libc.getenv("WAYLAND_SOCKET")
	if sock_string != "" {
		fd, _ := strconv.parse_int(string(sock_string))
		conn.socket = linux.Fd(fd)
		return
	}
	addr: linux.Sock_Addr_Un
	addr.sun_family = .UNIX
	xdg_runtime_dir := string(libc.getenv("XDG_RUNTIME_DIR"))
	wayland_display := string(libc.getenv("WAYLAND_DISPLAY"))
	if wayland_display == "" {
		wayland_display = "wayland-0"
	}
	socket_path       := strings.concatenate({xdg_runtime_dir, "/", wayland_display}, allocator) or_return
	socket_path_bytes := transmute([]u8)socket_path
	copy(addr.sun_path[:], socket_path_bytes)
	linux.connect(conn.socket, &addr) or_return
	return
}

disconnect :: proc(connection: ^Connection) -> Error {
	for fd in connection.in_fds {
		linux.close(fd) or_return
	}
	linux.close(connection.socket)     or_return
	delete(connection.id_to_interface) or_return
	delete(connection.req_buf)         or_return
	delete(connection.ev_buf)          or_return
	delete(connection.ids_free_list)   or_return
	return nil
}

flush :: proc(connection: ^Connection) -> linux.Errno {
	hdr: linux.Msg_Hdr
	control: [128]byte
	hdr.iov = {{base = raw_data(connection.req_buf), len = len(connection.req_buf)}}
	if len(connection.out_fds) > 0 {
		hdr.control = control[:CMSG_SPACE(uint(len(connection.out_fds) * size_of(linux.Fd)))]
		cmsg      := (^Cmsghdr)(&control[0])
		cmsg.len   = CMSG_LEN(uint(len(connection.out_fds) * size_of(linux.Fd)))
		cmsg.level = i32(linux.SOL_SOCKET)
		cmsg.type  = SCM_RIGHTS
		copy(([^]linux.Fd)(&control[size_of(Cmsghdr)])[:len(connection.out_fds)], connection.out_fds[:])
		clear(&connection.out_fds)
	}
	linux.sendmsg(connection.socket, &hdr, {.NOSIGNAL}) or_return
	clear(&connection.req_buf)
	return .NONE
}

poll_event :: proc(connection: ^Connection) -> (Event, bool) {
	poll_fds := [1]linux.Poll_Fd {
		{
			fd = connection.socket,
			events = {.IN},
		},
	}
	timeout: i32 = connection.blocking ? -1 : 0

	for {
		remaining := connection.ev_buf[connection.ev_idx:]
		if len(remaining) >= 8 {
			_, _, size, _ := read_header(remaining)
			if int(size) < 8 {
				return {}, false
			}
			if int(size) <= len(remaining) {
				ev, consumed := read(connection)
				connection.ev_idx += consumed
				if connection.ev_idx >= len(connection.ev_buf) {
					connection.ev_idx = 0
					clear(&connection.ev_buf)
				}
				return ev, true
			}
		}

		poll_n, poll_err := linux.poll(poll_fds[:], timeout)
		if poll_err != .NONE && poll_err != .EAGAIN && poll_err != .EWOULDBLOCK {
			connection.polling_error = poll_err
			return {}, false
		}
		if poll_n == 0 {
			return {}, false
		}
		if !(.IN in poll_fds[0].revents) {
			return {}, false
		}

		control: [128]byte
		staging: [4096]byte
		hdr := linux.Msg_Hdr {
			iov = {{base = &staging[0], len = len(staging)}},
			control = control[:],
		}
		recv_n, recv_err := linux.recvmsg(connection.socket, &hdr, {.CMSG_CLOEXEC})
		if recv_err == .EAGAIN || recv_err == .EWOULDBLOCK {
			return {}, false
		}
		if recv_err != .NONE {
			connection.polling_error = recv_err
			return {}, false
		}
		if recv_n == 0 {
			// Orderly shutdown.
			return {}, false
		}
		if .TRUNC in hdr.flags {
			connection.polling_error = .Message_Truncated
			return {}, false
		}
		if .CTRUNC in hdr.flags {
			connection.polling_error = .Ancillary_Truncated
			return {}, false
		}
		_, connection.polling_error = append(&connection.ev_buf, ..staging[:recv_n])
		if connection.polling_error != nil {
			return {}, false
		}

		control_start := uintptr(raw_data(hdr.control))
		control_end   := control_start + uintptr(len(hdr.control))

		ptr := control_start
		for ptr + size_of(Cmsghdr) <= control_end {
			cmsg := (^Cmsghdr)(ptr)
			if cmsg.level == i32(linux.SOL_SOCKET) && cmsg.type == SCM_RIGHTS {
				n_fds := (cmsg.len - CMSG_ALIGN(size_of(Cmsghdr))) / size_of(linux.Fd)
				src   := ([^]linux.Fd)(ptr + size_of(Cmsghdr))
				append(&connection.in_fds, ..src[:n_fds])
			}
			ptr += uintptr(CMSG_ALIGN(cmsg.len))
		}
	}
}

delete_id :: proc(connection: ^Connection, id: u32) -> Error {
	key, val := delete_key(&connection.id_to_interface, id)
	if key != 0 {
		append(&connection.ids_free_list, key) or_return
	}
	return nil
}

Error :: union #shared_nil {
	linux.Errno,
	mem.Allocator_Error,
	Protocol_Error,
}

Protocol_Error :: enum {
	Message_Truncated,
	Ancillary_Truncated,
}

polling_error :: #force_inline proc(connection: ^Connection) -> Error { return connection.polling_error }
